// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import XCTest
import OrexinKit
@testable import OrexinApp
@testable import OrexinRuntime

@MainActor final class PreferenceRelayTests: XCTestCase {
    func testWritesInOneProcessReachObservers() async {
        let suite = "PreferenceRelayTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let name = "com.orxooo.Orexin.tests." + UUID().uuidString
        let relayed = expectation(description: "relayed")
        relayed.assertForOverFulfill = false
        let observer = PreferenceChangeRelay(observing: name) { relayed.fulfill() }
        let publisher = PreferenceChangeRelay(publishing: defaults, name: name)
        defaults.set(true, forKey: "orexin.test.flag")
        await fulfillment(of: [relayed], timeout: 5)
        observer.stop(); publisher.stop()
    }

    func testStatusPollsLeaveSettingsToTheRelayButCommandsReadThemFirst() async {
        let model = AppModel(backend: AutomationBackend(), preferences: UserDefaults(suiteName: "PreferenceRelayTests." + UUID().uuidString)!)
        model.isTaskService = true
        XCTAssertTrue(model.triggers.enabled)
        model.preferences.set(false, forKey: "orexin.NativeTriggersEnabled.v1")
        _ = await model.handleTaskControl(.init("status"))
        XCTAssertTrue(model.triggers.enabled)
        _ = await model.handleTaskControl(.init("cancel-sleep"))
        XCTAssertFalse(model.triggers.enabled)
    }

    func testLoadingSessionSettingsKeepsStoredDriveAliveChoice() {
        let suite = "PreferenceRelayTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "orexin.session.preventDisplaySleep")
        defaults.set(true, forKey: "orexin.session.driveAlive")
        nonisolated(unsafe) var writes = 0
        let observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: defaults, queue: nil) { _ in writes += 1 }
        defer { NotificationCenter.default.removeObserver(observer) }
        let sessions = SessionController(preferences: defaults)
        XCTAssertTrue(sessions.driveAlive)
        XCTAssertTrue(defaults.bool(forKey: "orexin.session.driveAlive"))
        XCTAssertEqual(writes, 0)
    }

    func testReloadingUnchangedSessionSettingsWritesNothing() {
        let suite = "PreferenceRelayTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let sessions = SessionController(preferences: defaults)
        sessions.endCondition = .duration; sessions.durationMinutes = 90; sessions.driveAlive = true
        sessions.endDate = Date(timeIntervalSince1970: 2_000_000_000)
        let screen = WorkScreenPolicy(preferences: defaults, runtimeEnabled: false, monitorKeyboard: false)
        nonisolated(unsafe) var writes = 0
        let observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: defaults, queue: nil) { _ in writes += 1 }
        defer { NotificationCenter.default.removeObserver(observer) }
        sessions.reloadConfiguration()
        screen.reloadConfiguration()
        XCTAssertEqual(writes, 0)
        XCTAssertEqual(sessions.durationMinutes, 90)
        XCTAssertTrue(sessions.driveAlive)
    }
}
