// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import XCTest
@testable import OrexinKit

final class LocalControlSocketTests: XCTestCase {
    private func temporaryPath(_ tag: String) -> String { "/tmp/orx-\(tag)-" + UUID().uuidString.prefix(8) + "/control.sock" }

    func testLargeReplyArrivesIntactAcrossManyReads() async throws {
        let path = temporaryPath("frame")
        let document = Data((0..<300_000).map { UInt8(truncatingIfNeeded: $0 % 251) })
        let server = try LocalControlServer(path: path) { _ in
            var reply = ControlReply(); reply.document = document; return reply
        }
        defer { server.stop() }
        let reply = try await runBlocking { try LocalControlSocket.call(.init("status"), path: path) }
        XCTAssertEqual(reply.document, document)
    }
    func testDefaultEndpointLivesInTheUsersApplicationSupportFolder() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        XCTAssertTrue(LocalControlSocket.defaultPath.hasPrefix(home + "/Library/Application Support/Orexin/"))
        XCTAssertNotEqual(LocalControlSocket.defaultPath, LocalControlSocket.legacyPath)
    }
    func testUpgradeAttachesToARunningLegacyCoreOnly() throws {
        let preferred = temporaryPath("new"), legacy = temporaryPath("old")
        XCTAssertEqual(LocalControlSocket.resolve(preferred: preferred, legacy: legacy), preferred)
        let old = try LocalControlServer(path: legacy) { _ in ControlReply() }
        XCTAssertEqual(LocalControlSocket.resolve(preferred: preferred, legacy: legacy), legacy)
        let current = try LocalControlServer(path: preferred) { _ in ControlReply() }
        XCTAssertEqual(LocalControlSocket.resolve(preferred: preferred, legacy: legacy), preferred)
        current.stop(); old.stop()
    }
    func testSlowHandlerTimesOutWhileRequestsStaySerial() async throws {
        actor Gate {
            var running = 0, peak = 0
            func enter() { running += 1; peak = max(peak, running) }
            func leave() { running -= 1 }
        }
        let gate = Gate(), path = temporaryPath("serial")
        let server = try LocalControlServer(path: path, replyTimeout: 0.3) { request in
            await gate.enter()
            try? await Task.sleep(for: .milliseconds(request.operation == "slow" ? 2_000 : 50))
            await gate.leave()
            return ControlReply()
        }
        defer { server.stop() }
        let start = Date()
        let slow = try await runBlocking { try LocalControlSocket.call(.init("slow"), path: path) }
        XCTAssertFalse(slow.ok)
        XCTAssertEqual(slow.error, "Application did not respond in time")
        XCTAssertLessThan(Date().timeIntervalSince(start), 1.5)
        try await Task.sleep(for: .milliseconds(1_800))
        let replies = try await withThrowingTaskGroup(of: ControlReply.self) { group in
            // Clients live in other processes; keep their blocking reads off the concurrency pool.
            for _ in 0..<4 { group.addTask { try await runBlocking { try LocalControlSocket.call(.init("fast"), path: path) } } }
            return try await group.reduce(into: []) { $0.append($1) }
        }
        XCTAssertTrue(replies.allSatisfy(\.ok))
        let peak = await gate.peak
        XCTAssertEqual(peak, 1, "Handlers must not overlap except after a timeout.")
    }
}
