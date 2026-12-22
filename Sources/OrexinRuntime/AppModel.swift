// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import AppKit
import Combine
import ServiceManagement
import OrexinKit
import OrexinPower

extension WorkMode {
    var recordTitle: String { self == .normal ? "正常模式" : "唤醒模式" }
    package var title: String { L(recordTitle) }
    var icon: String { self == .normal ? "moon.zzz" : "sun.max" }
    var detail: String {
        switch self {
        case .background, .desk: L("保持系统运行，按需设置屏幕、屏保、未锁定和合盖行为。")
        case .normal: L("恢复闲置与合盖休眠")
        }
    }
}

/// The timer is shared, but only views that show time subscribe to it.
@MainActor package final class RuntimeClock: ObservableObject {
    @Published package var now = Date()
    package var thermalLastSampled: Date?
}

@MainActor package final class AppModel: ObservableObject {
    let backend: any ModeBackend
    package let preferences: UserDefaults
    let triggerSource: (any TriggerObservationSource)?
    let sessionEffects: (any SessionEffectManaging)?
    package init(backend: any ModeBackend = MacBackend(), preferences: UserDefaults = .standard, historyURL: URL? = nil, jobLogDirectory: URL? = nil,
         triggerSource: (any TriggerObservationSource)? = nil, sessionEffects: (any SessionEffectManaging)? = nil) {
        self.backend = backend; self.preferences = preferences
        self.triggerSource = triggerSource; self.sessionEffects = sessionEffects
        self.historyStore = HistoryStore(url: historyURL)
        self.notices = ClientNoticeCenter(url: historyURL?.deletingPathExtension().appendingPathExtension("notices.json"), preferences: preferences)
        self.history = historyStore.entries
        self.jobLogDirectory = jobLogDirectory ?? AppPaths.root.appendingPathComponent("Task Logs")
        thermalThreshold = ThermalThreshold(rawValue: preferences.string(forKey: "orexin.thermal.threshold") ?? "") ?? .critical
        thermalReleaseEnabled = preferences.object(forKey: "orexin.thermal.releaseEnabled") as? Bool ?? true
        thermalAudibleAlertEnabled = preferences.object(forKey: "orexin.thermal.audibleAlert") as? Bool ?? true
        automation.batteryEnabled = preferences.object(forKey: "orexin.BatteryProtection") as? Bool ?? true
        automation.batteryThreshold = min(50, max(5, preferences.object(forKey: "orexin.BatteryThreshold") as? Int ?? 20))
        menuLabelEnabled = preferences.object(forKey: "orexin.MenuLabel") as? Bool ?? true
        requiresImmediateLock = preferences.object(forKey: "orexin.RequireImmediateLock") as? Bool ?? true
        unlockedWorkEnabled = preferences.bool(forKey: "orexin.work.keepUnlocked")
        if preferences.bool(forKey: "orexin.JobWasRunning") {
            record("上次退出时命令尚未确认结束；未重新运行命令，也未安排休眠。")
            preferences.set(false, forKey: "orexin.JobWasRunning")
        }
    }
    package let historyStore: HistoryStore
    package let notices: ClientNoticeCenter
    package lazy var unlockedCredentials = UnlockedWorkCredentials(preferences: preferences)
    package lazy var updates = UpdateMonitor(notices: notices, preferences: preferences)
    var powerServiceIncident = false
    @Published package var requestedNoticePage = UUID()
    @Published package var serviceNoticeSupport: Bool?
    let jobLogDirectory: URL
    @Published package var history: [HistoryEntry] = [] { didSet { encodedTimeline = nil; timelineRevision &+= 1 } }
    var encodedTimeline: Data?
    var timelineRevision = 0
    var settledTaskStatuses: [ControlTaskStatus] = []
    var settledTaskRevision = 0
    /// The interface's merged copy of the service task list and the revisions it reflects.
    var heldTaskStatuses: [ControlTaskStatus]?
    var heldRevisions: StatusRevisions?
    var serviceTimeline: [HistoryEntry]?
    var serviceTimelinePayload: Data?
    var serviceNoticePayload: Data?
    @Published package var automation = AutomationPolicy()
    package let clock = RuntimeClock()
    package var now: Date {
        get { clock.now }
        set { clock.now = newValue }
    }
    var coreProvidesBattery = false
    @Published package var battery: BatteryReading?
    @Published package var menuLabelEnabled = true
    @Published package private(set) var requiresImmediateLock = true
    @Published package private(set) var unlockedWorkEnabled = false
    func reloadWorkPolicyPreferences() {
        requiresImmediateLock = preferences.object(forKey: "orexin.RequireImmediateLock") as? Bool ?? true
        unlockedWorkEnabled = preferences.bool(forKey: "orexin.work.keepUnlocked")
    }
    var lockRequirement: LockRequirement { unlockedWorkEnabled ? .unlockedWork : requiresImmediateLock ? .immediate : .system }
    package var lockSummary: String { unlockedWorkEnabled ? "工作时保持未锁定" : requiresImmediateLock ? "要求即时密码保护" : "跟随系统锁屏设置" }
    package func setUnlockedWork(_ enabled: Bool) async {
        guard !busy else { return }
        if active != .normal || (unlockedWorkEnabled && !enabled) { await choose(.normal) }
        guard !error else { return }
        if serviceSocket != nil {
            var request = ControlMessage("unlocked-setting"); request.enabled = enabled
            do { _ = try await serviceCall(request) } catch { self.error = true; message = error.localizedDescription; return }
        }
        unlockedWorkEnabled = enabled
        preferences.set(enabled, forKey: "orexin.work.keepUnlocked")
        onUpdate?()
    }
    package func setRequireImmediateLock(_ enabled: Bool) async {
        guard !busy else { return }
        if serviceSocket != nil {
            var request = ControlMessage("interface-settings"); request.enabled = enabled
            do { _ = try await serviceCall(request) } catch { self.error = true; message = error.localizedDescription; return }
        }
        requiresImmediateLock = enabled
        preferences.set(enabled, forKey: "orexin.RequireImmediateLock")
        generation += 1; refreshID = nil
        await refresh()
    }
    @Published package var convenienceMessage = ""
    @Published package var helperMessage = ""
    @Published package var triggerSummary = "自动触发尚未接管运行模式"
    package lazy var triggers = makeTriggerController()
    package lazy var profiles = WorkProfileStore(preferences: preferences)
    package lazy var powerAnalysis: PowerAnalysisObserver = {
        let observer = PowerAnalysisObserver()
        observer.onChange = { [weak self] text in
            // A connected interface shows the core's timeline; recording here would duplicate it.
            guard let self, self.serviceSocket == nil else { return }
            self.record(text, context: self.historyContext(kind: .powerAssertion))
        }
        return observer
    }()
    let policyHooks = WorkPolicyHooks()
    var requestProfiles: [UUID: WorkProfile] = [:]
    var requestHookApprovals: [UUID: String] = [:]
    var observedWorkEnds: Set<UUID> = []
    @Published package var selectedWorkProfileID: UUID?
    package lazy var sessions = makeSessionController()
    package lazy var behavior = BehaviorPreferences(preferences: preferences)
    package lazy var idlePolicy = makeIdlePolicyController()
    private func makeIdlePolicyController() -> IdlePolicyController {
        let controller = IdlePolicyController(preferences: preferences)
        controller.workingProvider = { [weak self] in self?.verifiedWork == true }
        controller.allowsIdleLock = { [weak self] in self?.sessions.effectivePreventDisplaySleep != true }
        controller.immediateAuthentication = { [weak self] in self?.snapshot?.lockPolicy == .immediate }
        controller.allowsScreenSaver = { [weak self] in self?.sessions.effectivePreventScreenSaver != true && self?.sessions.screenSaverExceptionActive != true }
        controller.preflight = { [weak self] in
            guard let self, !self.busy else { return false }
            let revision = self.generation
            guard let current = try? await self.backend.snapshot() else { return false }
            guard self.generation == revision, !self.busy else { return false }
            self.snapshot = current
            return self.lockRequirement.accepts(current.lockPolicy) && current.idleSleepPrevented == true
        }
        return controller
    }
    package lazy var appearance: AppearanceController = {
        let controller = AppearanceController(preferences: preferences)
        controller.onUpdate = { [weak self] in self?.onUpdate?() }
        return controller
    }()
    @Published package var triggerOwnedMode: WorkMode?
    var triggerOwnedRuleID: UUID?
    var appliedTriggerBehavior: SessionBehaviorOverride?
    var triggerRuntimeMode: WorkMode?
    var suppressedTriggerIDs: Set<UUID> = []
    var lastFeatureSample = Date.distantPast
    var featureTickRunning = false
    @Published package var workRequests = WorkRequestLedger()
    @Published package var requestServiceMessage = ""
    var requestHistoryURL: URL?
    var isTaskService = false
    var serviceStopping = false
    @Published package var serviceInfo: TaskServiceInfo?
    var connectedServiceInstanceID: UUID?
    var requestUnlockedWorkPassword: @MainActor () throws -> Data = { try UnlockedWorkAuthorization.requestPassword() }
    var disableUnlockedWorkScreenLock: @Sendable (Data) async throws -> Void = { password in
        try await Task.detached { try UnlockedWorkAuthorization.disableScreenLock(password: password) }.value
    }
    var pendingUnlockedGrantID: UUID?
    var pendingUnlockedOwner: LocalProcessIdentity?
    var pendingUnlockedDeadline: Date?
    var stopTaskService: (() -> Void)?
    package var serviceSocket: String? {
        didSet {
            guard serviceSocket != nil else { return }
            sessions.remoteStart = { [weak self] in await self?.startCoreSession() }
            sessions.remoteEnd = { [weak self] in _ = await self?.mutateCore("core-session-end") }
            sessions.remoteExtend = { [weak self] minutes in
                guard let self else { return false }
                return await self.mutateCore("core-session-extend", minutes: minutes)
            }
            sessions.remoteCursorChanged = { [weak self] enabled in Task { _ = await self?.mutateCore("core-effects", intent: .init(cursor: enabled)) } }
        }
    }
    /// Why launchd does not host the core, shown in Core & Authorization.
    @Published package var coreAgentIssue: String?
    var interfaceHandle: WorkRequestHandle?
    var interfaceSpec: WorkRequestSpec?
    var serviceTransitionOwner: UUID?
    @Published package var coreUpgradeRequired = false
    @Published var corePaused = false
    var serviceReconnect = ServiceReconnectPolicy()
    var serviceRecoveryEnabled: Bool {
        get { serviceReconnect.enabled }
        set { serviceReconnect.enabled = newValue }
    }
    package var serviceConnectionFailed: Bool { serviceReconnect.failed }
    var launchTaskService: (URL, String) async throws -> ControlReply = { executable, socket in
        let core = TaskServiceLauncher.bundledCore(near: executable) ?? executable
        return try await Task.detached { try TaskServiceLauncher.start(executable: core, socket: socket) }.value
    }
    var serviceWorkRecoveryPending: Bool {
        serviceSocket != nil && !unlockedWorkEnabled && legacyWorkMode != nil &&
        (serviceRefreshRunning || serviceReconnect.isRecovering(at: Date()))
    }
    var serviceRefreshRunning = false
    @Published package var serviceSleepAt: Date?
    @Published package var servicePlans: [PlanRunSummary] = []
    @Published var planRuns: [PlanRun] = []
    var planHandles: [UUID: WorkRequestHandle] = [:]
    var planHistoryURL: URL?
    var savedPlanRuns: [PlanRun]?
    var planAdvanceRunning = false
    var planCommandRunner: @Sendable (String, String, URL) throws -> CommandJobResult = { try CommandJob.run(command: $0, directory: $1, logURL: $2) }
    @Published var remoteTaskStatus: [UUID: ControlTaskStatus] = [:]

    @Published package var aiReading: AgentReading?
    var aiMonitor: AgentMonitor?
    var aiTarget: WorkMode = .desk
    var aiDemand: WorkMode?
    var lastAISample = Date.distantPast
    var manualWorkMode: WorkMode?
    var sessionWorkMode: WorkMode?
    var requestCountdownMode: WorkMode?
    var workStopEpoch = 0
    var requestStopInProgress = false
    var requestReconcileRunning = false
    var requestReconcileNeeded = false
    var deferredTransitions = DeferredTransitions()
    var queuedUserStop: Bool { deferredTransitions.stop }
    var commandHandles: [UUID: WorkRequestHandle] = [:]
    @Published package var runningCommandIDs: Set<UUID> = []
    @Published package var commandLogs: [UUID: URL] = [:]
    @Published package var jobRunning = false
    @Published package var jobStatus = "尚未启动命令"
    @Published package var jobLogURL: URL?
    var automaticSleepRevision = 0
    package var thermalStateProvider: () -> ProcessInfo.ThermalState = { ProcessInfo.processInfo.thermalState }
    @Published package var thermalThreshold: ThermalThreshold
    @Published package var thermalReleaseEnabled: Bool
    @Published package var thermalAudibleAlertEnabled: Bool
    @Published var thermalGuard = ThermalGuard()
    package var thermalCleanupPending: Bool {
        get { thermalGuard.cleanupPending }
        set { if thermalGuard.cleanupPending != newValue { thermalGuard.cleanupPending = newValue } }
    }
    @Published package var thermalObservedState: ProcessInfo.ThermalState?
    package var thermalLastSampled: Date? {
        get { clock.thermalLastSampled }
        set { clock.thermalLastSampled = newValue }
    }
    package var thermalNotificationHandler: ((String, Bool) -> Void)?
    package var finalBatteryReading: (() -> BatteryReading?)?
    package var notificationHandler: ((String) -> Void)?
    package var featureNotificationHandler: ((String, FeatureNotification) -> Void)?
    @Published package var requestedTaskPage = UUID()
    package func openWorkRequests() { openPreferences?(); requestedTaskPage = UUID() }
    package var openPreferences: (() -> Void)?
    package var openMenu: (() -> Void)?
    lazy var coordinator = ModeCoordinator(backend: backend)
    @Published package var snapshot: Snapshot?
    @Published var display = DisplayState.read()
    package lazy var workScreen = WorkScreenPolicy(preferences: preferences, runtimeEnabled: backend is MacBackend)
    @Published package var active: WorkMode?
    @Published package var pending: WorkMode?
    @Published package var busy = false { didSet { if !busy { resumeIdleWaiters() } } }
    private var idleWaiters: [UUID: CheckedContinuation<Void, Never>] = [:]
    /// Suspends until no mode transition owns the model.
    func waitUntilIdle() async throws {
        while busy {
            let id = UUID()
            await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    if Task.isCancelled { continuation.resume() } else { idleWaiters[id] = continuation }
                }
            } onCancel: {
                Task { @MainActor in self.idleWaiters.removeValue(forKey: id)?.resume() }
            }
            try Task.checkCancellation()
        }
    }
    private func resumeIdleWaiters() {
        let waiters = idleWaiters.values
        idleWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }
    @Published package var message = "读取当前状态…"
    @Published package var error = false
    /// ServiceManagement attributes these calls to the calling process. Only the installed app
    /// makes them; from the core they would record the core binary as the app in Background
    /// Task Management, which then resolves launch agent paths from the wrong bundle.
    nonisolated static var managesServices: Bool { Bundle.main.bundleURL.pathExtension == "app" }
    @Published package var loginEnabled = AppModel.managesServices && SMAppService.mainApp.status == .enabled
    private var refreshID: UUID?
    var generation = 0
    package var quitWhenReady = false
    package var onUpdate: (() -> Void)?
    package var showPanel: (() -> Void)?
    package var quitApplication: (() -> Void)?
    var lockInstruction: String {
        return "当前要求即时密码保护。请在系统设置 → 锁定屏幕中，将显示器关闭或屏保启动后的密码要求设为「立即」；也可在 Orexin 偏好设置中选择跟随系统设置。"
    }
    package var headline: String {
        if busy { return "正在切换…" }
        if let pending { return LF("%@ · 等待系统设置", pending.title) }
        if error { return "需要处理" }
        return active.map { LF("%@ · 已核验", $0.title) } ?? "尚未选择模式"
    }
    @Published package private(set) var helperStatus: SMAppService.Status = AppModel.managesServices ? SMAppService.daemon(plistName: PowerService.plistName).status : .notRegistered
    package func refreshHelperStatus() {
        guard Self.managesServices else { return }
        let observed = SMAppService.daemon(plistName: PowerService.plistName).status
        if helperStatus != observed { helperStatus = observed }
    }
    package var keepsAwake: Bool { snapshot?.idleSleepPrevented == true }
    package var runsWithLidClosed: Bool { snapshot?.backgroundLeaseActive == true && snapshot?.sleepDisabled == true }
    package var preferredAwakeMode: WorkMode { sessions.defaultMode }
    package var clamshellOptionEnabled: Bool { keepsAwake ? runsWithLidClosed : preferredAwakeMode == .background }
    package func setClamshellOption(_ enabled: Bool) async {
        guard !busy, !sessions.isStarting else { return }
        sessions.defaultMode = enabled ? .background : .desk
        if keepsAwake || aiReading != nil { await changeSessionLidMode(enabled) }
    }
    package func setKeepsAwake(_ enabled: Bool) async {
        if enabled && verifiedWork { return }
        quitWhenReady = false
        await choose(enabled ? preferredAwakeMode : .normal)
    }
    func setRunsWithLidClosed(_ enabled: Bool) async {
        sessions.defaultMode = enabled ? .background : .desk
        quitWhenReady = false
        await choose(enabled ? .background : (keepsAwake ? .desk : .normal))
    }
    package func enableHelper() {
        defer { refreshHelperStatus() }
        let service = SMAppService.daemon(plistName: PowerService.plistName)
        if service.status == .requiresApproval {
            helperMessage = "请在登录项与扩展中批准 Orexin 的后台服务。"
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        do {
            _ = try PowerService.peerRequirement(identifier: PowerService.identifier)
            try service.register()
            helperMessage = "服务已登记，请在登录项与扩展中批准 Orexin。"
            SMAppService.openSystemSettingsLoginItems()
        } catch {
            if service.status == .requiresApproval {
                helperMessage = "请在登录项与扩展中批准 Orexin 的后台服务。"
                SMAppService.openSystemSettingsLoginItems()
            } else { helperMessage = error.localizedDescription }
        }
    }
    package func removeHelper() async {
        defer { refreshHelperStatus() }
        await choose(.normal)
        guard active == .normal, !error, !busy else {
            helperMessage = "请先成功恢复正常休眠，再移除服务。"; return
        }
        do {
            try await SMAppService.daemon(plistName: PowerService.plistName).unregister()
            helperMessage = "合盖服务已移除，唤醒模式仍可使用。"
        } catch { helperMessage = error.localizedDescription }
    }
    package func refresh() async {
        if serviceSocket != nil { await refreshTaskService(); return }
        guard !busy && refreshID == nil else { return }
        refreshHelperStatus()
        let id = UUID(), version = generation
        refreshID = id
        defer { if refreshID == id { refreshID = nil; onUpdate?() } }
        do {
            let current = try await backend.snapshot()
            guard generation == version, !busy, refreshID == id else { return }
            snapshot = current; observeDisplay(DisplayState.read())
            reportPowerServiceRecovery()
            if !lockRequirement.accepts(current.lockPolicy) && current.idleSleepPrevented == true {
                refreshID = nil
                await choose(.normal, automatic: true)
                return
            }
            active = WorkMode.allCases.first { current.matches($0, lockRequirement: lockRequirement) }
            if let target = pending, lockRequirement.accepts(current.lockPolicy) {
                refreshID = nil
                await choose(target)
                return
            }
            if pending == nil && !error {
                message = active == nil ? "选择一个工作模式。现有电源状态尚未由本应用接管。" :
                    active == .normal && current.sleepDisabled == true
                    ? "Orexin 已停止保活；系统防休眠仍处于开启状态。" : "系统状态已回读确认。"
            }
        } catch {
            guard generation == version, !busy, refreshID == id else { return }
            snapshot = nil; active = nil
            let reason = error.localizedDescription
            if !self.error || message != reason { record("状态读取失败：" + reason) }
            self.error = true; message = reason
            reportPowerServiceFailure(reason)
        }
    }
    package func choose(_ requestedMode: WorkMode, sleep: Bool = false, automatic: Bool = false, batterySleep: Bool = false, startupRecovery: Bool = false, reconcilingRequests: Bool = false) async {
        if !automatic, !reconcilingRequests, !startupRecovery, !busy, !verifiedWork, requestedMode != .normal,
           workScreen.ownBehavior(for: requestedMode) == .dim {
            workScreen.select(.normalBrightness, for: requestedMode)
        }
        if serviceSocket != nil { await chooseThroughService(requestedMode, sleep: sleep, automatic: automatic, reconcilingRequests: reconcilingRequests); return }
        let globalStop = requestedMode == .normal && !reconcilingRequests
        if globalStop {
            requestStopInProgress = true
            overrideWorkRequests(reason: thermalProtectionRequired ? "Thermal protection" : batterySleep ? "Battery protection" : sleep ? "Global sleep action" : "User or system stopped all work")
        }
        if !automatic, requestedMode != .normal { stopAI(); manualWorkMode = requestedMode; sessionWorkMode = nil }
        let mode = requestedMode == .normal ? requestedMode : aggregateMode(including: requestedMode)
        guard !busy else {
            if globalStop, !automatic || !sleep {
                deferredTransitions.queueStop()
                if !automatic { automaticSleepRevision += 1 }
                UnlockedWorkAuthorization.cancelPending()
            }
            if mode == .normal, sleep, automatic {
                deferredTransitions.queueSleep(battery: batterySleep, revision: automaticSleepRevision)
                UnlockedWorkAuthorization.cancelPending()
            }
            return
        }
        defer { if globalStop { requestStopInProgress = false } }
        if mode != .normal, thermalProtectionRequired || thermalCleanupPending {
            await protectFromThermalPressure()
            error = true
            message = "温度保护：请等待设备降温并恢复正常休眠后，再开启工作。"
            record(message); onUpdate?()
            return
        }
        let sleepIdlePeriod = sleep ? workScreen.currentIdlePeriod() : nil
        let previousMode = active
        let continuingAwake = (previousMode == .desk || previousMode == .background) && mode != .normal
        if !reconcilingRequests && (!automatic || mode == .normal) && !continuingAwake {
            sessions.effectOverrides = nil
            sessions.manualModeChanged()
            if !startupRecovery { suppressCurrentTriggers() }
        }
        if !automatic { automaticSleepRevision += 1; automation.cancelJobSleep(); automation.resetBatterySession() }
        if mode == .normal { automation.deadline = nil; automation.cancelJobSleep(); automation.cancelBatterySleep() }
        record((automatic ? "自动切换：" : "切换模式：") + mode.recordTitle)
        generation += 1; refreshID = nil
        // Persist intent before the first side effect, including an interrupted first attempt.
        if !isTaskService || !startupRecovery { preferences.set(true, forKey: "orexin.HasConfiguredMode") }
        busy = true; error = false; pending = nil; active = nil
        snapshot = nil
        if mode == .normal {
            sessions.screenPolicyPreventsSleep = nil
            do { try workScreen.restore() }
            catch { record("屏幕亮度恢复失败：" + error.localizedDescription) }
        } else if !reconcilingRequests && !continuingAwake { workScreen.runtimeBehavior = nil }
        message = LF("正在应用并核验「%@」…", mode.title); onUpdate?()
        let revision = automaticSleepRevision
        let result = sleep ? await coordinator.sleep(lockRequirement: lockRequirement) { [weak self] in
            guard let self else { return false }
            return await MainActor.run {
                guard !automatic || self.automaticSleepRevision == revision else { return false }
                guard !automatic || (!self.thermalProtectionRequired && !self.thermalCleanupPending) else { return false }
                if batterySleep {
                    let fresh = self.finalBatteryReading != nil ? self.finalBatteryReading?() : self.battery
                    guard self.automation.batteryEnabled,
                          let reading = fresh,
                          reading.onBattery, (0...self.automation.batteryThreshold).contains(reading.percent) else { return false }
                }
                return true
            }
        } : await coordinator.select(mode, lockRequirement: lockRequirement)
        switch result {
        case .active(let verified):
            if verified == .normal, let sleepIdlePeriod { workScreen.didRequestSystemSleep(in: sleepIdlePeriod) }
            do {
                let current = try await backend.snapshot()
                snapshot = current; observeDisplay(DisplayState.read())
                guard current.matches(verified, lockRequirement: lockRequirement) else { throw ModeError("切换后状态发生变化：\n" + current.diagnostic) }
                active = verified
                message = sleep ? "已向系统发送休眠请求。" :
                    verified == .normal && current.sleepDisabled == true
                    ? "Orexin 已停止保活；系统防休眠仍处于开启状态。" : "系统状态已回读确认。"
            } catch { self.error = true; message = error.localizedDescription }
        case .sleepCancelled:
            do {
                let current = try await backend.snapshot()
                guard current.matches(.normal, lockRequirement: lockRequirement) else { throw ModeError("取消休眠后正常模式未通过核验。") }
                active = .normal; snapshot = current
                message = "自动休眠已取消，当前为正常模式。"
            } catch { self.error = true; message = error.localizedDescription }
        case .needsLockPolicy(let target):
            pending = target; message = lockInstruction
            if sleep { message += "\n设置完成后请再次点「立即休眠」，不会自动打断当前工作。" }
            showPanel?()
        case .failed(let reason):
            error = true; message = reason; showPanel?()
        }
        busy = false
        switch deferredTransitions.next(currentRevision: automaticSleepRevision) {
        case .stop:
            await choose(.normal)
            return
        case .sleep(let battery):
            await choose(.normal, sleep: true, automatic: true, batterySleep: battery)
            return
        case .staleSleep: requestStopInProgress = false
        case .none: break
        }
        if mode != .normal, thermalProtectionRequired || thermalCleanupPending {
            // A failed readback/rollback may have hidden an acquired inhibitor.
            thermalCleanupPending = true
            await protectFromThermalPressure()
            return
        }
        if error {
            record((thermalCleanupPending ? "温度保护释放失败：" : "切换失败：") + message)
            if !thermalCleanupPending {
                notices.post(.operationFailed, title: "工作模式未通过核验", body: message)
            }
        }
        else if pending != nil { record("等待恢复立即锁屏保护。", notify: !thermalCleanupPending) }
        else { record(result == .sleepCancelled ? message : (sleep ? "已发送系统休眠请求。" : "模式已核验：" + mode.recordTitle)) }
        if requestReconcileNeeded && !requestReconcileRunning { await reconcileWorkRequests() }
        if verifiedWork { await applyWorkScreenPolicy(now: Date()) }
        if !automatic, !error, pending == nil, active == mode, previousMode != mode {
            if mode != .normal { featureNotificationHandler?("工作已开始：" + mode.title, .sessionStart) }
            else if previousMode == .desk || previousMode == .background {
                featureNotificationHandler?(snapshot?.sleepDisabled == true ? "Orexin 已停止保活；系统防休眠仍处于开启状态。" : "工作已结束，已恢复正常休眠。", .sessionEnd)
            }
        }
        onUpdate?()
        if quitWhenReady {
            if active == .normal && pending == nil && !error { sessions.shutdown(); behavior.saveStatistics(); quitApplication?() }
            else if mode != .normal { await choose(.normal) }
            else if error { quitWhenReady = false }
        }
    }
    package func openLockSettings() {
        Task { await backend.requestLockPolicy(.immediate) }
    }
    package func requestQuit() async {
        if serviceSocket != nil { await disconnectInterface(); return }
        if jobRunning {
            automation.cancelJobSleep(); workRequests.cancelSleep()
            convenienceMessage = "命令仍在运行。已取消完成后休眠；请等待命令结束后退出。"
            record(convenienceMessage); openPreferences?(); return
        }
        quitWhenReady = true
        if !busy { await choose(.normal) }
    }
    package func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginEnabled = SMAppService.mainApp.status == .enabled
            if enabled && !loginEnabled { message = "请在系统设置 → 通用 → 登录项中允许 Orexin。" }
        } catch { self.error = true; message = "登录启动设置失败：" + error.localizedDescription }
        onUpdate?()
    }
}
