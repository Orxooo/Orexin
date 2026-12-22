// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import AppKit
import ApplicationServices
import Combine
import OrexinKit

/// Session plans are configuration only. Active sessions are deliberately never persisted.
package enum SessionEndCondition: String, CaseIterable, Identifiable, Codable {
    case indefinite, duration, untilDate, application, process, download
    package var id: String { rawValue }
    package var title: String {
        switch self {
        case .indefinite: return L("手动结束")
        case .duration: return L("持续一段时间")
        case .untilDate: return L("到指定时间")
        case .application: return L("直到应用退出")
        case .process: return L("直到进程结束")
        case .download: return L("直到文件下载完成")
        }
    }
}

package enum SessionApplicationReading: Equatable { case running([Int32]), absent, unavailable }
package struct SessionFileStamp: Equatable {
    let bytes: Int64
    let modified: Date
    let identity: UInt64
}
package enum SessionDownloadReading: Equatable { case file(SessionFileStamp), missing, unavailable }

package struct SessionBehaviorOverride: Equatable, Codable {
    var display: Bool? = nil
    var saver: Bool? = nil
}

@MainActor package final class SessionController: ObservableObject {
    @Published package var endCondition: SessionEndCondition = .indefinite { didSet { preferences.set(endCondition.rawValue, forKey: "orexin.session.endCondition") } }
    @Published package var durationMinutes: Double = 60 { didSet { if durationMinutes.isFinite, (1...10080).contains(durationMinutes) { preferences.set(durationMinutes, forKey: "orexin.session.durationMinutes") } } }
    @Published package var endDate = Date().addingTimeInterval(3600) { didSet { if endDate.timeIntervalSince1970.isFinite { preferences.set(endDate, forKey: "orexin.session.endDate") } } }
    @Published package var applicationURL: URL? { didSet { preferences.set(applicationURL?.path, forKey: "orexin.session.applicationPath") } }
    @Published package var downloadURL: URL? { didSet { preferences.set(downloadURL?.path, forKey: "orexin.session.downloadPath") } }
    @Published package var selectedProcess: DiscoveredProcess?
    @Published package private(set) var processChoices: [DiscoveredProcess] = []
    @Published package private(set) var processDiscoveryStatus = "点击刷新，读取当前用户的进程"
    @Published var effectOverrides: SessionBehaviorOverride?
    @Published package var screenSaverExceptionBundleIDs: [String] = [] { didSet { preferences.set(screenSaverExceptionBundleIDs, forKey: "orexin.session.screenSaverExceptions") } }
    @Published package var downloadStabilitySeconds: Double = 30 { didSet {
        let bounded = Self.validInterval(downloadStabilitySeconds, fallback: 30)
        if bounded != downloadStabilitySeconds { downloadStabilitySeconds = bounded; return }
        preferences.set(downloadStabilitySeconds, forKey: "orexin.session.downloadStabilitySeconds")
    } }
    @Published package var mouseMovementIntervalSeconds: Double = 60 { didSet {
        let bounded = Self.validInterval(mouseMovementIntervalSeconds, fallback: 60)
        if bounded != mouseMovementIntervalSeconds { mouseMovementIntervalSeconds = bounded; return }
        preferences.set(mouseMovementIntervalSeconds, forKey: "orexin.session.mouseMovementIntervalSeconds")
    } }
    @Published package var mouseIdleThresholdSeconds: Double = 60 { didSet {
        let bounded = Self.validInterval(mouseIdleThresholdSeconds, fallback: 60)
        if bounded != mouseIdleThresholdSeconds { mouseIdleThresholdSeconds = bounded; return }
        preferences.set(mouseIdleThresholdSeconds, forKey: "orexin.session.mouseIdleThresholdSeconds")
    } }
    @Published package var mouseStopAfterIdleSeconds: Double? { didSet {
        let bounded = mouseStopAfterIdleSeconds.flatMap { $0.isFinite ? Self.validInterval($0, fallback: 3600) : nil }
        if bounded != mouseStopAfterIdleSeconds { mouseStopAfterIdleSeconds = bounded; return }
        preferences.set(mouseStopAfterIdleSeconds, forKey: "orexin.session.mouseStopAfterIdleSeconds")
    } }
    @Published package var mouseOnlyWhenIdle = true { didSet { preferences.set(mouseOnlyWhenIdle, forKey: "orexin.session.mouseOnlyWhenIdle") } }
    @Published package var diskAccessIntervalSeconds: Double = 60 { didSet {
        let bounded = Self.validInterval(diskAccessIntervalSeconds, fallback: 60)
        if bounded != diskAccessIntervalSeconds { diskAccessIntervalSeconds = bounded; return }
        preferences.set(diskAccessIntervalSeconds, forKey: "orexin.session.diskAccessIntervalSeconds")
    } }
    @Published package var defaultMode: WorkMode = .desk { didSet { preferences.set(defaultMode == .background ? "background" : "desk", forKey: "orexin.session.defaultMode") } }
    @Published var preventDisplaySleep = false { didSet { saveChoices() } }
    @Published var preventScreenSaver = false { didSet { hasScreenSaverPreference = true; saveChoices() } }
    private var hasScreenSaverPreference = false
    var screenPolicyPreventsSleep: Bool?
    var requestedScreenSaverPrevention: Bool?
    var configuredScreenPolicyProvider: (() -> Bool)?
    @Published package var screenSaverControlAvailable = true
    // Cursor motion always starts disabled. Granting Accessibility is a separate explicit action.
    @Published package var moveCursor = false { didSet { if oldValue != moveCursor { remoteCursorChanged?(moveCursor) } } }
    @Published package private(set) var cursorAccessGranted = false
    @Published package private(set) var cursorAccessStatus = "尚未检查辅助功能权限"
    var cursorAccessCheck: () -> Bool = { AXIsProcessTrusted() }
    var cursorAccessRequest: @MainActor () -> Bool = NativeSessionEffects.requestAccessibility
    var cursorAccessSettings: () -> Bool = {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else { return false }
        return NSWorkspace.shared.open(url)
    }
    @Published package var driveAlive = false { didSet { saveChoices() } }
    @Published package var driveDirectories: [URL] = [] { didSet { preferences.set(driveDirectories.map(\.path), forKey: "orexin.session.driveDirectories") } }
    @Published package private(set) var isActive = false
    @Published package private(set) var isStarting = false
    @Published package private(set) var status = "会话尚未开始"
    @Published package private(set) var effectReport = SessionEffectReport()
    @Published package private(set) var deadline: Date?
    @Published package private(set) var downloadProgressPercent: Double?

    var remoteCursorChanged: ((Bool) -> Void)?
    var remoteStart: (() async -> Void)?
    var remoteEnd: (() async -> Void)?
    var remoteExtend: ((Double) async -> Bool)?
    package func extendRemotely(minutes: Double) async -> Bool {
        if let remoteExtend { return await remoteExtend(minutes) }
        return extend(minutes: minutes)
    }
    func observeRuntime(_ value: CoreSessionSnapshot) {
        if isActive != value.active { isActive = value.active }
        if isStarting != value.starting { isStarting = value.starting }
        if status != value.status { status = value.status }
        if deadline != value.deadline { deadline = value.deadline }
        if effectReport != value.effects { effectReport = value.effects }
        if downloadProgressPercent != value.downloadProgress { downloadProgressPercent = value.downloadProgress }
        if effectOverrides != value.overrides { effectOverrides = value.overrides }
        if moveCursor != value.cursor || screenPolicyPreventsSleep != value.preventDisplay ||
            requestedScreenSaverPrevention != value.preventSaver {
            objectWillChange.send()
            if moveCursor != value.cursor { _moveCursor = Published(initialValue: value.cursor) }
            screenPolicyPreventsSleep = value.preventDisplay
            requestedScreenSaverPrevention = value.preventSaver
        }
    }
    func reloadConfiguration() {
        let source = SessionController(preferences: preferences, effects: effects)
        // Most of these properties write themselves back to preferences; assign only real changes.
        func update<Value: Equatable>(_ field: ReferenceWritableKeyPath<SessionController, Value>) {
            if self[keyPath: field] != source[keyPath: field] { self[keyPath: field] = source[keyPath: field] }
        }
        update(\.endCondition); update(\.durationMinutes); update(\.endDate)
        update(\.applicationURL); update(\.downloadURL)
        update(\.defaultMode); update(\.preventDisplaySleep)
        if preventScreenSaver != source.preventScreenSaver { _preventScreenSaver = Published(initialValue: source.preventScreenSaver) }
        update(\.hasScreenSaverPreference)
        update(\.screenSaverExceptionBundleIDs)
        update(\.driveAlive); update(\.driveDirectories)
        update(\.downloadStabilitySeconds)
        update(\.mouseMovementIntervalSeconds)
        update(\.mouseOnlyWhenIdle); update(\.mouseIdleThresholdSeconds)
        update(\.mouseStopAfterIdleSeconds); update(\.diskAccessIntervalSeconds)
    }
    var onBegin: ((WorkMode) async -> Bool)?
    var onEnd: (() async -> Void)?
    var onConditionEnd: (() async -> Void)?
    var onExtended: ((Double) -> Void)?
    var workingProvider: (() -> Bool)?
    var workVerificationPending: (() -> Bool)?
    var applicationProbe: (URL) -> SessionApplicationReading = SessionController.readApplication
    var screenSaverExceptionProbe: (String) -> SessionApplicationReading = SessionController.readRunningBundleIdentifier
    var processProbe: (NativeProcessIdentity) -> NativeProcessReading = ProcessDiscovery.presence
    var processDiscovery: () -> ProcessDiscoverySnapshot = { ProcessDiscovery.snapshot() }
    var downloadProbe: (URL) -> SessionDownloadReading = SessionController.readDownload
    private let preferences: UserDefaults
    private let effects: SessionEffectManaging
    private let downloadProgressObserver = SessionDownloadProgressObserver()
    private var generation = UUID()
    private var stopped = false
    private var plan: SessionPlan?
    private var downloadStamp: SessionFileStamp?
    private var downloadObservedProgress = false
    private var downloadStableSince: Date?
    private var downloadObservedURL: URL?
    private var downloadFinalBaseline: SessionDownloadReading?

    private enum SessionPlan { case indefinite, deadline(Date), application(URL), process(DiscoveredProcess), download(URL) }
    init(preferences: UserDefaults, effects: SessionEffectManaging? = nil) {
        self.preferences = preferences
        self.effects = effects ?? NativeSessionEffects()
        // Wrapper initialization keeps observers from writing defaults over stored choices.
        _endCondition = Published(initialValue: preferences.string(forKey: "orexin.session.endCondition").flatMap(SessionEndCondition.init(rawValue:)) ?? .indefinite)
        let duration = preferences.object(forKey: "orexin.session.durationMinutes") as? Double ?? 60
        _durationMinutes = Published(initialValue: duration.isFinite && (1...10080).contains(duration) ? duration : 60)
        _endDate = Published(initialValue: preferences.object(forKey: "orexin.session.endDate") as? Date ?? Date().addingTimeInterval(3600))
        _applicationURL = Published(initialValue: preferences.string(forKey: "orexin.session.applicationPath").map { URL(fileURLWithPath: $0) })
        _downloadURL = Published(initialValue: preferences.string(forKey: "orexin.session.downloadPath").map { URL(fileURLWithPath: $0) })
        _screenSaverExceptionBundleIDs = Published(initialValue: Array(Set(preferences.stringArray(forKey: "orexin.session.screenSaverExceptions") ?? [])).filter { !$0.isEmpty }.sorted())
        _defaultMode = Published(initialValue: preferences.string(forKey: "orexin.session.defaultMode") == "background" ? .background : .desk)
        _preventDisplaySleep = Published(initialValue: preferences.bool(forKey: "orexin.session.preventDisplaySleep"))
        // Initializing through the backing wrapper avoids treating the default
        // value as a user choice when no saver preference has been stored.
        _preventScreenSaver = Published(initialValue: preferences.bool(forKey: "orexin.session.preventScreenSaver"))
        hasScreenSaverPreference = preferences.object(forKey: "orexin.session.preventScreenSaver") != nil
        _driveAlive = Published(initialValue: preferences.bool(forKey: "orexin.session.driveAlive"))
        _downloadStabilitySeconds = Published(initialValue: Self.validInterval(preferences.object(forKey: "orexin.session.downloadStabilitySeconds") as? Double ?? 30, fallback: 30))
        _mouseMovementIntervalSeconds = Published(initialValue: Self.validInterval(preferences.object(forKey: "orexin.session.mouseMovementIntervalSeconds") as? Double ?? 60, fallback: 60))
        _diskAccessIntervalSeconds = Published(initialValue: Self.validInterval(preferences.object(forKey: "orexin.session.diskAccessIntervalSeconds") as? Double ?? 60, fallback: 60))
        _mouseOnlyWhenIdle = Published(initialValue: preferences.object(forKey: "orexin.session.mouseOnlyWhenIdle") as? Bool ?? true)
        _mouseIdleThresholdSeconds = Published(initialValue: Self.validInterval(preferences.object(forKey: "orexin.session.mouseIdleThresholdSeconds") as? Double ?? 60, fallback: 60))
        if let stored = preferences.object(forKey: "orexin.session.mouseStopAfterIdleSeconds") as? Double, stored.isFinite { _mouseStopAfterIdleSeconds = Published(initialValue: Self.validInterval(stored, fallback: 3600)) }
        _driveDirectories = Published(initialValue: (preferences.stringArray(forKey: "orexin.session.driveDirectories") ?? []).map { URL(fileURLWithPath: $0, isDirectory: true) })
    }

    var choices: SessionEffectChoices {
        SessionEffectChoices(preventDisplaySleep: effectivePreventDisplaySleep, preventScreenSaver: effectivePreventScreenSaver, moveCursor: moveCursor && screenPolicyPreventsSleep != false, driveAlive: driveAlive, mouseMovementIntervalSeconds: mouseMovementIntervalSeconds, mouseOnlyWhenIdle: mouseOnlyWhenIdle, mouseIdleThresholdSeconds: mouseIdleThresholdSeconds, mouseStopAfterIdleSeconds: mouseStopAfterIdleSeconds, diskAccessIntervalSeconds: diskAccessIntervalSeconds)
    }
    package var effectivePreventDisplaySleep: Bool {
        screenPolicyPreventsSleep ?? effectOverrides?.display ?? configuredScreenPolicyProvider?() ?? preventDisplaySleep
    }
    package var effectivePreventScreenSaver: Bool {
        // Allowing display sleep must release activity assertions. While keeping
        // the display awake, an explicit saver choice remains independent.
        let displayPrevention = screenPolicyPreventsSleep ?? configuredScreenPolicyProvider?()
        if displayPrevention == false { return false }
        return requestedScreenSaverPrevention ?? screenSaverChoice(keepingDisplayActive: displayPrevention ?? false)
    }
    func screenSaverChoice(keepingDisplayActive: Bool) -> Bool {
        effectOverrides?.saver ?? (hasScreenSaverPreference ? preventScreenSaver : keepingDisplayActive)
    }
    var screenSaverExceptionActive: Bool {
        guard workingProvider?() == true else { return false }
        for identifier in screenSaverExceptionBundleIDs {
            switch screenSaverExceptionProbe(identifier) {
            case .running(let pids) where !pids.isEmpty: return true
            case .unavailable: return true // Unknown activity must not start a saver over an exception app.
            default: break
            }
        }
        return false
    }
    func setDisplayPrevention(_ enabled: Bool) {
        var value = effectOverrides ?? SessionBehaviorOverride(); value.display = enabled; effectOverrides = value
    }
    func setScreenSaverPrevention(_ enabled: Bool) {
        var value = effectOverrides ?? SessionBehaviorOverride(); value.saver = enabled; effectOverrides = value
    }
    private static func validInterval(_ value: Double, fallback: Double) -> Double {
        value.isFinite ? min(max(value, 1), 86400) : fallback
    }
    package func refreshProcesses() {
        let reading = processDiscovery()
        processChoices = reading.processes
        processDiscoveryStatus = !reading.isAvailable ? "无法读取进程列表，请重试" : reading.isComplete ? LF("已读取当前用户的 %d 个进程", reading.processes.count) : LF("已读取 %d 个进程；%d 个暂不可核验", reading.processes.count, reading.unavailableCount)
    }
    @discardableResult package func extend(minutes: Double, now: Date = Date()) -> Bool {
        guard minutes.isFinite, (1...10080).contains(minutes) else { status = "延长时长须为 1 分钟至 7 天"; return false }
        guard !stopped, isActive, case .deadline(let current) = plan, current > now, workingProvider?() == true else {
            status = "只有已核验且尚未到期的定时会话可以延长"; return false
        }
        let next = current.addingTimeInterval(minutes * 60)
        guard next.timeIntervalSince1970.isFinite else { status = "延长后的时间无效"; return false }
        plan = .deadline(next); deadline = next; endDate = next
        status = sessionStatus(now: now)
        onExtended?(minutes)
        return true
    }
    private func saveChoices() {
        preferences.set(preventDisplaySleep, forKey: "orexin.session.preventDisplaySleep")
        if hasScreenSaverPreference { preferences.set(preventScreenSaver, forKey: "orexin.session.preventScreenSaver") }
        preferences.set(driveAlive, forKey: "orexin.session.driveAlive")
    }

    package func start(now: Date = Date()) async {
        if let remoteStart {
            guard !isActive, !isStarting else { return }
            isStarting = true
            await remoteStart()
            isStarting = false
            return
        }
        guard !stopped, !isActive, !isStarting else { return }
        effects.release(); effectReport = inactiveEffectReport()
        downloadProgressObserver.stop(); downloadProgressPercent = nil
        downloadStamp = nil; downloadObservedProgress = false; downloadStableSince = nil; downloadObservedURL = nil; downloadFinalBaseline = nil
        let newPlan: SessionPlan
        switch endCondition {
        case .indefinite: newPlan = .indefinite
        case .duration:
            guard durationMinutes.isFinite, durationMinutes >= 1, durationMinutes <= 10080 else { status = "请选择 1 分钟至 7 天的时长"; return }
            newPlan = .deadline(now.addingTimeInterval(durationMinutes * 60))
        case .untilDate:
            guard endDate > now else { status = "结束时间必须晚于当前时间"; return }
            newPlan = .deadline(endDate)
        case .application:
            guard let url = applicationURL else { status = "请先选择正在运行的应用"; return }
            guard case .running(let pids) = applicationProbe(url), !pids.isEmpty else { status = "所选应用没有运行，或无法核验应用身份"; return }
            newPlan = .application(url)
        case .process:
            guard let process = selectedProcess, processProbe(process.identity) == .running else { status = "请先选择仍在运行且身份可核验的进程"; return }
            newPlan = .process(process)
        case .download:
            guard let selected = downloadURL else { status = "请先选择正在下载的文件"; return }
            let url = Self.downloadContainer(selected)
            switch downloadProbe(url) {
            case .file(let stamp): downloadStamp = stamp; downloadObservedURL = url
            case .missing: break
            case .unavailable: status = "无法读取所选文件，请重新选择"; return
            }
            if Self.isPartial(url) { downloadFinalBaseline = downloadProbe(url.deletingPathExtension()) }
            newPlan = .download(url)
        }
        guard let onBegin else { status = "会话控制暂不可用"; return }
        let token = UUID(); generation = token; isStarting = true; status = "正在核验工作模式…"
        let began = await onBegin(defaultMode == .background ? .background : .desk)
        guard generation == token, !stopped else { return }
        isStarting = false
        guard began, workingProvider?() == true else {
            effects.release(); status = "工作模式未通过核验，会话没有开始"; return
        }
        plan = newPlan; isActive = true
        if case .deadline(let value) = newPlan { deadline = value }
        else { deadline = nil }
        status = sessionStatus(now: now)
        if case .download(let url) = newPlan {
            let urls = Self.isPartial(url) ? [url, url.deletingPathExtension()] : [url]
            downloadProgressObserver.start(urls: urls) { [weak self] value in
                guard let self, self.generation == token, self.isActive else { return }
                self.downloadProgressPercent = value
            }
        }
        // Re-read immediately: the selected app may have exited while mode activation awaited.
        await tick(now: now)
    }

    package func end() async {
        if let remoteEnd { await remoteEnd(); return }
        guard isActive || isStarting else { return }
        let wasActive = isActive
        clear(status: "会话已结束")
        if wasActive { await onEnd?() }
    }

    /// Called before every manual mode/lock action, so a monitored session cannot later undo it.
    func manualModeChanged() {
        if isActive || isStarting { clear(status: "会话已随手动操作取消") }
        else { effects.release(); effectReport = inactiveEffectReport() }
    }
    func shutdown() { stopped = true; clear(status: "会话已退出") }

    private func clear(status: String) {
        generation = UUID(); plan = nil; deadline = nil; isActive = false; isStarting = false
        effects.release(); effectReport = inactiveEffectReport(); self.status = status
        downloadProgressObserver.stop(); downloadProgressPercent = nil
        downloadStamp = nil; downloadStableSince = nil; downloadObservedProgress = false; downloadObservedURL = nil; downloadFinalBaseline = nil
    }

    func tick(now: Date, readDisplay: (() -> DisplayState)? = nil) async {
        guard remoteStart == nil else { return }
        guard !stopped else { effects.release(); return }
        guard workingProvider?() == true || workVerificationPending?() == true else {
            if isActive {
                // Disarm before awaiting: subsequent ticks must not request another
                // teardown. The coordinator releases its owned inhibitors before
                // asking the user to restore a changed lock policy.
                clear(status: "工作状态未通过核验，会话已停止")
                await onEnd?()
                // Do not mutate state after the callback: a manual mode change
                // may have taken ownership while its asynchronous cleanup awaited.
            } else { effects.release(); effectReport = inactiveEffectReport() }
            return
        }
        guard isActive, let plan else {
            updateEffectReport(now: now, display: readDisplay?())
            return
        }
        var finished = false
        switch plan {
        case .indefinite: status = "会话进行中 · 手动结束"
        case .deadline(let value): finished = now >= value; status = sessionStatus(now: now)
        case .application(let url):
            switch applicationProbe(url) {
            case .running(let pids):
                if pids.isEmpty { finished = true }
                else { status = LF("等待 %@ 退出", url.deletingPathExtension().lastPathComponent) }
            case .absent: finished = true
            case .unavailable: status = "暂时无法核验应用，会话继续等待"
            }
        case .process(let process):
            switch processProbe(process.identity) {
            case .running: status = LF("等待 %@（PID %d）结束", process.name, process.identity.pid)
            case .exited: finished = true
            case .unavailable: status = "暂时无法核验所选进程，会话继续等待"
            }
        case .download(let url): finished = observeDownload(url, now: now)
        }
        if finished {
            clear(status: "会话条件已满足，正在恢复正常模式…")
            let token = generation
            if let onConditionEnd { await onConditionEnd() } else { await onEnd?() }
            if generation == token { status = "会话已结束" }
            return
        }
        // Effects never substitute for the coordinator's verified system-sleep/lock contract.
        updateEffectReport(now: now, display: readDisplay?())
    }

    private func sessionStatus(now: Date) -> String {
        guard let deadline else { return "会话进行中" }
        let minutes = max(0, Int(ceil(deadline.timeIntervalSince(now) / 60)))
        return LF("会话进行中 · 剩余 %d 分钟", minutes)
    }

    private func observeDownload(_ original: URL, now: Date) -> Bool {
        let partial = Self.isPartial(original)
        var url = original
        var reading = downloadProbe(url)
        if partial, case .missing = reading {
            url = original.deletingPathExtension(); reading = downloadProbe(url)
            if case .file(let final) = reading {
                // Cancelling a partial download can leave an unrelated, older
                // destination behind. Its mere presence is not completion.
                if reading == downloadFinalBaseline {
                    downloadStableSince = nil
                    status = "临时文件已消失，但原目标文件没有变化；继续等待"
                    return false
                }
                if downloadFinalBaseline == .unavailable, final.identity != downloadStamp?.identity {
                    downloadStableSince = nil
                    status = "无法确认重命名后的文件身份；继续等待"
                    return false
                }
            }
        }
        guard case .file(let stamp) = reading else {
            downloadStableSince = nil
            status = reading == .missing ? "文件暂不可见，等待下载进展或完成后的重命名" : "无法读取文件，完成判断已暂停"
            return false
        }
        if let previous = downloadStamp {
            if stamp.bytes > previous.bytes {
                downloadObservedProgress = true
            }
            if stamp != previous || downloadObservedURL != url || downloadStableSince == nil { downloadStableSince = now }
        } else {
            if stamp.bytes > 0 { downloadObservedProgress = true }
            downloadStableSince = now
        }
        downloadStamp = stamp; downloadObservedURL = url
        guard downloadObservedProgress else { status = "等待文件实际增长 · 已存在的静止文件不会被视为完成"; return false }
        guard !(partial && url == original) else { status = "文件仍有下载临时后缀，等待完成后的重命名"; return false }
        guard stamp.bytes > 0, let stable = downloadStableSince else { status = "等待有效下载内容"; return false }
        let elapsed = max(0, now.timeIntervalSince(stable))
        status = LF("已观察到下载进展 · 等待文件稳定 %d 秒", max(0, Int(ceil(downloadStabilitySeconds - elapsed))))
        return elapsed >= downloadStabilitySeconds
    }
    private static func isPartial(_ url: URL) -> Bool { ["crdownload", "part", "partial", "download", "tmp"].contains(url.pathExtension.lowercased()) }

    // Safari moves the same-named payload out of its .download package when
    // finished. Track the package even when the user selects its inner file.
    nonisolated private static func downloadContainer(_ url: URL) -> URL {
        let parent = url.deletingLastPathComponent()
        return parent.pathExtension.lowercased() == "download"
            && parent.deletingPathExtension().lastPathComponent == url.lastPathComponent ? parent : url
    }

    nonisolated static func readApplication(_ url: URL) -> SessionApplicationReading {
        guard let bundle = Bundle(url: url), let identifier = bundle.bundleIdentifier,
              FileManager.default.fileExists(atPath: url.path) else { return .unavailable }
        let expected = url.standardizedFileURL.resolvingSymlinksInPath()
        let pids = NSWorkspace.shared.runningApplications.filter {
            !$0.isTerminated && $0.bundleIdentifier == identifier && $0.bundleURL?.standardizedFileURL.resolvingSymlinksInPath() == expected
        }.map(\.processIdentifier)
        return pids.isEmpty ? .absent : .running(pids.sorted())
    }
    nonisolated static func readDownload(_ url: URL) -> SessionDownloadReading {
        do {
            var attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            if attrs[.type] as? FileAttributeType == .typeDirectory, url.pathExtension.lowercased() == "download" {
                let payload = url.appendingPathComponent(url.deletingPathExtension().lastPathComponent)
                // Read only the explicitly selected payload, never private
                // browser metadata or arbitrary files inside the package.
                guard let payloadAttrs = try? FileManager.default.attributesOfItem(atPath: payload.path) else { return .unavailable }
                attrs = payloadAttrs
            }
            guard attrs[.type] as? FileAttributeType == .typeRegular,
                  let size = attrs[.size] as? NSNumber, let modified = attrs[.modificationDate] as? Date,
                  let identity = attrs[.systemFileNumber] as? NSNumber else { return .unavailable }
            return .file(SessionFileStamp(bytes: size.int64Value, modified: modified, identity: identity.uint64Value))
        } catch {
            let value = error as NSError
            if value.domain == NSCocoaErrorDomain && value.code == NSFileReadNoSuchFileError { return .missing }
            return .unavailable
        }
    }

    nonisolated static func readRunningBundleIdentifier(_ identifier: String) -> SessionApplicationReading {
        let pids = NSWorkspace.shared.runningApplications.filter { !$0.isTerminated && $0.bundleIdentifier == identifier }.map(\.processIdentifier)
        return pids.isEmpty ? .absent : .running(pids)
    }
    package func chooseScreenSaverException() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = false; panel.canChooseFiles = true
        panel.allowedContentTypes = [.applicationBundle]; panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "添加屏保例外"; panel.message = "此应用运行时暂停本应用的自动屏保，不会修改系统密码要求。"
        if panel.runModal() == .OK, let url = panel.url, let id = Bundle(url: url)?.bundleIdentifier,
           !id.isEmpty, !screenSaverExceptionBundleIDs.contains(id) { screenSaverExceptionBundleIDs.append(id) }
    }
    package func screenSaverExceptionName(_ identifier: String) -> String {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: identifier)?.deletingPathExtension().lastPathComponent ?? identifier
    }
    package func chooseApplication() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = false; panel.canChooseFiles = true
        panel.allowedContentTypes = [.applicationBundle]; panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "选择应用"; panel.message = "选择当前正在运行的应用；其所有匹配实例退出后结束会话。"
        if panel.runModal() == .OK { applicationURL = panel.url }
    }
    package func chooseDownload() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = false; panel.canChooseFiles = true
        panel.treatsFilePackagesAsDirectories = false
        panel.prompt = "监测文件"; panel.message = "选择正在写入的下载文件或 Safari 的 .download 文件。观察到增长并完成重命名后，达到所设稳定时长才结束；网络暂停也可能被视为稳定。"
        if panel.runModal() == .OK { downloadURL = panel.url }
    }
    package func chooseDriveDirectory() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false
        panel.prompt = "添加目录"; panel.message = "仅选择本地磁盘目录；工作期间按所设间隔写入并同步一个临时小文件，然后删除。"
        if panel.runModal() == .OK, let url = panel.url, !driveDirectories.contains(url) { driveDirectories.append(url) }
    }
    private func inactiveEffectReport() -> SessionEffectReport {
        var report = SessionEffectReport()
        if effectivePreventDisplaySleep { report.display = "等待进入工作模式" }
        if effectivePreventScreenSaver { report.screenSaver = "等待进入工作模式" }
        if moveCursor { report.cursor = "等待进入工作模式" }
        return report
    }
    private func updateEffectReport(now: Date, display: DisplayState?) {
        let working = workingProvider?() == true
        guard working else { effects.release(); effectReport = inactiveEffectReport(); return }
        var selected = choices
        selected.display = display
        var report = effects.update(working: true, choices: selected, directories: driveDirectories, now: now)
        if moveCursor, screenPolicyPreventsSleep == false {
            report.cursor = "当前屏幕策略允许熄屏，鼠标移动已暂停"
        }
        if screenPolicyPreventsSleep == true, effectOverrides?.display == false {
            report.display = "其他工作任务要求显示器保持唤醒"
        }
        if requestedScreenSaverPrevention == true,
           !screenSaverChoice(keepingDisplayActive: screenPolicyPreventsSleep == true) {
            report.screenSaver = "其他工作任务仍要求暂停屏保"
        }
        effectReport = report
    }
    package func refreshCursorAccess() {
        cursorAccessGranted = cursorAccessCheck()
        cursorAccessStatus = cursorAccessGranted ? "辅助功能已授权" : "需要在系统设置中授予辅助功能权限"
    }
    package func requestCursorAccess() {
        refreshCursorAccess()
        guard !cursorAccessGranted else { return }
        if cursorAccessRequest() {
            cursorAccessGranted = true
            cursorAccessStatus = "辅助功能已授权"
        } else {
            cursorAccessStatus = cursorAccessSettings()
                ? "已打开辅助功能设置，请开启 Orexin 后返回"
                : "无法打开权限设置，请前往系统设置的隐私与安全性检查辅助功能"
        }
    }
}
