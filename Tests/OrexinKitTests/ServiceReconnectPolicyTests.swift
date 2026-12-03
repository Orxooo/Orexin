// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import XCTest
import OrexinKit

final class ServiceReconnectPolicyTests: XCTestCase {
    func testRelaunchesBackOffToThirtySecondsAndResetAfterConnecting() {
        var policy = ServiceReconnectPolicy()
        let start = Date(timeIntervalSince1970: 1_000)
        XCTAssertFalse(policy.claimRelaunch(now: start), "A disabled interface never relaunches its service.")
        policy.enabled = true
        var now = start, delays: [TimeInterval] = []
        for _ in 0..<7 {
            XCTAssertTrue(policy.claimRelaunch(now: now))
            XCTAssertFalse(policy.claimRelaunch(now: now), "One relaunch per backoff window.")
            delays.append(policy.retryAt.timeIntervalSince(now))
            now = policy.retryAt
        }
        XCTAssertEqual(delays, [1, 2, 4, 8, 16, 30, 30])
        XCTAssertFalse(policy.connected())
        XCTAssertTrue(policy.claimRelaunch(now: now))
        XCTAssertEqual(policy.retryAt.timeIntervalSince(now), 1)
    }
    func testOutageIsReportedAfterThirtySecondsUnlessRecoveryIsDisabled() {
        var policy = ServiceReconnectPolicy()
        let start = Date(timeIntervalSince1970: 1_000)
        XCTAssertTrue(policy.recordFailure(at: start), "Without recovery a failure is reported at once.")
        policy.connected()
        policy.enabled = true
        XCTAssertFalse(policy.recordFailure(at: start))
        XCTAssertTrue(policy.isRecovering(at: start.addingTimeInterval(29)))
        XCTAssertFalse(policy.recordFailure(at: start.addingTimeInterval(29)))
        XCTAssertTrue(policy.recordFailure(at: start.addingTimeInterval(30)))
        XCTAssertFalse(policy.isRecovering(at: start.addingTimeInterval(30)))
        XCTAssertTrue(policy.connected(), "Connecting reports that an outage ended.")
        XCTAssertFalse(policy.failed)
        XCTAssertNil(policy.outageBegan)
    }
}
