// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import XCTest
import OrexinKit
@testable import OrexinApp
@testable import OrexinRuntime

@MainActor final class LocalPersistenceTests: XCTestCase {
    private var directory: URL!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("OrexinPersistenceTests-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func model() -> AppModel {
        AppModel(backend: AutomationBackend(), preferences: UserDefaults(suiteName: "LocalPersistenceTests." + UUID().uuidString)!,
                 jobLogDirectory: directory.appendingPathComponent("Task Logs"))
    }

    private func modificationDate(_ url: URL) throws -> Date? {
        try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
    }

    func testUnchangedPlanHistoryIsNotRewritten() throws {
        let model = model()
        let url = directory.appendingPathComponent("execution-plans.json")
        model.planHistoryURL = url
        try model.savePlans()
        let past = Date(timeIntervalSince1970: 1_000_000)
        try FileManager.default.setAttributes([.modificationDate: past], ofItemAtPath: url.path)

        try model.savePlans()
        XCTAssertEqual(try modificationDate(url), past)

        model.planRuns.append(try PlanRun(plan: ExecutionPlan(title: "Check", tasks: [.init(id: "a", command: "true", directory: "/tmp")])))
        try model.savePlans()
        XCTAssertNotEqual(try modificationDate(url), past)
        XCTAssertEqual(try ControlCoding.decode([PlanRun].self, from: Data(contentsOf: url)).count, 1)
    }

    func testPruneRemovesOnlyOldLogsWithoutRetainedOwner() throws {
        let model = model()
        let logs = model.jobLogDirectory
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        let running = UUID(), plan = try PlanRun(plan: ExecutionPlan(title: "Kept", tasks: [.init(id: "a", command: "true", directory: "/tmp")]))
        model.runningCommandIDs.insert(running)
        model.planRuns = [plan]
        let old = Date(timeIntervalSinceNow: -7200)
        func create(_ name: String, directory isDirectory: Bool = false, modified: Date = old) throws -> URL {
            let url = logs.appendingPathComponent(name)
            if isDirectory {
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
                try Data().write(to: url.appendingPathComponent("a.log"))
            } else { try Data().write(to: url) }
            try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
            return url
        }
        let runningLog = try create("task-\(running.uuidString).log")
        let keptPlan = try create("plan-\(plan.id.uuidString)", directory: true)
        let orphanLog = try create("task-\(UUID().uuidString).log")
        let orphanPlan = try create("plan-\(UUID().uuidString)", directory: true)
        let recentOrphan = try create("task-\(UUID().uuidString).log", modified: Date())
        let unrelated = try create("notes.txt")

        model.pruneTaskLogs()

        for kept in [runningLog, keptPlan, recentOrphan, unrelated] { XCTAssertTrue(FileManager.default.fileExists(atPath: kept.path), kept.lastPathComponent) }
        for removed in [orphanLog, orphanPlan] { XCTAssertFalse(FileManager.default.fileExists(atPath: removed.path), removed.lastPathComponent) }
    }
}
