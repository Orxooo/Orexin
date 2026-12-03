// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation

/// Announces a thermal incident once, keeps a failed release pending until it
/// succeeds, and announces recovery once the reading falls below the threshold.
public struct ThermalGuard: Equatable, Sendable {
    public struct Assessment: Equatable, Sendable {
        public let announceIncident: Bool
        /// Whether the incident notice says Orexin is releasing work.
        public let releasing: Bool
        public let announceRecovery: Bool
        /// Cancel automation and release Orexin's power inhibitors.
        public let protect: Bool
    }
    public var cleanupPending = false
    public private(set) var incidentAnnounced = false
    public init() {}
    public mutating func assess(aboveThreshold: Bool, releaseEnabled: Bool) -> Assessment {
        let releasing = (releaseEnabled && aboveThreshold) || cleanupPending
        let announce = (aboveThreshold || cleanupPending) && !incidentAnnounced
        if announce { incidentAnnounced = true }
        let recovered = !releasing && !aboveThreshold && incidentAnnounced
        if recovered { incidentAnnounced = false }
        return Assessment(announceIncident: announce, releasing: releasing, announceRecovery: recovered, protect: releasing)
    }
}
