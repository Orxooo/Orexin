// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import AppKit
import Darwin
import OrexinKit

/// Same engine as the application, separate process and lifetime, no windows.
@MainActor package final class TaskServiceRuntime {
    var model: AppModel!
    private var server: LocalControlServer?
    private var timer: Timer?
    private var ready = false
    private var ticking = false
    private var notifier: LocalNotifier?
    private var lastRefresh = Date.distantPast
    private var lastLogPrune = Date.distantPast
    private var preferenceRelay: PreferenceChangeRelay?
    private var triggerEvents: TriggerEventMonitor?
    private var preferencesChanged = false
    private var lastPreferenceReload = Date.distantPast
    private var hadGraphicalSession = false
    private var workspaceObservers: [NSObjectProtocol] = []
    private let root = TaskServiceLauncher.stateDirectory
    /// Runs the background core until it stops; shared by OrexinCore and the app executable.
    package static func runService() -> Never {
        _ = setsid()
        let runtime = TaskServiceRuntime()
        // Keep the service out of NSApplication/LaunchServices window routing.
        let keepAlive = Port()
        RunLoop.main.add(keepAlive, forMode: .default)
        runtime.start()
        withExtendedLifetime(runtime) { RunLoop.main.run() }
        exit(0)
    }
    func start() {
        do {
            hadGraphicalSession = CGSessionCopyCurrentDictionary() != nil
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            // Another core may already own the endpoint after a start race. Leave it running and
            // exit successfully, so launchd does not restart this copy.
            if (try? LocalControlSocket.call(.init("service-status"), path: TaskServiceLauncher.socketPath))?.service != nil {
                log("Another task service owns the endpoint; exiting"); exit(0)
            }
            // Tests and explicit alternate instances use separate preferences as well as files.
            // UserDefaults is thread-safe.
            nonisolated(unsafe) let defaults = TaskServiceLauncher.isolatedPreferences ?? .standard
            model = AppModel(backend: MacBackend(preferences: defaults, allowsAuthentication: false), preferences: defaults,
                             historyURL: root.appendingPathComponent("history.json"), jobLogDirectory: root.appendingPathComponent("Task Logs"))
            model.isTaskService = true
            preferenceRelay = PreferenceChangeRelay { [weak self] in self?.preferencesChanged = true }
            // A system change makes the next tick evaluate rules instead of waiting for the sampling interval.
            triggerEvents = TriggerEventMonitor { [weak self] in self?.model.lastFeatureSample = .distantPast }
            model.workScreen.startObservingUserReturn()
            let center = NSWorkspace.shared.notificationCenter
            for name in [NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification] {
                workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    Task { @MainActor in
                        guard let self, self.ready else { return }
                        if name == NSWorkspace.willSleepNotification { await self.model.handleSystemWillSleep() }
                        else {
                            self.model.reloadServicePreferences()
                            await self.model.refresh()
                            if self.model.behavior.startAfterWake { await self.model.beginDefaultSession() }
                        }
                    }
                })
            }
            if Bundle.main.bundleIdentifier != nil {
                let notifier = LocalNotifier(preferences: defaults)
                notifier.configure(); self.notifier = notifier
                model.notices.onArrival = { [weak notifier] notice, external in
                    if external { Task { await notifier?.sendNotice(notice) } }
                }
                model.notificationHandler = { [weak model] text in
                    model?.notices.post(.activity, title: "工作提醒", body: text)
                }
                model.thermalNotificationHandler = { [weak model] text, _ in
                    model?.notices.post(.thermal, title: "温度保护触发", body: text)
                }
                model.featureNotificationHandler = { [weak model, weak notifier] text, event in
                    model?.notices.post(.activity, title: "工作会话", body: text, systemNotification: false)
                    notifier?.send(text, event: event)
                }
            }
            model.serviceInfo = TaskServiceInfo(stateDirectory: root.path)
            model.stopTaskService = { [weak self] in self?.shutdown() }
            model.finalBatteryReading = { BatterySource.read() }
            server = try LocalControlServer(path: TaskServiceLauncher.socketPath) { [weak self] request in
                guard let self else { return ControlReply(ok: false, error: "Service is stopping") }
                return await self.reply(request)
            }
            // Only the endpoint owner may recover history or change power.
            model.recoverWorkRequests(from: root.appendingPathComponent("work-requests.json"))
            try model.recoverPlans(from: root.appendingPathComponent("execution-plans.json"))
            model.pruneTaskLogs(); lastLogPrune = Date()
            Task { [weak self] in
                guard let self else { return }
                await model.choose(.normal, automatic: true, startupRecovery: true)
                ready = true
                log("Task service ready; pid=\(getpid())")
                timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                    Task { @MainActor in
                        guard let self, !self.ticking, !self.model.serviceStopping else { return }
                        self.ticking = true
                        defer { self.ticking = false }
                        // Writes from the interface arrive through the relay. The periodic
                        // reload picks up `defaults write` and any post that raced cfprefsd.
                        if self.preferencesChanged || Date().timeIntervalSince(self.lastPreferenceReload) >= 60 {
                            self.preferencesChanged = false; self.lastPreferenceReload = Date()
                            self.model.reloadServicePreferences()
                        }
                        if Date().timeIntervalSince(self.lastRefresh) >= 10 {
                            self.lastRefresh = Date(); await self.model.refresh()
                        }
                        if let deadline = self.model.pendingUnlockedDeadline,
                           Date() >= deadline || self.model.pendingUnlockedOwner?.isAlive != true {
                            self.model.pendingUnlockedDeadline = nil; self.model.pendingUnlockedOwner = nil
                            await self.model.choose(.normal, automatic: true)
                        }
                        await self.model.tick(battery: BatterySource.read())
                        await self.model.advancePlans()
                        if Date().timeIntervalSince(self.lastLogPrune) >= 6 * 3600 {
                            self.lastLogPrune = Date(); self.model.pruneTaskLogs()
                        }
                        _ = await self.stopAfterSessionEnds(sessionAvailable: CGSessionCopyCurrentDictionary() != nil)
                    }
                }
            }
        } catch { log(error.localizedDescription); exit(1) }
    }
    private func reply(_ request: ControlMessage) async -> ControlReply {
        guard ready else {
            var reply = ControlReply(ok: false, error: "Task service is starting"); reply.service = model?.serviceInfo; return reply
        }
        return await model.handleTaskControl(request)
    }
    private func log(_ message: String) {
        let path = root.appendingPathComponent("task-service.log")
        if !FileManager.default.fileExists(atPath: path.path) { FileManager.default.createFile(atPath: path.path, contents: nil, attributes: [.posixPermissions: 0o600]) }
        if let file = try? FileHandle(forWritingTo: path) {
            defer { try? file.close() }; _ = try? file.seekToEnd()
            try? file.write(contentsOf: Data((Date().ISO8601Format() + " " + message + "\n").utf8))
        }
    }
    private func shutdown() {
        timer?.invalidate(); preferenceRelay?.stop(); triggerEvents?.stop(); server?.stop()
        model.historyStore.flush()
        exit(0)
    }

    func stopAfterSessionEnds(sessionAvailable: Bool) async -> Bool {
        if sessionAvailable { hadGraphicalSession = true; return false }
        guard hadGraphicalSession else { return false }
        if model.serviceStopping { return true }
        // A detached service can outlive logout with an unusable WindowServer
        // connection. Retire it through the idle-only cleanup path so the next
        // connection starts a service in the current login session. Locking and
        // fast user switching retain a session dictionary and do not retire it.
        let reply = try? await model.handleServiceControl(.init("service-stop"))
        return reply?.ok == true
    }
}

