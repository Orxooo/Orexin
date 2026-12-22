// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import XCTest
import Darwin
@testable import OrexinApp
@testable import OrexinRuntime

final class ProcessDiscoveryTests: XCTestCase {
    func testCurrentUserProcessHasStableNativeIdentityWithoutArguments() throws {
        let current = try XCTUnwrap(ProcessDiscovery.process(pid: getpid()))
        XCTAssertEqual(current.identity.pid, getpid())
        XCTAssertGreaterThan(current.identity.startedSeconds, 0)
        XCTAssertTrue(current.executablePath.hasPrefix("/")); XCTAssertFalse(current.name.isEmpty)
        XCTAssertEqual(ProcessDiscovery.presence(of: current.identity), .running)
        let recycled = NativeProcessIdentity(pid: current.identity.pid, startedSeconds: current.identity.startedSeconds + 1, startedMicroseconds: current.identity.startedMicroseconds)
        XCTAssertEqual(ProcessDiscovery.presence(of: recycled), .exited)
        let snapshot = ProcessDiscovery.snapshot()
        XCTAssertTrue(snapshot.isAvailable)
        XCTAssertTrue(snapshot.processes.contains { $0.identity == current.identity })
        XCTAssertTrue(zip(snapshot.processes, snapshot.processes.dropFirst()).allSatisfy { a, b in
            let comparison = a.name.localizedStandardCompare(b.name)
            return comparison == .orderedSame ? a.id.pid < b.id.pid : comparison == .orderedAscending
        })
    }
    func testNativeIdentityReportsOwnedProcessExit() throws {
        let child = Process(); child.executableURL = URL(fileURLWithPath: "/bin/sleep"); child.arguments = ["0.2"]
        try child.run()
        let running = try XCTUnwrap(ProcessDiscovery.process(pid: child.processIdentifier))
        XCTAssertEqual(ProcessDiscovery.presence(of: running.identity), .running)
        child.waitUntilExit()
        XCTAssertEqual(ProcessDiscovery.presence(of: running.identity), .exited)
    }
    func testRepeatedSnapshotsFollowExecInTheSameProcess() throws {
        let shell = Process(); shell.executableURL = URL(fileURLWithPath: "/bin/sh")
        shell.arguments = ["-c", "/bin/sleep 0.6; exec /bin/sleep 5"]
        try shell.run()
        defer { shell.terminate() }
        let pid = shell.processIdentifier
        let before = try XCTUnwrap(ProcessDiscovery.snapshot().processes.first { $0.identity.pid == pid })
        XCTAssertNotEqual(before.executablePath, "/bin/sleep")
        let deadline = Date().addingTimeInterval(5)
        var after: DiscoveredProcess?
        repeat {
            Thread.sleep(forTimeInterval: 0.1)
            after = ProcessDiscovery.snapshot().processes.first { $0.identity.pid == pid }
        } while after?.executablePath != "/bin/sleep" && Date() < deadline
        XCTAssertEqual(after?.identity, before.identity)
        XCTAssertEqual(after?.executablePath, "/bin/sleep")
    }
    func testIncompleteSnapshotCannotEstablishAbsence() {
        XCTAssertFalse(ProcessDiscoverySnapshot(processes: [], unavailableCount: 1, isAvailable: true).isComplete)
        XCTAssertFalse(ProcessDiscoverySnapshot(processes: [], unavailableCount: 0, isAvailable: false).isComplete)
        XCTAssertTrue(ProcessDiscoverySnapshot(processes: [], unavailableCount: 0, isAvailable: true).isComplete)
    }
}
