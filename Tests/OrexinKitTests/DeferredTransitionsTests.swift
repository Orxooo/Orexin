// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import XCTest
@testable import OrexinKit

final class DeferredTransitionsTests: XCTestCase {
    func testStopRunsBeforeAQueuedSleepThatStaysQueued() {
        var queue = DeferredTransitions()
        queue.queueSleep(battery: false, revision: 3)
        queue.queueStop()
        XCTAssertEqual(queue.next(currentRevision: 3), .stop)
        XCTAssertEqual(queue.next(currentRevision: 3), .sleep(battery: false))
        XCTAssertEqual(queue.next(currentRevision: 3), DeferredTransitions.Next.none)
    }
    func testBatterySleepDoesNotReplaceAQueuedSleepButOthersDo() {
        var queue = DeferredTransitions()
        queue.queueSleep(battery: false, revision: 1)
        queue.queueSleep(battery: true, revision: 2)
        XCTAssertEqual(queue.sleep, .init(battery: false, revision: 1))
        queue.queueSleep(battery: false, revision: 2)
        XCTAssertEqual(queue.sleep, .init(battery: false, revision: 2))
        var battery = DeferredTransitions()
        battery.queueSleep(battery: true, revision: 1)
        battery.queueSleep(battery: false, revision: 1)
        XCTAssertEqual(battery.sleep, .init(battery: false, revision: 1))
    }
    func testSleepFromAnEarlierRevisionIsDropped() {
        var queue = DeferredTransitions()
        queue.queueSleep(battery: true, revision: 4)
        XCTAssertEqual(queue.next(currentRevision: 5), .staleSleep)
        XCTAssertNil(queue.sleep)
    }
    func testCoveringModePrefersLidClosedThenDesk() {
        XCTAssertEqual(WorkMode.covering([nil, .desk, .background]), .background)
        XCTAssertEqual(WorkMode.covering([.normal, .desk]), .desk)
        XCTAssertEqual(WorkMode.covering([nil, .normal]), .normal)
        XCTAssertEqual(WorkMode.covering([]), .normal)
    }
}
