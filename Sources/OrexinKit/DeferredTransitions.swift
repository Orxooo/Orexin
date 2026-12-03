// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation

/// Stop and sleep requests that arrive while a mode transition is running.
/// A stop runs first; a queued sleep runs only if its revision is still current.
public struct DeferredTransitions: Equatable, Sendable {
    public struct Sleep: Equatable, Sendable {
        public let battery: Bool
        public let revision: Int
    }
    public enum Next: Equatable, Sendable { case none, stop, sleep(battery: Bool), staleSleep }
    public private(set) var stop = false
    public private(set) var sleep: Sleep?
    public init() {}
    public mutating func queueStop() { stop = true }
    /// A battery sleep never replaces a queued sleep; any other automatic sleep does.
    public mutating func queueSleep(battery: Bool, revision: Int) {
        if sleep == nil || !battery { sleep = Sleep(battery: battery, revision: revision) }
    }
    public mutating func next(currentRevision: Int) -> Next {
        if stop { stop = false; return .stop }
        guard let queued = sleep else { return .none }
        sleep = nil
        return queued.revision == currentRevision ? .sleep(battery: queued.battery) : .staleSleep
    }
}
