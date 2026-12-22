// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import XCTest
@testable import OrexinApp
@testable import OrexinRuntime

@MainActor final class HistoryStoreTests: XCTestCase {
    func testClearPersistsEmptyHistoryAndPreservesOtherFiles() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("OrexinHistoryTests-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let historyURL = directory.appendingPathComponent("history.json")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = HistoryStore(url: historyURL)
        store.append("模式已核验：桌面工作")
        store.append("检测到屏幕亮起。")
        let unrelatedURL = directory.appendingPathComponent("unrelated.json")
        let unrelatedData = Data("preserve sibling file".utf8)
        try unrelatedData.write(to: unrelatedURL)

        try store.clear()

        XCTAssertTrue(store.entries.isEmpty)
        XCTAssertEqual(try String(contentsOf: historyURL, encoding: .utf8), "[]")
        XCTAssertTrue(HistoryStore(url: historyURL).entries.isEmpty)
        XCTAssertEqual(try Data(contentsOf: unrelatedURL), unrelatedData)
        store.append("应用启动")
        store.flush()
        XCTAssertEqual(HistoryStore(url: historyURL).entries.map(\.text), ["应用启动"])
    }

    func testIncrementalHistoryMatchesFullPresentationAfterReplacementAndReordering() async {
        let builder = HistoryRecordsView.EntryBuilder(twentyFourHour: true)
        let entries = [HistoryEntry(text: "系统已唤醒。"), HistoryEntry(text: "会话开始"), HistoryEntry(text: "应用启动")]
        _ = await builder.prepare(entries)
        var changed = entries[0]
        changed.text = "工作请求失败"
        changed.context = .init(kind: .request, requestIDs: [UUID()])
        changed.date.addTimeInterval(3600)
        let updated = [HistoryEntry(text: "模式切换"), entries[2], changed]
        let result = await builder.prepare(updated)
        let rebuilt = await HistoryRecordsView.EntryBuilder(twentyFourHour: true).prepare(updated)
        XCTAssertEqual(result, rebuilt)
        XCTAssertEqual(result.last?.state, .warning)
        XCTAssertTrue(result.last?.searchable.contains("工作请求失败") == true)
        let cleared = await builder.prepare([])
        XCTAssertTrue(cleared.isEmpty)
    }

    func testBatchHistoryPersistsNewestFirstAndClearOrdersPendingWrites() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("history.json")
        let store = HistoryStore(url: url)
        store.append("prior")
        store.append(contentsOf: [HistoryEntry(text: "first"), HistoryEntry(text: "second")])
        store.flush()
        XCTAssertEqual(HistoryStore(url: url).entries.map(\.text), ["second", "first", "prior"])
        for i in 0..<100 { store.append("event \(i)") }
        try store.clear()
        store.flush()
        XCTAssertTrue(HistoryStore(url: url).entries.isEmpty)
    }

    func testPowerAssertionChangesKeepTheirOwnAllowance() {
        let store = HistoryStore(url: nil)
        store.append("模式已核验：桌面工作", context: HistoryContext(kind: .mode))
        for index in 0..<(HistoryStore.maximumAssertionEntries + 20) {
            store.append("电源断言变化：\(index)", context: HistoryContext(kind: .powerAssertion))
        }
        store.append("系统已唤醒。")
        XCTAssertEqual(store.entries.filter { $0.context?.kind == .powerAssertion }.count, HistoryStore.maximumAssertionEntries)
        XCTAssertEqual(store.entries.first?.text, "系统已唤醒。")
        XCTAssertEqual(store.entries.last?.text, "模式已核验：桌面工作")
    }

    func testLegacyAssertionEntriesUseTheAssertionAllowanceOnLoad() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("OrexinHistoryTests-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let historyURL = directory.appendingPathComponent("history.json")
        let legacy = (0..<80).map { HistoryEntry(text: "电源断言变化：\($0)") } + [HistoryEntry(text: "应用启动")]
        try JSONEncoder().encode(legacy).write(to: historyURL)
        let entries = HistoryStore(url: historyURL).entries
        XCTAssertEqual(entries.count, HistoryStore.maximumAssertionEntries + 1)
        XCTAssertEqual(entries.last?.text, "应用启动")
    }

    func testFailedAtomicClearPreservesInMemoryEntriesAndDestination() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("OrexinHistoryTests-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        // A directory at the JSON destination makes the atomic file write fail.
        let historyURL = directory.appendingPathComponent("history.json", isDirectory: true)
        try FileManager.default.createDirectory(at: historyURL, withIntermediateDirectories: true)
        let sentinelURL = historyURL.appendingPathComponent("keep.json")
        let sentinelData = Data("do not remove destination contents".utf8)
        try sentinelData.write(to: sentinelURL)
        let store = HistoryStore(url: historyURL)
        store.entries = [HistoryEntry(text: "待保留记录")]
        let originalIDs = store.entries.map(\.id)
        let originalDates = store.entries.map(\.date)
        let originalTexts = store.entries.map(\.text)

        XCTAssertThrowsError(try store.clear())

        XCTAssertEqual(store.entries.map(\.id), originalIDs)
        XCTAssertEqual(store.entries.map(\.date), originalDates)
        XCTAssertEqual(store.entries.map(\.text), originalTexts)
        XCTAssertEqual(try Data(contentsOf: sentinelURL), sentinelData)
        var isDirectory: ObjCBool = false
        XCTAssertTrue(FileManager.default.fileExists(atPath: historyURL.path, isDirectory: &isDirectory))
        XCTAssertTrue(isDirectory.boolValue)
    }
}
