// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import XCTest
import OrexinKit
@testable import OrexinApp
@testable import OrexinRuntime

@MainActor final class IncrementalStatusTests: XCTestCase {
    private final class Effects: SessionEffectManaging {
        func update(working: Bool, choices: SessionEffectChoices, directories: [URL], now: Date) -> SessionEffectReport { .init(displayAssertionActive: working && choices.preventDisplaySleep, screenSaverAssertionActive: working && choices.preventScreenSaver) }
        func release() {}
    }
    private func core() async -> AppModel {
        let value = AppModel(backend: AutomationBackend(), preferences: UserDefaults(suiteName: "IncrementalStatus." + UUID().uuidString)!, sessionEffects: Effects())
        value.thermalStateProvider = { .nominal }
        value.isTaskService = true
        value.serviceInfo = TaskServiceInfo(stateDirectory: "/tmp")
        await value.choose(.normal)
        return value
    }
    private func register(_ model: AppModel, _ title: String) async throws -> WorkRequestHandle {
        let handle = WorkRequestHandle()
        let reply = await model.handleTaskControl(.init("register", handle: handle, spec: .init(title: title)))
        XCTAssertTrue(reply.ok, reply.error ?? "")
        return handle
    }
    private func finish(_ model: AppModel, _ handle: WorkRequestHandle) async {
        let reply = await model.handleTaskControl(.init("complete", handle: handle, exitCode: 0))
        XCTAssertTrue(reply.ok, reply.error ?? "")
    }

    func testUnchangedSectionsAreOmittedOnlyForTheSameInstance() async throws {
        let model = await core()
        await finish(model, try await register(model, "finished"))
        _ = try await register(model, "running")
        let full = await model.handleTaskControl(.init("status"))
        XCTAssertEqual(full.tasks.count, 2)
        XCTAssertNotNil(full.timeline); XCTAssertNotNil(full.notices)

        var poll = ControlMessage("status"); poll.known = try XCTUnwrap(full.revisions)
        let partial = await model.handleTaskControl(poll)
        XCTAssertNil(partial.timeline); XCTAssertNil(partial.notices)
        XCTAssertEqual(partial.tasksArePartial, true)
        XCTAssertEqual(partial.tasks.map(\.request.spec.title), ["running"])

        model.record("系统已唤醒。")
        let afterRecord = await model.handleTaskControl(poll)
        XCTAssertNotNil(afterRecord.timeline)

        poll.known?.service = UUID()
        let other = await model.handleTaskControl(poll)
        XCTAssertEqual(other.tasks.count, 2)
        XCTAssertNil(other.tasksArePartial); XCTAssertNotNil(other.notices)
    }

    func testInterfaceMergesPartialTasksInRegistrationOrder() async throws {
        let core = await core()
        await finish(core, try await register(core, "first"))
        let second = try await register(core, "second")
        let gui = AppModel(backend: AutomationBackend(), preferences: UserDefaults(suiteName: "IncrementalStatus." + UUID().uuidString)!)
        gui.adoptServiceReply(await core.handleTaskControl(.init("status")))

        _ = try await register(core, "third")
        var poll = ControlMessage("status"); poll.known = gui.heldRevisions
        let partial = await core.handleTaskControl(poll)
        XCTAssertEqual(partial.tasksArePartial, true)
        gui.adoptServiceReply(partial)
        XCTAssertEqual(gui.workRequests.records.map(\.spec.title), ["first", "second", "third"])

        // A live request that settles changes the settled list, so the full list returns.
        await finish(core, second)
        poll.known = gui.heldRevisions
        let settled = await core.handleTaskControl(poll)
        XCTAssertNil(settled.tasksArePartial)
        gui.adoptServiceReply(settled)
        XCTAssertEqual(gui.workRequests.records.map(\.state), [.succeeded, .succeeded, .active])
    }

    func testSteadyPollOnlyPublishesClockAndAdoptsCoreBattery() async throws {
        let service = await core()
        let path = "/tmp/orxp-" + UUID().uuidString.prefix(8) + "/control.sock"
        let server = try LocalControlServer(path: path) { await service.handleTaskControl($0) }
        defer { server.stop() }
        let gui = AppModel(backend: AutomationBackend(), preferences: UserDefaults(suiteName: "IncrementalStatus." + UUID().uuidString)!)
        gui.serviceSocket = path
        service.battery = BatteryReading(percent: 75, onBattery: false)
        await gui.tick(battery: nil)
        XCTAssertEqual(gui.battery, service.battery)
        XCTAssertNil(gui.powerAnalysis.snapshot)
        var updates = 0, ticks = 0, menuUpdates = 0
        let subscriptions = [gui.objectWillChange, gui.sessions.objectWillChange,
                             gui.workScreen.objectWillChange, gui.behavior.objectWillChange].map {
            $0.sink { updates += 1 }
        }
        let clock = gui.clock.$now.dropFirst().sink { _ in ticks += 1 }
        defer { subscriptions.forEach { $0.cancel() }; clock.cancel() }
        gui.onUpdate = { menuUpdates += 1 }
        await gui.tick(battery: nil)
        XCTAssertEqual(updates, 0)
        XCTAssertEqual(ticks, 1)
        XCTAssertEqual(menuUpdates, 1)
        service.battery = BatteryReading(percent: 74, onBattery: true)
        await gui.tick(battery: nil)
        XCTAssertEqual(updates, 1)
        XCTAssertEqual(gui.battery, service.battery)
        service.battery = nil
        await gui.tick(battery: nil)
        XCTAssertNil(gui.battery)
    }

    func testSettledDeltaRepopulatesLookupAfterTransportLoss() async throws {
        let service = await core()
        await finish(service, try await register(service, "done"))
        let gui = AppModel(backend: AutomationBackend(), preferences: UserDefaults(suiteName: "IncrementalStatus." + UUID().uuidString)!)
        gui.adoptServiceReply(service.taskControlReply())
        let previous = gui.remoteTaskStatus
        gui.remoteTaskStatus = [:]
        let delta = service.taskControlReply(known: gui.heldRevisions)
        XCTAssertEqual(delta.tasksArePartial, true)
        XCTAssertTrue(delta.tasks.isEmpty)
        gui.adoptServiceReply(delta)
        XCTAssertEqual(gui.remoteTaskStatus, previous)
        XCTAssertEqual(gui.remoteTaskStatus.count, 1)
    }
}
