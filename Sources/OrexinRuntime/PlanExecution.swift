// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation
import OrexinKit

extension AppModel {
    func recoverPlans(from url: URL) throws {
        planHistoryURL = url; savedPlanRuns = nil
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        planRuns = try ControlCoding.decode([PlanRun].self, from: Data(contentsOf: url))
        for i in planRuns.indices { planRuns[i].recover(now: Date()) }
        try savePlans()
    }
    func savePlans() throws {
        // Copy-on-write keeps the last successful save cheap to compare before encoding.
        guard let url = planHistoryURL, savedPlanRuns != planRuns else { return }
        let terminal = planRuns.filter { $0.state.terminal }.map(\.id)
        if terminal.count > 30 {
            // A long-running plan can finish after 30 newer ones. Keep it through handle release.
            let expired = Set(terminal.filter { planHandles[$0] == nil }.prefix(terminal.count - 30))
            planRuns.removeAll { expired.contains($0.id) }
        }
        let data = try ControlCoding.encode(planRuns)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        savedPlanRuns = planRuns
    }
    @discardableResult func startPlan(_ plan: ExecutionPlan, id: UUID = UUID(), requestSpec: WorkRequestSpec? = nil) async throws -> PlanRun {
        _ = try plan.validated()
        guard planRuns.filter({ !$0.state.terminal }).count < 8 else { throw ModeError("At most 8 active plans are supported") }
        if let existing = planRuns.first(where: { $0.id == id }) {
            guard existing.plan == plan else { throw ModeError("Plan ID already used for another document") }
            return existing
        }
        // Check every directory before acquiring protection or executing a command.
        for task in plan.tasks {
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: task.directory, isDirectory: &isDirectory), isDirectory.boolValue else {
                throw ModeError("Task directory does not exist: " + task.id)
            }
        }
        let run = try PlanRun(id: id, plan: plan)
        let handle = WorkRequestHandle(id: run.id)
        var spec = requestSpec ?? WorkRequestSpec(title: plan.title, source: "plan", mode: plan.mode, screen: plan.screen, teardown: plan.teardown)
        spec.source = requestSpec == nil ? "plan" : "command"; spec.process = nil; spec.leaseSeconds = nil
        _ = try await registerWork(spec, handle: handle)
        planRuns.append(run); planHandles[run.id] = handle
        do { try savePlans() }
        catch {
            planRuns.removeAll { $0.id == run.id }; planHandles.removeValue(forKey: run.id)
            await releaseWork(id: handle.id); throw error
        }
        Task { await self.advancePlans() }
        return run
    }
    func cancelPlan(id: UUID) async throws {
        guard let i = planRuns.firstIndex(where: { $0.id == id }) else { throw ModeError("Unknown plan") }
        planRuns[i].cancel(now: Date())
        try savePlans()
        await advancePlans()
    }
    func cancelPendingPlans() {
        for i in planRuns.indices where planRuns[i].state == .running { planRuns[i].cancel(now: Date()) }
        do { try savePlans() } catch { requestServiceMessage = "Plan history could not be saved: " + error.localizedDescription }
    }
    func advancePlans() async {
        guard !planAdvanceRunning, !busy, !requestReconcileRunning else { return }
        // Handles remain until terminal cleanup. A failed save must retry even after cleanup.
        guard !planHandles.isEmpty || (planHistoryURL != nil && savedPlanRuns != planRuns) else { return }
        planAdvanceRunning = true
        defer { planAdvanceRunning = false }
        var launches: [(UUID, PlanTask)] = []
        let activeRequests = workRequests.active
        for i in planRuns.indices where planRuns[i].state == .running {
            var run = planRuns[i]
            guard let request = activeRequests.first(where: { $0.id == run.id }), requestSatisfied(request.spec) else {
                planRuns[i].cancel(now: Date())
                continue
            }
            let ready = run.schedule(now: Date())
            if run != planRuns[i] { planRuns[i] = run }
            for id in ready { if let task = run.plan.tasks.first(where: { $0.id == id }) { launches.append((run.id, task)) } }
        }
        do { try savePlans() }
        catch {
            for i in planRuns.indices where planRuns[i].state == .running { planRuns[i].cancel(now: Date()) }
            for (id, task) in launches {
                if let i = planRuns.firstIndex(where: { $0.id == id }) { planRuns[i].finish(task.id, exitCode: 125, detail: "History write failed; command not started", now: Date()) }
            }
            launches.removeAll(); requestServiceMessage = error.localizedDescription
        }
        // No await between reservation, persistence and dispatch.
        for (id, task) in launches {
            runningCommandIDs.insert(id)
            Task { await self.executePlanTask(task, runID: id) }
        }
        let hasRunningCommands = !runningCommandIDs.isEmpty
        if jobRunning != hasRunningCommands { jobRunning = hasRunningCommands }
        for run in planRuns where run.state.terminal {
            guard let handle = planHandles.removeValue(forKey: run.id) else { continue }
            if run.state == .succeeded || run.state == .failed { try? await completeWork(handle, exitCode: run.state == .succeeded ? 0 : 1) }
            else { await releaseWork(id: handle.id) }
        }
        onUpdate?()
    }
    private func executePlanTask(_ task: PlanTask, runID: UUID) async {
        // A global stop may arrive after scheduling but before this Task starts.
        guard let run = planRuns.first(where: { $0.id == runID }), run.state == .running,
              workRequests.active.contains(where: { $0.id == runID }) else {
            await finishPlanTask(runID: runID, taskID: task.id, code: 125, detail: "Stopped before command launch")
            return
        }
        let log = planLogURL(runID: runID, taskID: task.id)
        let runner = planCommandRunner
        do {
            try FileManager.default.createDirectory(at: log.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            let result = try await runBlocking { try runner(task.command, task.directory, log) }
            await finishPlanTask(runID: runID, taskID: task.id, code: result.exitCode, detail: result.truncated ? "Log capped at 5 MiB" : nil)
        } catch { await finishPlanTask(runID: runID, taskID: task.id, code: 127, detail: error.localizedDescription) }
    }
    private func finishPlanTask(runID: UUID, taskID: String, code: Int32, detail: String?) async {
        guard let i = planRuns.firstIndex(where: { $0.id == runID }) else { return }
        planRuns[i].finish(taskID, exitCode: code, detail: detail, now: Date())
        if !planRuns[i].tasks.contains(where: { $0.state == .running }) { runningCommandIDs.remove(runID) }
        do { try savePlans() } catch {
            // Retention may have shifted the indices before the write failed.
            if let index = planRuns.firstIndex(where: { $0.id == runID }) { planRuns[index].cancel(now: Date()) }
            requestServiceMessage = error.localizedDescription
        }
        await advancePlans()
    }
    package func planLogURL(runID: UUID, taskID: String) -> URL {
        jobLogDirectory.appendingPathComponent("plan-" + runID.uuidString).appendingPathComponent(taskID + ".log")
    }
    /// Removes command and plan logs that no retained request or plan run refers to.
    /// Entries changed within the last hour stay, so a log is never removed while
    /// its request is being registered.
    func pruneTaskLogs(now: Date = Date()) {
        let fileManager = FileManager.default
        guard let names = try? fileManager.contentsOfDirectory(atPath: jobLogDirectory.path) else { return }
        let retained = Set(workRequests.records.map(\.id)).union(planRuns.map(\.id)).union(runningCommandIDs).union(commandLogs.keys)
        for name in names {
            let stem: Substring
            if name.hasPrefix("task-"), name.hasSuffix(".log") { stem = name.dropFirst(5).dropLast(4) }
            else if name.hasPrefix("plan-") { stem = name.dropFirst(5) }
            else { continue }
            guard let id = UUID(uuidString: String(stem)), !retained.contains(id) else { continue }
            let url = jobLogDirectory.appendingPathComponent(name)
            guard let modified = (try? fileManager.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date,
                  now.timeIntervalSince(modified) >= 3600 else { continue }
            try? fileManager.removeItem(at: url)
        }
    }
}
