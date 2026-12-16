// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import XCTest
@testable import OrexinRuntime

final class AgentDetectorTests: XCTestCase {
    private func sample(_ name: String, _ cpu: Double, pid: Int32 = 1, start: UInt64 = 100) -> AgentDetector.Sample {
        .init(id: .init(pid: pid, startedSeconds: start, startedMicroseconds: 0), executable: name, cpuSeconds: cpu)
    }

    func testOpenIdleWorkingGraceAndExit() {
        let start = Date()
        var detector = AgentDetector()
        let idle = sample("codex", 10, pid: 2)
        let initial = detector.update([sample("codex", 5), idle, sample("Claude", 7, pid: 3)], now: start)
        XCTAssertEqual(initial.running, ["Claude", "Codex"])
        XCTAssertEqual(initial.working, [])
        let busy = [sample("codex", 5.1), idle, sample("Claude", 7.01, pid: 3)]
        for seconds in stride(from: 5, through: 120, by: 5) {
            XCTAssertEqual(detector.update(busy, now: start.addingTimeInterval(Double(seconds))).working, ["Codex"])
        }
        XCTAssertEqual(detector.update(busy, now: start.addingTimeInterval(125)).working, [])
        XCTAssertEqual(detector.update([sample("codex", 6), idle], now: start.addingTimeInterval(130)).working, ["Codex"])
        XCTAssertEqual(detector.update([idle], now: start.addingTimeInterval(135)).working, [])
        XCTAssertEqual(detector.update([], now: start.addingTimeInterval(140)).running, [])
    }

    func testVersionedClaudeAndPIDReuse() {
        XCTAssertEqual(AgentDetector.executable("/Users/demo/.local/share/claude/versions/2.1.348"), "claude")
        var detector = AgentDetector()
        let now = Date()
        _ = detector.update([sample("claude", 1)], now: now)
        XCTAssertEqual(detector.update([sample("claude", 2)], now: now.addingTimeInterval(5)).working, ["Claude Code"])
        XCTAssertEqual(detector.update([sample("claude", 3, start: 101)], now: now.addingTimeInterval(10)).working, [])
    }

    func testRealCustomExecutableUsesExactNameAndActivity() throws {
        let process = try XCTUnwrap(ProcessDiscovery.process(pid: getpid()))
        let name = URL(fileURLWithPath: process.executablePath).lastPathComponent
        var detector = AgentDetector()
        XCTAssertFalse(detector.sample(custom: [String(name.dropLast())], now: Date()).running.contains(name))
        let first = detector.sample(custom: [name], now: Date())
        XCTAssertTrue(first.available)
        XCTAssertTrue(first.running.contains(name))
        XCTAssertTrue(first.working.contains(name))
        XCTAssertTrue(detector.sample(custom: [name], now: Date()).working.contains(name))
        XCTAssertFalse(detector.sample(custom: [], now: Date()).running.contains(name))
    }
    func testAgentCommandsAndServiceExclusions() {
        func launch(_ executable: String, _ args: String...) -> AgentDetector.Launch? {
            AgentDetector.classify(executable, arguments: args, custom: ["research"])
        }
        XCTAssertEqual(launch("codex", "exec")?.ongoing, true)
        XCTAssertEqual(launch("claude", "-p")?.ongoing, true)
        XCTAssertEqual(launch("claude", "-p", "--input-format", "stream-json")?.ongoing, false)
        XCTAssertEqual(launch("node", "/lib/node_modules/@google/gemini-cli/dist/index.js", "--prompt")?.name, "gemini")
        XCTAssertEqual(launch("python3.12", "-m", "research")?.ongoing, true)
        XCTAssertEqual(launch("node", "/lib/research.ts")?.ongoing, true)
        XCTAssertNil(launch("codex", "mcp-server"))
        XCTAssertNil(launch("claude", "mcp", "serve"))
        XCTAssertNil(launch("claude", "--chrome-native-host"))
        XCTAssertNil(launch("python", "-c", "research"))
        XCTAssertNil(launch("node", "other.js", "research"))
        for name in ["node", "python3.12", "zsh", "claude", "foo bar", "/bin/sh"] {
            XCTAssertFalse(AgentDetector.validCustomName(name))
        }
    }

    func testRealCustomScript() throws {
        let name = "orexin-" + UUID().uuidString
        let script = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".sh")
        try "read value".write(to: script, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: script) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [script.path]
        let input = Pipe()
        process.standardInput = input
        try process.run()
        defer { input.fileHandleForWriting.closeFile(); process.waitUntilExit() }
        var detector = AgentDetector()
        XCTAssertTrue(detector.sample(custom: [name], now: Date()).working.contains(name))
    }
}
