// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation

/// Reconnection state for an interface whose background service stopped answering.
/// Relaunches back off from 1 to 30 seconds; an outage is reported after 30 seconds.
public struct ServiceReconnectPolicy: Equatable, Sendable {
    public var enabled = false
    public var retryAt = Date.distantPast
    public private(set) var retryDelay: TimeInterval = 1
    public private(set) var failed = false
    public private(set) var outageBegan: Date?
    public init() {}
    /// Claims the next relaunch attempt, or returns false while backing off.
    public mutating func claimRelaunch(now: Date) -> Bool {
        guard enabled, now >= retryAt else { return false }
        retryAt = now.addingTimeInterval(retryDelay)
        retryDelay = min(retryDelay * 2, 30)
        return true
    }
    /// Clears the outage and returns whether the interface had been disconnected.
    @discardableResult public mutating func connected() -> Bool {
        defer { failed = false; retryAt = .distantPast; retryDelay = 1; outageBegan = nil }
        return failed
    }
    /// Records a failed refresh and returns whether the outage should be reported now.
    public mutating func recordFailure(at now: Date) -> Bool {
        let began = outageBegan ?? now
        outageBegan = began; failed = true
        return !enabled || now.timeIntervalSince(began) >= 30
    }
    /// A failed refresh that is still inside the quiet recovery window.
    public func isRecovering(at now: Date) -> Bool {
        failed && outageBegan.map { now.timeIntervalSince($0) < 30 } == true
    }
}
