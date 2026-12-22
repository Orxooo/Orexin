// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import AppKit
import OrexinKit

package actor ServiceModeBackend: ModeBackend {
    let path: String
    package init(path: String) { self.path = path }
    package func snapshot() async throws -> Snapshot {
        let path = path
        let reply = try await runBlocking(qos: .userInitiated) { try LocalControlSocket.call(.init("status"), path: path) }
        guard reply.ok, let snapshot = reply.snapshot else { throw ModeError(reply.error ?? "Background service state unavailable") }
        return snapshot
    }
    package func configurePower(_ mode: WorkMode) async throws { throw ModeError("Power changes must go through the task service") }
    package func requestLockPolicy(_ policy: LockPolicy) async {
        await MainActor.run { if let url = URL(string: "x-apple.systempreferences:com.apple.Lock-Screen-Settings.extension") { NSWorkspace.shared.open(url) } }
    }
    package func sleepNow() async throws {
        let path = path
        let reply = try await runBlocking(qos: .userInitiated) { try LocalControlSocket.call(.init("sleep-now"), path: path) }
        guard reply.ok else { throw ModeError(reply.error ?? "Sleep was not verified") }
    }
}

private struct TaskServiceConnectionFailure: LocalizedError {
    let reason: String
    var errorDescription: String? { reason }
}

