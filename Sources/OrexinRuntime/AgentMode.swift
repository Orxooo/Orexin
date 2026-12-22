// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation
import OrexinKit

/// Keep file checks off the UI thread. Only timestamps are needed, including
/// when an agent is waiting on a remote model and uses very little CPU.
actor AgentMonitor {
    private var detector = AgentDetector()
    private var nextCheck = Date.distantPast
    private var checked = Set<String>()
    private var writes = [String: Date]()
    private let home: URL

    init(home: URL = FileManager.default.homeDirectoryForCurrentUser) { self.home = home }

    func sample(custom: [String], now: Date) -> (AgentReading, ProcessDiscoverySnapshot) {
        let inventory = ProcessDiscovery.snapshot(for: .agents, now: now)
        let reading = detector.sample(custom: custom, now: now, inventory: inventory)
        return (supplement(reading, now: now), inventory)
    }

    func supplement(_ input: AgentReading, now: Date) -> AgentReading {
        var result = input
        if now >= nextCheck || input.running.contains(where: { !checked.contains($0) }) {
            checked = Set(input.running)
            nextCheck = now.addingTimeInterval(20)
            for name in input.running {
                writes[name] = latestWrite(name, now: now)
            }
        }
        for name in input.running where !result.working.contains(name) {
            if let date = writes[name], (0..<120).contains(now.timeIntervalSince(date)) {
                result.working.append(name)
            }
        }
        return result
    }

    private func latestWrite(_ name: String, now: Date) -> Date? {
        let fm = FileManager.default
        func children(_ folder: URL) -> [URL] {
            (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey, .isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
        }
        func modified(_ file: URL) -> Date? {
            try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
        }
        let folders: [URL]
        var extensions = ["jsonl"]
        switch name {
        case "Codex":
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy/MM/dd"
            folders = [now, now.addingTimeInterval(-86400)].map {
                home.appendingPathComponent(".codex/sessions/" + formatter.string(from: $0))
            }
        case "Claude Code": folders = children(home.appendingPathComponent(".claude/projects"))
        case "Gemini CLI":
            folders = children(home.appendingPathComponent(".gemini/tmp")).map { $0.appendingPathComponent("chats") }
            extensions.append("json")
        case "Copilot CLI": folders = children(home.appendingPathComponent(".copilot/session-state"))
        case "Cursor Agent":
            folders = children(home.appendingPathComponent(".cursor/chats")).flatMap(children)
            extensions += ["db", "db-wal", "json"]
        case "OpenCode":
            let folder = home.appendingPathComponent(".local/share/opencode")
            return ["opencode.db", "opencode.db-wal"].compactMap { modified(folder.appendingPathComponent($0)) }.max()
        default: return nil
        }
        return folders.flatMap(children).filter { extensions.contains($0.pathExtension) }.compactMap(modified).max()
    }
}

extension AppModel {
    package var customAgents: [String] {
        get { preferences.stringArray(forKey: "orexin.agentNames") ?? [] }
        set { preferences.set(newValue, forKey: "orexin.agentNames") }
    }

    package static func parsedAgents(_ text: String) -> [String]? {
        let names = text.split(whereSeparator: { ",，\n".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }
        guard names.allSatisfy(AgentDetector.validCustomName) else { return nil }
        return Array(Set(names)).sorted()
    }

    package func selectAI(_ names: [String]? = nil) async {
        if serviceSocket != nil {
            _ = await mutateCore("core-ai", mode: preferredAwakeMode, intent: .init(agentNames: names ?? customAgents))
        } else {
            await startAI(names ?? customAgents, mode: preferredAwakeMode)
        }
    }

    func startAI(_ names: [String], mode: WorkMode) async {
        guard !busy, pending == nil, pendingUnlockedGrantID == nil, !sessions.isActive, !sessions.isStarting, !thermalProtectionRequired, !thermalCleanupPending,
              mode != .normal, names.allSatisfy(AgentDetector.validCustomName) else {
            error = true; message = "当前无法切换到 AI 模式。"; return
        }
        customAgents = names
        if aiMonitor == nil { aiMonitor = AgentMonitor() }
        aiTarget = mode
        error = false
        await sampleAI(now: Date(), first: true)
    }

    func stopAI() {
        aiMonitor = nil
        aiReading = nil
        aiDemand = nil
    }

    @discardableResult func sampleAI(now: Date, first: Bool = false) async -> ProcessDiscoverySnapshot? {
        guard let monitor = aiMonitor, first || now.timeIntervalSince(lastAISample) >= 5 else { return nil }
        lastAISample = now
        let (reading, inventory) = await monitor.sample(custom: customAgents, now: now)
        guard monitor === aiMonitor, !busy, !thermalCleanupPending, !thermalProtectionRequired else { return nil }
        await applyAI(reading, first: first)
        return inventory
    }

    func applyAI(_ reading: AgentReading, first: Bool = false) async {
        let prior = aiDemand
        aiReading = reading
        guard reading.available else { return }
        // Keep an existing manual hold through the first CPU baseline.
        if first && !reading.running.isEmpty && reading.working.isEmpty && (manualWorkMode != nil || prior != nil) { return }
        let replacingManual = manualWorkMode != nil
        manualWorkMode = nil
        aiDemand = reading.working.isEmpty ? nil : aiTarget
        guard prior != aiDemand || replacingManual else { return }
        if aiDemand != nil {
            automaticSleepRevision += 1
            automation.cancelJobSleep()
            requestCountdownMode = nil
        }
        await reconcileWorkRequests()
        if error || pending != nil { stopAI() }
    }
}
