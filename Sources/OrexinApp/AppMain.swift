// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import AppKit
import SwiftUI
import ServiceManagement
import OrexinKit
import OrexinRuntime
import OrexinPower

@MainActor final class NoticePresenter {
    private(set) var isShowing = false

    // Further arrivals stay in the inbox while this sheet is open.
    func present(_ notice: ClientNotice, from notices: ClientNoticeCenter, on window: NSWindow,
                 showInbox: @escaping () -> Void) {
        guard !isShowing else { return }
        isShowing = true
        let alert = NSAlert()
        alert.messageText = L(notice.title); alert.informativeText = L(notice.body)
        alert.alertStyle = notice.kind == .update ? .informational : .warning
        alert.addButton(withTitle: L(notice.releaseURL == nil ? "查看消息" : "查看发布页"))
        alert.addButton(withTitle: L("稍后"))
        alert.addButton(withTitle: L("全部标为已读"))
        alert.applyOrexinButtonShape()
        // A sheet leaves the run loop and all safety/lease work responsive.
        alert.beginSheetModal(for: window) { [weak self] response in
            self?.isShowing = false
            if response == .alertThirdButtonReturn {
                notices.acknowledgeAll()
                return
            }
            notices.acknowledge(notice.id)
            if response == .alertFirstButtonReturn {
                if let url = notice.releaseURL { NSWorkspace.shared.open(url) }
                else { showInbox() }
            }
        }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let model: AppModel = {
        let socket = TaskServiceLauncher.socketPath
        let model = AppModel(backend: ServiceModeBackend(path: socket), preferences: TaskServiceLauncher.isolatedPreferences ?? .standard, historyURL: AppPaths.root.appendingPathComponent("interface-history.json"))
        model.serviceSocket = socket
        return model
    }()
    var item: NSStatusItem!
    var panel: ConsoleWindow!
    var quickPanel: ConsoleMenuPanel!
    private var nextUpdateCheck = Date.distantPast
    var allowExit = false
    var preferencesWindow: ConsoleWindow?
    var automationTimer: Timer?
    var observers: [NSObjectProtocol] = []
    let hotkeys = GlobalHotKeys()
    private let dimExitKeys = DimExitKeyMonitor()
    let notifier = LocalNotifier()
    private var thermalAlertSound: NSSound?
    private let noticePresenter = NoticePresenter()
    private var preferenceRelay: PreferenceChangeRelay?
    func applicationDidFinishLaunching(_ notification: Notification) {
        preferenceRelay = PreferenceChangeRelay(publishing: model.preferences)
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = model.appearance.theme.appearance
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        configureApplicationMenu()
        let quickSize = model.appearance.menuLayout.size(available: NSScreen.main?.visibleFrame.size ?? CGSize(width: 1280, height: 800))
        quickPanel = ConsoleMenuPanel(contentRect: NSRect(origin: .zero, size: quickSize), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        quickPanel.title = "Orexin · 菜单控制"; quickPanel.level = .popUpMenu
        quickPanel.hidesOnDeactivate = true; quickPanel.isReleasedWhenClosed = false
        quickPanel.isOpaque = false; quickPanel.backgroundColor = .clear; quickPanel.hasShadow = false
        quickPanel.delegate = self
        let menuHost = NSHostingView(rootView: ControlPanel(model: model, closePopover: { [weak self] in self?.quickPanel.orderOut(nil) }))
        menuHost.sizingOptions = []
        quickPanel.contentView = menuHost
        quickPanel.hostedContent = HostedWindowContent(menuHost)
        item.button?.target = self
        item.button?.action = #selector(togglePopover)
        panel = ConsoleWindow(contentRect: NSRect(origin: .zero, size: quickSize), styleMask: [.borderless, .closable, .miniaturizable], backing: .buffered, defer: false)
        panel.delegate = self
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.isMovableByWindowBackground = true
        panel.title = "Orexin · 快捷面板"
        panel.isReleasedWhenClosed = false
        let panelHost = NSHostingView(rootView: ControlPanel(model: model, standalone: true))
        panelHost.sizingOptions = [.minSize, .intrinsicContentSize]
        panel.contentView = panelHost
        panel.center()
        panel.hostedContent = HostedWindowContent(panelHost)
        model.onUpdate = { [weak self] in self?.updateMenu() }
        model.showPanel = { [weak self] in self?.showPanel() }
        model.quitApplication = { [weak self] in self?.allowExit = true; NSApp.terminate(nil) }
        model.openPreferences = { [weak self] in self?.showPreferences() }
        model.openMenu = { [weak self] in self?.togglePopover() }
        model.finalBatteryReading = { BatterySource.read() }
        notifier.configure()
        ScriptBridge.model = model
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.restoreHostedContent()
                self?.model.refreshHelperStatus()
                await self?.notifier.refresh()
            }
        })
        model.notices.onArrival = { [weak self] notice, external in
            guard let self else { return }
            if external { Task { await self.notifier.sendNotice(notice) } }
            if notice.kind.requiresPopup && self.model.notices.popupEnabled {
                guard !self.noticePresenter.isShowing else { return }
                self.showPreferences()
                guard let window = self.preferencesWindow else { return }
                self.noticePresenter.present(notice, from: self.model.notices, on: window) { [weak self] in
                    self?.model.requestedNoticePage = UUID()
                }
            }
        }
        notifier.notificationSelected = { [weak self] id in
            self?.model.notices.acknowledge(id)
            self?.model.requestedNoticePage = UUID(); self?.showPreferences()
        }
        model.notificationHandler = { [weak self] text in
            self?.model.notices.post(.activity, title: "工作提醒", body: text)
        }
        model.thermalNotificationHandler = { [weak self] text, _ in
            self?.model.notices.post(.thermal, title: "温度保护触发", body: text)
        }
        model.featureNotificationHandler = { [weak self] text, event in
            self?.model.notices.post(.activity, title: "工作会话", body: text, systemNotification: false)
            self?.notifier.send(text, event: event)
        }
        hotkeys.handler = { [weak self] id in
            guard let self else { return }
            self.model.quitWhenReady = false
            Task { await self.model.performShortcut(id) }
        }
        hotkeys.start()
        dimExitKeys.onKey = { [weak self] in
            Task { await self?.model.restoreDesktopBrightnessFromKey() }
        }
        dimExitKeys.startLocal()
        if !hotkeys.message.isEmpty { model.record(hotkeys.message) }
        let center = NSWorkspace.shared.notificationCenter
        for (name, text) in [(NSWorkspace.willSleepNotification, "系统即将休眠。"), (NSWorkspace.didWakeNotification, "系统已唤醒。"), (NSWorkspace.screensDidSleepNotification, "系统显示器已休眠。"), (NSWorkspace.screensDidWakeNotification, "系统显示器已唤醒。")] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    self.model.record(text)
                    if name == NSWorkspace.didWakeNotification, self.model.powerAnalysis.isPresented { await self.model.powerAnalysis.refresh(force: true) }
                    if name == NSWorkspace.screensDidWakeNotification {
                        self.model.workScreen.resumeAfterDisplayWake()
                        await self.model.applyWorkScreenPolicy(now: Date())
                    }

                }
            })
        }
        // A single poll stays current during control tracking as well as normal use.
        let poll = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                await self.model.tick(battery: nil)
                let now = Date()
                if now >= self.nextUpdateCheck {
                    self.nextUpdateCheck = now.addingTimeInterval(60)
                    if self.model.updates.isAvailable { await self.model.updates.check() }
                }
            }
        }
        poll.fireDate = Date().addingTimeInterval(1)
        automationTimer = poll
        RunLoop.main.add(poll, forMode: .common)
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.updatePanelAppearance() }
        })
        model.record("界面启动；连接后台任务服务，保留正在运行的任务。")
        updateMenu()
        if !model.preferences.bool(forKey: "orexin.HasConfiguredMode") { showPreferences() }
        Task {
            await model.connectTaskService()
            if model.behavior.startAtLaunch { await model.beginDefaultSession() }
        }
        Task { await notifier.requestIfNeeded() }
        nextUpdateCheck = Date().addingTimeInterval(60)
        if model.updates.isAvailable { Task { await model.updates.check() } }
    }
    /// AppKit can restore a panel hidden on deactivation without ordering it in.
    private func restoreHostedContent() {
        quickPanel.hostedContent?.restore(in: quickPanel)
        panel.hostedContent?.restore(in: panel)
        if let preferencesWindow { preferencesWindow.hostedContent?.restore(in: preferencesWindow) }
    }
    func applicationWillTerminate(_ notification: Notification) {
        dimExitKeys.stop(); automationTimer?.invalidate()
        model.historyStore.flush()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { showPreferences(); return true }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if allowExit { return .terminateNow }
        // Cancel this termination attempt; issue a fresh one only after cleanup succeeds.
        Task { await model.requestQuit() }
        return .terminateCancel
    }
    @objc func showPanel() {
        NSApp.setActivationPolicy(.regular)
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    @objc func selectMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let mode = WorkMode(rawValue: raw) else { return }
        model.quitWhenReady = false
        Task { await model.choose(mode) }
    }
    @objc func sleepNow() { Task { await model.choose(.normal, sleep: true) } }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func togglePopover() {
        if quickPanel.isVisible { quickPanel.orderOut(nil); return }
        positionQuickPanel()
        quickPanel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        Task { await model.refresh() }
    }
    private func positionQuickPanel() {
        guard let button = item.button, let statusWindow = button.window else { return }
        let anchor = statusWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = statusWindow.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero
        let x = max(screen.minX + 8, screen.maxX - quickPanel.frame.width - 8)
        let y = max(screen.minY + 8, anchor.minY - quickPanel.frame.height - 6)
        quickPanel.setFrameOrigin(NSPoint(x: x, y: y))
    }
    func showPreferences() {
        NSApp.setActivationPolicy(.regular)
        if preferencesWindow == nil {
            // A landscape starting size leaves room for the sidebar and control rows.
            // AppKit owns resizing; content must not replace the initial window size.
            let visible = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame.size ?? NSSize(width: 1200, height: 800)
            let size = NSSize(width: min(1280, visible.width - 48), height: min(780, visible.height - 64))
            let window = ConsoleWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.contentMinSize = NSSize(width: 860, height: 630)
            window.title = "Orexin"; window.isReleasedWhenClosed = false
            window.appearance = model.appearance.theme.appearance
            window.delegate = self
            window.isOpaque = false
            window.backgroundColor = .clear
            let host = NSHostingView(rootView: PreferencesView(model: model, hotkeys: hotkeys, notifier: notifier))
            host.sizingOptions = []
            window.contentView = host
            window.setContentSize(size)
            window.center(); preferencesWindow = window
            window.hostedContent = HostedWindowContent(host)
        }
        quickPanel.orderOut(nil)
        preferencesWindow?.makeKeyAndOrderFront(nil)
        preferencesWindow?.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    func windowDidResignKey(_ notification: Notification) {
        if notification.object as? NSWindow === quickPanel, quickPanel.childWindows?.contains(where: { $0.isVisible }) != true { quickPanel.orderOut(nil) }
    }
    func windowWillClose(_ notification: Notification) {
        let closing = notification.object as? NSWindow
        let anotherVisible = [preferencesWindow, panel].compactMap { $0 }.contains { $0 !== closing && $0.isVisible }
        if !anotherVisible { NSApp.setActivationPolicy(.accessory) }
    }
    private var panelTheme: AppearanceController.Theme?
    private var panelLayout: AppearanceController.MenuLayout?
    private func updatePanelAppearance() {
        panelTheme = model.appearance.theme
        panelLayout = model.appearance.menuLayout
        let quickSize = model.appearance.menuLayout.size(available: NSScreen.main?.visibleFrame.size ?? CGSize(width: 1280, height: 800))
        for window in [panel, quickPanel].compactMap({ $0 }) where window.frame.size != quickSize {
            window.setContentSize(quickSize)
            if window === panel { window.center() }
        }
        if quickPanel?.isVisible == true { positionQuickPanel() }
        let appearance = model.appearance.theme.appearance
        if NSApp.appearance != appearance { NSApp.appearance = appearance }
        for window in [preferencesWindow, panel, quickPanel].compactMap({ $0 }) where window.appearance != appearance {
            window.appearance = appearance
        }
    }
    private struct MenuInput: Equatable {
        let active, pending: WorkMode?
        let busy, error: Bool
        let image: ObjectIdentifier
        let language: AppLanguage
        let label: Bool
        let end: Date?
        let minutes: Int?
        let use24Hours: Bool
        let zone: TimeZone?
    }
    private var previousMenuInput: MenuInput?
    func updateMenu() {
        if panelTheme != model.appearance.theme || panelLayout != model.appearance.menuLayout {
            updatePanelAppearance()
        }
        let image = model.appearance.menuImage()
        let label = model.menuLabelEnabled
        let end = label ? model.menuDeadline : nil
        let input = MenuInput(active: model.active, pending: model.pending, busy: model.busy, error: model.error,
                              image: ObjectIdentifier(image), language: AppLanguage.selected, label: label,
                              end: end, minutes: model.appearance.showEndTime ? nil : end.map(model.remainingMinutes),
                              use24Hours: model.appearance.twentyFourHour, zone: end == nil ? nil : .current)
        guard input != previousMenuInput else { return }
        previousMenuInput = input
        if item.button?.image !== image { item.button?.image = image }
        let text = model.menuText
        let title = text.isEmpty ? "" : " " + text
        if item.button?.title != title {
            item.button?.title = title
            if quickPanel?.isVisible == true { positionQuickPanel() }
        }
        if item.button?.font?.pointSize != 11 { item.button?.font = .systemFont(ofSize: 11, weight: .medium) }
        let toolTip = "Orexin · " + model.headline
        if item.button?.toolTip != toolTip { item.button?.toolTip = toolTip }
    }
}

@main struct OrexinMain {
    @MainActor static func main() {
        if CommandLine.arguments.contains("--check-power-helper") || CommandLine.arguments.contains("--prepare-helper-update") {
            Task { @MainActor in
                do {
                    if CommandLine.arguments.contains("--prepare-helper-update") {
                        let state = try LocalControlSocket.call(.init("status"), path: TaskServiceLauncher.socketPath)
                        guard state.ok, state.mode == .normal, !state.tasks.contains(where: { $0.request.state == .active || $0.commandRunning }) else {
                            throw ModeError("请结束当前工作后再更新应用。")
                        }
                        try await PowerHelperLifecycle.shared.prepareUpdate()
                    } else { try await PowerHelperClient().ensureReady() }
                    print("Orexin system helper ready")
                    exit(0)
                } catch { fputs(error.localizedDescription + "\n", stderr); exit(1) }
            }
            RunLoop.main.run()
            return
        }
        // Older command-line tools start the service through the app executable.
        if CommandLine.arguments.contains("--task-service") { TaskServiceRuntime.runService() }
        let app = NSApplication.shared
        TerminalStyle.registerFonts()
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
