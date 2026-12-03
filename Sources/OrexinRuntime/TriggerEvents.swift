// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import AppKit
import CoreAudio
import CoreGraphics
import IOKit
import IOKit.ps
import SystemConfiguration

/// Reports system changes that trigger rules observe (displays, USB devices, power source,
/// network, default audio output, applications, volumes) so rules are evaluated right away
/// instead of at the next sampling interval. Bluetooth and Wi-Fi stay on sampling: their
/// notifications could prompt for permissions the person has not granted.
package final class TriggerEventMonitor: @unchecked Sendable {
    private let onChange: @MainActor @Sendable () -> Void
    private var workspaceObservers: [NSObjectProtocol] = []
    private var powerSource: CFRunLoopSource?
    private var usbPort: IONotificationPortRef?
    private var usbIterators: [io_iterator_t] = []
    private var networkStore: SCDynamicStore?
    private var audioListener: AudioObjectPropertyListenerBlock?
    private var displayCallbackRegistered = false
    private var stopped = false

    /// Register on the main thread; `onChange` runs on the main actor.
    init(onChange: @escaping @MainActor @Sendable () -> Void) {
        self.onChange = onChange
        let context = Unmanaged.passUnretained(self).toOpaque()

        if CGDisplayRegisterReconfigurationCallback(Self.displayChanged, context) == .success { displayCallbackRegistered = true }

        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didActivateApplicationNotification, NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification] {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.signal() })
        }

        if let source = IOPSNotificationCreateRunLoopSource({ context in TriggerEventMonitor.from(context)?.signal() }, context)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
            powerSource = source
        }

        if let port = IONotificationPortCreate(kIOMainPortDefault) {
            IONotificationPortSetDispatchQueue(port, .main)
            usbPort = port
            for type in [kIOFirstMatchNotification, kIOTerminatedNotification] {
                var iterator: io_iterator_t = 0
                let result = IOServiceAddMatchingNotification(port, type, IOServiceMatching("IOUSBHostDevice"), { context, iterator in
                    TriggerEventMonitor.drain(iterator)
                    TriggerEventMonitor.from(context)?.signal()
                }, context, &iterator)
                // Draining arms the notification; existing devices are not a change.
                if result == KERN_SUCCESS { TriggerEventMonitor.drain(iterator); usbIterators.append(iterator) }
            }
        }

        var storeContext = SCDynamicStoreContext(version: 0, info: context, retain: nil, release: nil, copyDescription: nil)
        if let store = SCDynamicStoreCreate(nil, "Orexin Trigger Events" as CFString, { _, _, context in
            TriggerEventMonitor.from(context)?.signal()
        }, &storeContext) {
            let keys = ["State:/Network/Global/IPv4", "State:/Network/Global/IPv6", "State:/Network/Global/DNS"] as CFArray
            let patterns = ["State:/Network/Interface/[^/]+/IPv[46]", "State:/Network/Service/[^/]+/IPv4"] as CFArray
            if SCDynamicStoreSetNotificationKeys(store, keys, patterns), SCDynamicStoreSetDispatchQueue(store, .main) { networkStore = store }
        }

        var address = Self.defaultOutputAddress
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in self?.signal() }
        if AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, listener) == noErr { audioListener = listener }
    }

    deinit { stop() }

    func stop() {
        guard !stopped else { return }
        stopped = true
        let context = Unmanaged.passUnretained(self).toOpaque()
        if displayCallbackRegistered {
            CGDisplayRemoveReconfigurationCallback(Self.displayChanged, context)
        }
        workspaceObservers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        workspaceObservers = []
        if let powerSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), powerSource, .defaultMode) }
        powerSource = nil
        usbIterators.forEach { IOObjectRelease($0) }
        usbIterators = []
        if let usbPort { IONotificationPortDestroy(usbPort) }
        usbPort = nil
        if let networkStore { SCDynamicStoreSetDispatchQueue(networkStore, nil) }
        networkStore = nil
        if let audioListener {
            var address = Self.defaultOutputAddress
            AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, audioListener)
        }
        audioListener = nil
    }

    private func signal() {
        let onChange = self.onChange
        DispatchQueue.main.async { MainActor.assumeIsolated { onChange() } }
    }

    /// Registration and removal must pass the same function.
    private static let displayChanged: CGDisplayReconfigurationCallBack = { _, flags, context in
        guard !flags.contains(.beginConfigurationFlag) else { return }
        TriggerEventMonitor.from(context)?.signal()
    }
    private static var defaultOutputAddress: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                   mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }
    private static func from(_ context: UnsafeMutableRawPointer?) -> TriggerEventMonitor? {
        context.map { Unmanaged<TriggerEventMonitor>.fromOpaque($0).takeUnretainedValue() }
    }
    private static func drain(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
    }
}