extension AppModel {
    package func serviceCall(_ message: ControlMessage) async throws -> ControlReply {
        guard let path = serviceSocket else { throw ModeError("No background service endpoint configured") }
        let reply: ControlReply
        do { reply = try await runBlocking(qos: .userInitiated) { try LocalControlSocket.call(message, path: path) } }
        catch { throw TaskServiceConnectionFailure(reason: error.localizedDescription) }
        guard reply.ok else { throw ModeError(reply.error ?? "Background service request failed") }
        guard reply.service?.protocolVersion == 1 else { throw ModeError("Quit the older Orexin application and start the current task service") }
        return reply
    }
    /// The access the connected core holds, or nil without a core that reports it. With a
    /// permission name, the core asks for that access first.
    package func corePermissions(requesting permission: String? = nil) async -> CorePermissions? {
        guard serviceSocket != nil else { return nil }
        var request = ControlMessage(permission == nil ? "core-permissions" : "core-permission-request")
        request.strategy = permission
        return try? await serviceCall(request).corePermissions
    }
    /// A partial list carries only live requests. Settled requests keep their place in the
    /// held list; a live request not held yet was registered last and goes at the end.
    func mergedTaskStatuses(_ reply: ControlReply) -> [ControlTaskStatus] {
        guard reply.tasksArePartial == true, var merged = heldTaskStatuses else { return reply.tasks }
        var positions = Dictionary(uniqueKeysWithValues: merged.enumerated().map { ($0.element.request.id, $0.offset) })
        for status in reply.tasks {
            if let index = positions[status.request.id] { merged[index] = status }
            else { positions[status.request.id] = merged.count; merged.append(status) }
        }
        return merged
    }
    package func adoptServiceReply(_ reply: ControlReply, updateMenu: Bool = true) {
        if reply.displayDimmingPaused == true, !busy, triggerOwnedMode == nil, interfaceHandle != nil, interfaceSpec?.screen == .dim,
           let mode = reply.mode, mode != .normal, workScreen.ownBehavior(for: mode) == .dim {
            workScreen.select(.normalBrightness, for: mode)
        }
        workScreen.observeServiceDimState(paused: reply.displayDimmingPaused, needsAccess: reply.dimExitNeedsInputAccess)
        if let service = reply.service {
            if let previous = connectedServiceInstanceID, previous != service.instanceID {
                interfaceHandle = nil; interfaceSpec = nil
            }
            connectedServiceInstanceID = service.instanceID
            if serviceInfo?.instanceID != service.instanceID { serviceInfo = service }
            let needsUpgrade = reply.capabilities?.contains("independent-core-v1") != true
            if coreUpgradeRequired != needsUpgrade { coreUpgradeRequired = needsUpgrade }
            let hasEffects = reply.capabilities?.contains("session-effects-v1") == true
            if sessions.screenSaverControlAvailable != hasEffects { sessions.screenSaverControlAvailable = hasEffects }
            let supported = reply.capabilities?.contains("notices-v1") == true
            if !supported {
                notices.post(.serviceUpgradeRequired, title: "后台提醒尚未完整启用",
                             body: "旧后台服务仍在运行，暂不支持新的消息提醒。请完成当前任务，再退出并重新启动后台服务；现有任务不会被强行中断。",
                             id: "service-upgrade.\(service.instanceID)")
            } else if serviceNoticeSupport == false {
                notices.post(.serviceRecovery, title: "后台事件提醒已启用", body: "已连接支持消息提醒的后台服务。")
            }
            if serviceNoticeSupport != supported { serviceNoticeSupport = supported }
        }
        if let data = reply.coreRuntime, let core = try? ControlCoding.decode(CoreRuntimeSnapshot.self, from: data) {
            if let statistics = core.statistics { behavior.observeStatistics(statistics) }
            workScreen.reloadConfiguration()
            coreProvidesBattery = core.batterySampled == true
            if coreProvidesBattery { observeBattery(core.battery) }
            if workScreen.runtimeBehavior != core.screenBehavior { workScreen.runtimeBehavior = core.screenBehavior }
            sessions.observeRuntime(core.session)
            manualWorkMode = core.manualMode; sessionWorkMode = core.sessionMode
            if triggerOwnedMode != core.triggerMode { triggerOwnedMode = core.triggerMode }
            triggerOwnedRuleID = core.triggerRuleID
            if aiReading != core.aiReading { aiReading = core.aiReading }
            aiDemand = core.aiDemand
            if triggerSummary != core.triggerSummary { triggerSummary = core.triggerSummary }
            if automation.deadline != core.timer { automation.deadline = core.timer }
        } else { coreProvidesBattery = false }
        profiles.reload(); triggers.reload()
        // An empty delta keeps the held ledger. A reconnect after an outage must
        // also restore the lookup table even when every request has settled.
        let emptyDelta = reply.tasksArePartial == true && reply.tasks.isEmpty &&
            heldTaskStatuses != nil && remoteTaskStatus.count == heldTaskStatuses?.count
        if !emptyDelta {
            let statuses = mergedTaskStatuses(reply)
            if statuses != heldTaskStatuses || remoteTaskStatus.count != statuses.count {
                heldTaskStatuses = statuses
                let records = statuses.map(\.request)
                if workRequests.records != records { workRequests = WorkRequestLedger(observing: records) }
                remoteTaskStatus = Dictionary(uniqueKeysWithValues: statuses.map { ($0.request.id, $0) })
                let running = Set(statuses.filter(\.commandRunning).map { $0.request.id })
                if runningCommandIDs != running { runningCommandIDs = running }
                if jobRunning != !running.isEmpty { jobRunning = !running.isEmpty }
            }
        }
        heldRevisions = reply.revisions
        let logs = reply.commandLogs ?? [:]
        if logs.count != commandLogs.count || logs.contains(where: { commandLogs[$0.key]?.path != $0.value }) {
            commandLogs = logs.mapValues { URL(fileURLWithPath: $0) }
        }
        let plans = reply.plans ?? []
        if servicePlans != plans { servicePlans = plans }
        if snapshot != reply.snapshot { snapshot = reply.snapshot }
        if active != reply.mode { active = reply.mode }
        if serviceSleepAt != reply.sleepAt { serviceSleepAt = reply.sleepAt }
        // Status polls repeat these payloads unchanged; ingesting them again is a no-op.
        if let data = reply.notices, data != serviceNoticePayload, let remote = try? ControlCoding.decode([ClientNotice].self, from: data) {
            serviceNoticePayload = data
            notices.ingest(remote)
        }
        if automation.batterySleepAt != reply.batterySleepAt || automation.jobSleepAt != reply.sleepAt {
            automation.observeServiceCountdowns(battery: reply.batterySleepAt, job: reply.sleepAt)
        }
        if let data = reply.timeline, data != serviceTimelinePayload, let events = try? ControlCoding.decode([HistoryEntry].self, from: data) {
            serviceTimelinePayload = data
            serviceTimeline = events
            history = visibleHistory()
        }
        if let service = reply.service {
            let status = LF("后台服务运行中 · PID %d", service.pid)
            if requestServiceMessage != status { requestServiceMessage = status }
        }
        if updateMenu { onUpdate?() }
    }
    package func connectTaskService() async {
        corePaused = false
        serviceRecoveryEnabled = true
        let previousBuild = preferences.string(forKey: "orexin.coreAgent.registeredBuild")
        let outcome = await Task.detached { await CoreLaunchAgent.registerIfNeeded(registeredBuild: previousBuild) }.value
        if outcome.registeredBuild != previousBuild { preferences.set(outcome.registeredBuild, forKey: "orexin.coreAgent.registeredBuild") }
        let issue = outcome.issue
        if issue != coreAgentIssue {
            coreAgentIssue = issue
            if let issue { record("后台核心未交给系统托管：" + issue) }
        }
        do {
            let executable = Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])
            let socket = serviceSocket ?? TaskServiceLauncher.socketPath
            let reply = try await launchTaskService(executable, socket)
            adoptServiceReply(reply)
            error = coreUpgradeRequired
            message = coreUpgradeRequired ? "后台核心版本较旧；结束当前工作后，请在核心与授权中重新启动核心。" : "已连接后台任务服务。"
        } catch {
            self.error = true; message = error.localizedDescription; requestServiceMessage = message
            reportPowerServiceFailure(message)
        }
    }
    func refreshTaskService(renew: Bool = false) async {
        guard !corePaused, !serviceRefreshRunning else { return }
        serviceRefreshRunning = true
        defer { serviceRefreshRunning = false }
        let stopEpoch = workStopEpoch, previousInstance = connectedServiceInstanceID, observedGeneration = generation
        do {
            let reply: ControlReply
            var poll = ControlMessage("status")
            if heldTaskStatuses != nil, let held = heldRevisions, held.service == connectedServiceInstanceID { poll.known = held }
            do { reply = try await serviceCall(poll) }
            catch is TaskServiceConnectionFailure {
                guard serviceReconnect.claimRelaunch(now: Date()) else {
                    throw ModeError("后台服务暂时不可用，正在自动重连。")
                }
                let executable = Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])
                reply = try await launchTaskService(executable, serviceSocket ?? TaskServiceLauncher.socketPath)
            }
            guard generation == observedGeneration, workStopEpoch == stopEpoch else { return }
            adoptServiceReply(reply, updateMenu: !renew)
            if serviceReconnect.connected() { error = false; message = "已重新连接后台任务服务。" }
            // The service snapshot is authoritative. Reconnect never replays a UI intent.
            if previousInstance != nil && previousInstance != connectedServiceInstanceID {
                interfaceHandle = nil; interfaceSpec = nil
            }
            reportPowerServiceRecovery()
        } catch {
            guard generation == observedGeneration, workStopEpoch == stopEpoch else { return }
            let reportOutage = serviceReconnect.recordFailure(at: Date())
            requestServiceMessage = error.localizedDescription
            snapshot = nil; active = nil; remoteTaskStatus = [:]; self.error = true; message = requestServiceMessage
            // A launch/reconnect is bounded and uses the existing approval. Do
            // not turn each short transport outage into another modal alert.
            if reportOutage { reportPowerServiceFailure(message) }
        }
    }
    func chooseThroughService(_ mode: WorkMode, sleep: Bool, automatic: Bool, reconcilingRequests: Bool) async {
        guard !busy || mode == .normal else { return }
        generation += 1
        let revision = generation, epoch = workStopEpoch, transition = UUID()
        serviceTransitionOwner = transition; busy = true
        defer {
            if serviceTransitionOwner == transition { serviceTransitionOwner = nil; busy = false }
            onUpdate?()
        }
        if mode != .normal, !(await authorizeCoreWork(grantID: transition, revision: revision, epoch: epoch)) { return }
        guard coreIntentIsCurrent(revision: revision, epoch: epoch) else {
            await cancelCoreAuthorization(transition); return
        }
        do {
            let reply: ControlReply
            if sleep { reply = try await serviceCall(.init("sleep-now")) }
            else if mode == .normal { reply = try await serviceCall(.init("stop-all")) }
            else {
                var request = ControlMessage("core-mode", id: transition); request.mode = mode
                reply = try await serviceCall(request)
            }
            guard generation == revision, workStopEpoch == epoch else { await refreshTaskService(); return }
            adoptServiceReply(reply)
            error = false; pending = nil
            message = sleep ? "已向系统发送休眠请求。" : mode == .normal ? (snapshot?.sleepDisabled == true ? "Orexin 已停止保活；系统防休眠仍处于开启状态。" : "已停止全部保活；运行中的命令继续。") : "后台核心已核验当前工作需求。"
        } catch {
            await cancelCoreAuthorization(transition)
            guard coreIntentIsCurrent(revision: revision, epoch: epoch) else { return }
            self.error = true; message = error.localizedDescription
        }
    }
    func disconnectInterface() async {
        interfaceHandle = nil; interfaceSpec = nil
        quitApplication?()
    }
    func submitServiceCommand(command: String, directory: String) async {
        do {
            let path = (directory as NSString).expandingTildeInPath
            var spec = WorkRequestSpec(title: "Command " + Date().formatted(date: .omitted, time: .standard), source: "command", teardown: .sleepOnSuccess)
            if let id = selectedWorkProfileID, let profile = profiles.profiles.first(where: { $0.id == id }) { spec = try profile.applying(to: spec, now: Date()) }
            var request = ControlMessage("command-start", spec: spec, id: UUID())
            request.command = command; request.directory = path
            adoptServiceReply(try await serviceCall(request)); jobStatus = "命令已交给后台服务"; convenienceMessage = ""
        } catch { convenienceMessage = error.localizedDescription; jobStatus = convenienceMessage }
        onUpdate?()
    }
}
