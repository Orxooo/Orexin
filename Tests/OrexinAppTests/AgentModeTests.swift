// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import XCTest
@testable import OrexinRuntime
import OrexinKit

@MainActor final class AgentModeTests: XCTestCase {
    private func makeModel() -> AppModel {
        let prefs = UserDefaults(suiteName: "OrexinAI." + UUID().uuidString)!
        let model = AppModel(backend: AutomationBackend(), preferences: prefs, sessionEffects: VerifiedAwakeEffects())
        model.thermalStateProvider = { .nominal }
        return model
    }
    private let idle = AgentReading(running: ["Codex"], working: [], available: true)
    private let busy = AgentReading(running: ["Codex"], working: ["Codex"], available: true)

    func testAwakeHandoffIdleRestartAndManualOverride() async {
        let model = makeModel()
        await model.selectWorkPreset(.desk)
        model.aiMonitor = AgentMonitor()
        await model.applyAI(idle, first: true)
        XCTAssertEqual(model.active, .desk)
        await model.applyAI(busy)
        XCTAssertNil(model.manualWorkMode)
        XCTAssertTrue(model.verifiedWork)
        await model.applyAI(idle)
        XCTAssertEqual(model.active, .normal)
        XCTAssertNotNil(model.aiReading)
        await model.applyAI(busy)
        XCTAssertTrue(model.verifiedWork)
        await model.selectWorkPreset(.desk)
        XCTAssertNil(model.aiReading)
        XCTAssertNil(model.aiMonitor)
        await model.choose(.normal)
    }

    func testAIReleasesOnlyItsOwnDemand() async throws {
        let model = makeModel()
        await model.choose(.normal)
        model.aiMonitor = AgentMonitor()
        model.aiTarget = .background
        await model.applyAI(busy)
        XCTAssertEqual(model.active, .background)
        let handle = try await model.registerWork(.init(title: "Build"))
        await model.applyAI(idle)
        XCTAssertEqual(model.active, .desk)
        XCTAssertEqual(model.workRequests.active.map(\.id), [handle.id])
        await model.choose(.normal)
        XCTAssertNil(model.aiMonitor)
    }

    func testRecentWritesRequireLiveAgentAndExpire() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: home) }
        let folder = home.appendingPathComponent(".claude/projects/demo")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appendingPathComponent("session.jsonl"))
        let monitor = AgentMonitor(home: home)
        let live = AgentReading(running: ["Claude Code"], working: [], available: true)
        let now = Date()
        let active = await monitor.supplement(live, now: now)
        XCTAssertEqual(active.working, ["Claude Code"])
        let exited = await monitor.supplement(idle, now: now)
        XCTAssertTrue(exited.working.isEmpty)
        let quiet = await monitor.supplement(live, now: now.addingTimeInterval(121))
        XCTAssertTrue(quiet.working.isEmpty)
    }

    func testThermalProtectionDisarmsMonitoringEvenWhenQuiet() async {
        let model = makeModel()
        await model.choose(.normal)
        model.aiMonitor = AgentMonitor()
        await model.applyAI(idle)
        model.thermalStateProvider = { .critical }
        _ = await model.protectFromThermalPressure()
        XCTAssertNil(model.aiMonitor)
        XCTAssertNil(model.aiReading)
    }

    func testCustomAgentInput() {
        XCTAssertEqual(AppModel.parsedAgents("worker.py， my-bot, worker.py"), ["my-bot", "worker.py"])
        XCTAssertEqual(AppModel.parsedAgents(""), [])
        XCTAssertNil(AppModel.parsedAgents("my-bot, node"))
    }

    func testCoreAIControlAndStop() async throws {
        let service = makeModel()
        service.isTaskService = true
        service.serviceInfo = TaskServiceInfo(stateDirectory: "/tmp")
        await service.choose(.normal)
        let executable = try XCTUnwrap(ProcessDiscovery.process(pid: getpid())).executablePath
        let name = URL(fileURLWithPath: executable).lastPathComponent
        let client = makeModel()
        let path = "/tmp/orx-ag-" + UUID().uuidString.prefix(8) + "/control.sock"
        let server = try LocalControlServer(path: path) { await service.handleTaskControl($0) }
        defer { server.stop() }
        client.serviceSocket = path
        await client.selectAI([name])
        XCTAssertTrue(client.aiReading?.working.contains(name) == true, client.message)
        XCTAssertTrue(service.verifiedWork)
        await client.choose(.normal)
        XCTAssertNil(client.aiReading)
        XCTAssertNil(service.aiMonitor)
        XCTAssertEqual(service.active, .normal)
    }
}
