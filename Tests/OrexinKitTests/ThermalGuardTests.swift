// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import XCTest
@testable import OrexinKit

final class ThermalGuardTests: XCTestCase {
    func testIncidentIsAnnouncedOnceAndRecoveryAfterCooling() {
        var guardState = ThermalGuard()
        let first = guardState.assess(aboveThreshold: true, releaseEnabled: true)
        XCTAssertEqual(first, .init(announceIncident: true, releasing: true, announceRecovery: false, protect: true))
        XCTAssertFalse(guardState.assess(aboveThreshold: true, releaseEnabled: true).announceIncident)
        let cooled = guardState.assess(aboveThreshold: false, releaseEnabled: true)
        XCTAssertEqual(cooled, .init(announceIncident: false, releasing: false, announceRecovery: true, protect: false))
        XCTAssertEqual(guardState.assess(aboveThreshold: false, releaseEnabled: true),
                       .init(announceIncident: false, releasing: false, announceRecovery: false, protect: false))
    }
    func testDisabledReleaseStillAnnouncesWithoutProtecting() {
        var guardState = ThermalGuard()
        XCTAssertEqual(guardState.assess(aboveThreshold: true, releaseEnabled: false),
                       .init(announceIncident: true, releasing: false, announceRecovery: false, protect: false))
        XCTAssertTrue(guardState.assess(aboveThreshold: false, releaseEnabled: false).announceRecovery)
    }
    func testPendingCleanupKeepsProtectingAfterTheReadingCools() {
        var guardState = ThermalGuard()
        _ = guardState.assess(aboveThreshold: true, releaseEnabled: true)
        guardState.cleanupPending = true
        let retry = guardState.assess(aboveThreshold: false, releaseEnabled: true)
        XCTAssertTrue(retry.protect, "A failed release is retried even when the next reading is cooler.")
        XCTAssertFalse(retry.announceRecovery)
        guardState.cleanupPending = false
        XCTAssertTrue(guardState.assess(aboveThreshold: false, releaseEnabled: true).announceRecovery)
    }
}