extension AppModel {
    func reloadServicePreferences() {
        reloadWorkPolicyPreferences(); profiles.reload(); triggers.reload()
        sessions.reloadConfiguration(); workScreen.reloadConfiguration(); idlePolicy.reloadConfiguration(); behavior.reloadConfiguration()
        thermalThreshold = ThermalThreshold(rawValue: preferences.string(forKey: "orexin.thermal.threshold") ?? "") ?? .critical
        thermalReleaseEnabled = preferences.object(forKey: "orexin.thermal.releaseEnabled") as? Bool ?? true
        automation.batteryEnabled = preferences.object(forKey: "orexin.BatteryProtection") as? Bool ?? true
        automation.batteryThreshold = min(50, max(5, preferences.object(forKey: "orexin.BatteryThreshold") as? Int ?? 20))
    }
    func handleServiceControl(_ request: ControlMessage) async throws -> ControlReply? {
        switch request.operation {
        case "core-ai", "core-mode", "core-session-start", "core-session-end", "core-session-extend", "core-effects", "core-triggers", "core-lid", "core-timer", "core-statistics-reset":
            return try await handleCoreControl(request)
        case "service-status":
            guard isTaskService else { throw ModeError("This is a legacy GUI endpoint; quit it and start the background service") }
            return taskControlReply()
        case "service-stop":
            guard isTaskService, legacyWorkMode == nil, !sessions.isActive, !sessions.isStarting,
                  workRequests.active.isEmpty, runningCommandIDs.isEmpty,
                  !planRuns.contains(where: { !$0.state.terminal }), !busy else { throw ModeError("Service still owns active work; finish or stop it before shutting down") }
            serviceStopping = true
            var committed = false
            defer { if !committed { serviceStopping = false } }
            await choose(.normal, automatic: true)
            guard workRequests.active.isEmpty, runningCommandIDs.isEmpty, !planRuns.contains(where: { !$0.state.terminal }),
                  !error, active == .normal else { throw ModeError("Power cleanup was not verified; service is still running") }
            let reply = taskControlReply(); committed = true
            Task { try? await Task.sleep(for: .milliseconds(150)); self.stopTaskService?() }
            return reply
        case "plan-validate":
            guard let data = request.document else { throw ModeError("Plan JSON required") }
            let plan = try ControlCoding.decode(ExecutionPlan.self, from: data).validated()
            var reply = taskControlReply(); reply.document = try ControlCoding.encode(plan); return reply
        case "plan-run":
            guard let data = request.document, data.count <= 32 * 1024, let id = request.id else { throw ModeError("Plan JSON (at most 32 KiB) and run ID required") }
            let run = try await startPlan(ControlCoding.decode(ExecutionPlan.self, from: data), id: id)
            var reply = taskControlReply(); reply.document = try ControlCoding.encode(run); return reply
        case "plan-list": return taskControlReply()
        case "plan-status", "plan-cancel":
            guard let id = request.id else { throw ModeError("Plan ID required") }
            if request.operation == "plan-cancel" { try await cancelPlan(id: id) }
            guard let run = planRuns.first(where: { $0.id == id }) else { throw ModeError("Unknown plan") }
            var reply = taskControlReply(); reply.document = try ControlCoding.encode(run); return reply
        case "release-user":
            guard let id = request.id else { throw ModeError("Request ID required") }
            if planRuns.contains(where: { $0.id == id }) { try await cancelPlan(id: id) }
            await releaseWork(id: id); return taskControlReply()
        case "command-start":
            guard let command = request.command, command.utf8.count <= 16 * 1024, let directory = request.directory else { throw ModeError("Command and directory required") }
            // Submission is acknowledged only after a verified request exists.
            let plan = ExecutionPlan(title: request.spec?.title ?? "Command", tasks: [.init(id: "command", command: command, directory: directory)],
                                     mode: request.spec?.mode ?? .desk, screen: request.spec?.screen ?? .idle, teardown: request.spec?.teardown ?? .restore)
            let run = try await startPlan(plan, id: request.id ?? UUID(), requestSpec: request.spec)
            var reply = taskControlReply(); reply.document = try ControlCoding.encode(run); return reply
        case "core-permissions", "core-permission-request":
            guard isTaskService else { throw ModeError("This is a legacy GUI endpoint; quit it and start the background service") }
            // The core is its own responsible process under launchd, so it asks for the access it uses.
            if request.operation == "core-permission-request" {
                switch request.strategy {
                case "input-monitoring": _ = CGRequestListenEventAccess()
                case "accessibility": NativeSessionEffects.requestAccessibility()
                case "location": _ = await triggers.loadedPermissionState(for: .wifiSSID); triggers.requestPermission(for: .wifiSSID)
                case "bluetooth": triggers.requestPermission(for: .bluetoothDevice)
                default: throw ModeError("Unknown permission")
                }
            }
            let location = await triggers.loadedPermissionState(for: .wifiSSID)
            var reply = ControlReply(); reply.service = serviceInfo
            reply.corePermissions = CorePermissions(inputMonitoring: CGPreflightListenEventAccess(), accessibility: AXIsProcessTrusted(),
                                                    location: location.rawValue,
                                                    bluetooth: triggers.permissionState(for: .bluetoothDevice).rawValue)
            return reply
        case "cancel-battery-sleep":
            automaticSleepRevision += 1; automation.cancelBatterySleep()
            return taskControlReply()
        case "cancel-sleep": cancelAutomaticSleep(); return taskControlReply()
        case "interface-settings":
            if let enabled = request.enabled { await setRequireImmediateLock(enabled) }
            return taskControlReply()
        case "unlocked-setting":
            guard let enabled = request.enabled else { throw ModeError("缺少保持未锁定设置。") }
            await setUnlockedWork(enabled); return taskControlReply()
        case "unlocked-cancel":
            if request.id != nil, request.id == pendingUnlockedGrantID,
               legacyWorkMode == nil, workRequests.active.isEmpty, runningCommandIDs.isEmpty,
               !sessions.isActive, !sessions.isStarting, !busy {
                pendingUnlockedGrantID = nil; pendingUnlockedOwner = nil; pendingUnlockedDeadline = nil
                await choose(.normal, automatic: true)
            }
            return taskControlReply()
        case "unlocked-ready":
            guard request.id != nil, request.id == pendingUnlockedGrantID,
                  let deadline = pendingUnlockedDeadline, Date() < deadline, pendingUnlockedOwner?.isAlive == true,
                  let backend = backend as? MacBackend else { throw ModeError("本次授权已过期，请重新开始工作。") }
            try await backend.renewPendingUnlockedWork()
            pendingUnlockedDeadline = Date().addingTimeInterval(30)
            return taskControlReply()
        case "unlocked-prepare":
            guard let backend = backend as? MacBackend else { throw ModeError("当前后端不支持保持未锁定授权。") }
            guard let grantID = request.id, let owner = request.owner, owner.isAlive == true else { throw ModeError("请在正在运行的 Orexin 界面发起授权。") }
            if try await backend.unlockedWorkAuthorizationIsActive() {
                var reply = taskControlReply(); reply.unlockedWorkAuthorized = true; return reply
            }
            guard workRequests.active.isEmpty else { throw ModeError("请先结束现有工作，再授权保持未锁定。") }
            await setUnlockedWork(true)
            try await backend.prepareUnlockedWorkFromInterface()
            pendingUnlockedGrantID = grantID; pendingUnlockedOwner = owner; pendingUnlockedDeadline = Date().addingTimeInterval(120)
            var reply = taskControlReply(); reply.unlockedWorkAuthorized = false; return reply
        case "unlocked-finish":
            guard request.id != nil, request.id == pendingUnlockedGrantID else { throw ModeError("本次授权已过期，请重新开始工作。") }
            guard let backend = backend as? MacBackend else { throw ModeError("当前后端不支持保持未锁定授权。") }
            try await backend.verifyUnlockedWorkFromInterface()
            return taskControlReply()
        case "display-sleep":
            guard !otherTasksRequireDisplay else { throw ModeError("其他任务需要屏幕，暂不能立即熄屏。") }
            await sleepDisplayNow()
            return taskControlReply()
        case "display-reapply":
            workScreen.reapplyDimming()
            await applyWorkScreenPolicy(now: Date())
            return taskControlReply()
        case "display-restore-on-key":
            await restoreDesktopBrightnessFromKey()
            return taskControlReply()
        case "sleep-now":
            guard !busy else { throw ModeError("正在切换模式，请稍候。") }
            await choose(.normal, sleep: true)
            var reply = taskControlReply()
            if busy || error || pending != nil || active != .normal { reply.ok = false; reply.error = message }
            return reply
        default: return nil
        }
    }
}
