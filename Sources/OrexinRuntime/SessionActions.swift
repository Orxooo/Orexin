// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import Foundation
import OrexinKit

extension AppModel {
    package var verifiedWork: Bool { !busy && !error && pending == nil && (active == .desk || active == .background) && keepsAwake && snapshot.map { lockRequirement.accepts($0.lockPolicy) && (!unlockedWorkEnabled || $0.lockPolicy == .off) } == true }
    package var awakeOptionsVerified: Bool {
        guard verifiedWork, let active else { return false }
        if serviceSocket != nil {
            return !remoteTaskStatus.values.contains { $0.request.state == .active && !$0.satisfied }
        }
        let behavior = workScreen.behavior(for: active)
        return workScreen.isVerified(behavior)
            && (!behavior.keepsDisplayActive || sessions.effectReport.displayAssertionActive)
            && (!sessions.effectivePreventScreenSaver || sessions.effectReport.screenSaverAssertionActive)
    }
    package var screenEffectsControlledByOtherTasks: Bool { verifiedWork && legacyWorkMode == nil && workRequests.demand != nil }
    package func changeDisplayPrevention(_ enabled: Bool) async {
        if serviceSocket != nil { _ = await mutateCore("core-effects", intent: .init(display: enabled)); return }
        if !enabled && otherTasksRequireDisplay {
            message = "其他任务仍要求屏幕保持工作。"; onUpdate?(); return
        }
        guard !screenEffectsControlledByOtherTasks else {
            message = "当前仅有其他任务在运行；请先启动工作会话再调整显示器和屏保。"
            onUpdate?(); return
        }
        let mode = legacyWorkMode ?? (active == .background ? WorkMode.background : .desk)
        if verifiedWork {
            workScreen.runtimeBehavior = enabled ? .normalBrightness : .systemIdle
            sessions.setDisplayPrevention(enabled)
        } else {
            for target in [WorkMode.desk, .background] {
                workScreen.select(enabled ? .normalBrightness : .systemIdle, for: target)
            }
            sessions.preventDisplaySleep = enabled
        }
        await applyWorkScreenPolicy(now: Date())
        if enabled, mode == .background { await reapplyServiceDimming() }
        onUpdate?()
    }
    package func setWorkScreenBehavior(_ behavior: WorkScreenBehavior) async {
        if serviceSocket != nil { _ = await mutateCore("core-effects", intent: .init(behavior: behavior)); return }
        guard verifiedWork, let active, WorkScreenBehavior.choices(for: active).contains(behavior) else { return }
        guard allowsScreenChoice(behavior) else {
            message = "其他任务仍要求屏幕保持工作。"; onUpdate?(); return
        }
        workScreen.select(behavior, for: legacyWorkMode ?? active)
        sessions.setDisplayPrevention(behavior.keepsDisplayActive)
        await applyWorkScreenPolicy(now: Date())
        if behavior == .dim { await reapplyServiceDimming() }
        onUpdate?()
    }
    private func reapplyServiceDimming() async {
        guard serviceSocket != nil else { workScreen.reapplyDimming(); return }
        do { adoptServiceReply(try await serviceCall(.init("display-reapply"))) }
        catch { message = error.localizedDescription }
    }
    package func restoreDesktopBrightnessFromKey() async {
        guard verifiedWork, workScreen.restoreDesktopBrightnessOnKey,
              workScreen.behavior(for: .desk) == .dim else { return }
        if serviceSocket != nil {
            do { adoptServiceReply(try await serviceCall(.init("display-restore-on-key"))) }
            catch { message = error.localizedDescription }
        } else {
            workScreen.handleDimExitInput()
        }
        onUpdate?()
    }
    private var independentScreenRequirement: RequestScreen {
        workRequests.active.filter { $0.spec.source != "interface" }.map(\.spec.requiredScreen)
            .max { $0.priority < $1.priority } ?? .idle
    }
    package var otherTasksRequireDisplay: Bool { independentScreenRequirement != .idle }
    package var otherTasksRequireScreenSaverPrevention: Bool {
        workRequests.active.contains { $0.spec.source != "interface" && $0.spec.requiredScreen != .idle && $0.spec.preventScreenSaver != false }
    }
    package func allowsScreenChoice(_ behavior: WorkScreenBehavior) -> Bool {
        switch independentScreenRequirement {
        case .idle: return true
        case .dim: return behavior.keepsDisplayActive
        case .awake: return behavior == .normalBrightness
        }
    }
    package func sleepDisplayNow() async {
        guard !otherTasksRequireDisplay else {
            message = "其他任务需要屏幕，暂不能立即熄屏。"
            onUpdate?(); return
        }
        if serviceSocket != nil {
            do { adoptServiceReply(try await serviceCall(.init("display-sleep"))) } catch { message = error.localizedDescription }
            return
        }
        guard verifiedWork, !sessions.isStarting else { return }
        workScreen.runtimeBehavior = .immediateSleep
        await applyWorkScreenPolicy(now: Date())
        onUpdate?()
    }
    package func selectWorkPreset(_ mode: WorkMode) async {
        if aiReading == nil, mode != .normal, sessions.isActive || triggerOwnedMode != nil {
            await changeSessionLidMode(mode == .background)
        } else { await choose(mode) }
    }
    package func applyWorkScreenPolicy(now: Date) async {
        guard serviceSocket == nil else { return }
        workScreen.allowsDimExit = { [weak self] in self?.verifiedWork == true }
        // A mode transition temporarily clears active/snapshot. Do not treat
        // that transient state as a failed session when a display wakes.
        guard !busy else { return }
        if serviceSocket != nil, interfaceHandle != nil { await chooseThroughService(aggregateMode(), sleep: false, automatic: true, reconcilingRequests: true) }
        updateRequestScreenPolicy()
        if verifiedWork, let active {
            sessions.screenPolicyPreventsSleep = workScreen.behavior(for: active).keepsDisplayActive
        } else { sessions.screenPolicyPreventsSleep = nil }
        sessions.requestedScreenSaverPrevention = workRequests.demand.map { demand in
            let ownChoice = legacyWorkMode.map { mode in
                workScreen.ownBehavior(for: mode).keepsDisplayActive
                    && sessions.screenSaverChoice(keepingDisplayActive: true)
            } ?? false
            return demand.preventScreenSaver || ownChoice
        }
        // Sample after any session end-condition checks, immediately before applying effects.
        lazy var state = DisplayState.read()
        await sessions.tick(now: now, readDisplay: { state })
        observeDisplay(state)
        await workScreen.tick(mode: active, working: verifiedWork, state: state,
                              onBattery: battery?.onBattery == true, now: now)
    }
    package func changeScreenSaverPrevention(_ enabled: Bool) async {
        if serviceSocket != nil { _ = await mutateCore("core-effects", intent: .init(saver: enabled)); return }
        if !enabled && otherTasksRequireScreenSaverPrevention {
            message = "其他任务仍要求暂停屏保。"; onUpdate?(); return
        }
        guard !screenEffectsControlledByOtherTasks else {
            message = "当前仅有其他任务在运行；请先启动工作会话再调整显示器和屏保。"
            onUpdate?(); return
        }
        guard sessions.screenSaverControlAvailable else {
            message = "当前后台服务不支持独立屏保控制，请完成任务后重启后台服务。"
            onUpdate?(); return
        }
        let mode = legacyWorkMode ?? (active == .background ? WorkMode.background : verifiedWork ? .desk : sessions.defaultMode)
        if enabled {
            if verifiedWork {
                if !workScreen.ownBehavior(for: mode).keepsDisplayActive {
                    workScreen.runtimeBehavior = .normalBrightness
                    sessions.setDisplayPrevention(true)
                }
            } else {
                for target in [WorkMode.desk, .background] where !workScreen.ownBehavior(for: target).keepsDisplayActive {
                    workScreen.select(.normalBrightness, for: target)
                }
            }
        }
        if verifiedWork {
            sessions.setScreenSaverPrevention(enabled)
            // Declaring activity also delays display sleep. Select the matching
            // policy instead of silently discarding the user's ON action.
        } else { sessions.preventScreenSaver = enabled }
        await applyWorkScreenPolicy(now: Date())
        onUpdate?()
    }
    func setTriggersEnabled(_ enabled: Bool) async {
        if serviceSocket != nil { _ = await mutateCore("core-triggers", enabled: enabled); return }
        triggers.enabled = enabled
        if !enabled, triggerOwnedMode != nil, !sessions.isActive {
            triggerOwnedMode = nil; triggerOwnedRuleID = nil; appliedTriggerBehavior = nil
            triggerRuntimeMode = nil; sessions.effectOverrides = nil
            workScreen.runtimeBehavior = nil
            await reconcileWorkRequests()
        }
        if enabled { suppressedTriggerIDs.removeAll() }
        lastFeatureSample = .distantPast
        await tickFeatures(now: Date(), battery: battery)
    }
    func changeSessionLidMode(_ enabled: Bool) async {
        if serviceSocket != nil { _ = await mutateCore("core-lid", enabled: enabled); return }
        sessions.defaultMode = enabled ? .background : .desk
        guard !busy, !sessions.isStarting else { return }
        if aiMonitor != nil {
            aiTarget = enabled ? .background : .desk
            if aiDemand != nil { aiDemand = aiTarget; await reconcileWorkRequests() }
            return
        }
        if sessions.isActive || triggerOwnedMode != nil {
            let target: WorkMode = enabled ? .background : .desk
            if sessions.isActive { sessionWorkMode = target }
            if triggerOwnedMode != nil { triggerOwnedMode = target }
            await choose(target, automatic: true)
            if verifiedWork, active == target, triggerOwnedMode != nil {
                triggerRuntimeMode = target; triggerOwnedMode = target
            }
        } else { await setRunsWithLidClosed(enabled) }
    }
    package func performShortcut(_ id: UInt32) async {
        guard !busy, !sessions.isStarting else { return }
        switch id {
        case 1, 2: await selectWorkPreset(preferredAwakeMode)
        case 3: await choose(.normal)
        case 4:
            if verifiedWork { await choose(.normal) }
            else { await beginDefaultSession() }
        case 5: await changeDisplayPrevention(!sessions.effectivePreventDisplaySleep)
        case 6: await changeScreenSaverPrevention(!sessions.effectivePreventScreenSaver)
        case 7: await changeSessionLidMode(!runsWithLidClosed)
        case 8:
            let extended = await sessions.extendRemotely(minutes: 15)
            record(extended ? "快捷键：会话已延长 15 分钟。" : sessions.status)
            onUpdate?()
        case 9: openMenu?()
        case 10, 11:
            if verifiedWork { await choose(.normal) }
            sessions.endCondition = id == 10 ? .duration : .indefinite
            sessions.durationMinutes = behavior.defaultMinutes
            await sessions.start()
        default: break
        }
    }
}

/// The dictionary and the UI share the same verified paths; no script can alter authentication.
package enum ScriptControlAction: String, CaseIterable {
    case active = "session is active", remaining = "session time remaining"
    case displayAllowed = "display sleep allowed", allowDisplay = "allow display sleep", preventDisplay = "prevent display sleep"
    case saverAllowed = "screen saver allowed", allowSaver = "allow screen saver", preventSaver = "prevent screen saver"
    case closedEnabled = "closed display mode enabled", enableClosed = "enable closed display mode", disableClosed = "disable closed display mode"
    case isTrigger = "session is trigger", triggersEnabled = "triggers are enabled", enableTriggers = "enable triggers", disableTriggers = "disable triggers"
    case driveEnabled = "drive alive is enabled", enableDrive = "enable drive alive", disableDrive = "disable drive alive"
    case extend = "extend session"

    @MainActor package func perform(model: AppModel, arguments: [String: Any] = [:]) async throws -> Any {
        if self == .extend {
            guard let number = arguments["minutes"] as? NSNumber, number.doubleValue.isFinite,
                  (1...10080).contains(number.doubleValue) else { throw ModeError("延长时长须为 1–10080 分钟。") }
            guard await model.sessions.extendRemotely(minutes: number.doubleValue) else { throw ModeError(model.sessions.status) }
            model.onUpdate?(); return model.sessions.status
        }
        switch self {
        case .active: await model.refresh(); return model.verifiedWork
        case .remaining:
            guard model.verifiedWork else { return -3 }
            if let end = model.sessions.deadline { return max(0, Int(ceil(end.timeIntervalSinceNow))) }
            if model.triggerOwnedMode != nil { return -1 }
            return model.sessions.isActive && [.application, .process, .download].contains(model.sessions.endCondition) ? -2 : 0
        case .displayAllowed: return !model.sessions.effectivePreventDisplaySleep
        case .allowDisplay:
            guard !model.otherTasksRequireDisplay else { throw ModeError("其他任务仍要求屏幕保持工作。") }
            await model.changeDisplayPrevention(false)
        case .preventDisplay: await model.changeDisplayPrevention(true)
        case .saverAllowed: return !model.sessions.effectivePreventScreenSaver
        case .allowSaver:
            guard !model.otherTasksRequireScreenSaverPrevention else { throw ModeError("其他任务仍要求暂停屏保。") }
            await model.changeScreenSaverPrevention(false)
        case .preventSaver: await model.changeScreenSaverPrevention(true)
        case .closedEnabled: await model.refresh(); return model.verifiedWork && model.runsWithLidClosed
        case .enableClosed, .disableClosed:
            guard !model.busy else { throw ModeError("Orexin 正忙，请稍后重试。") }
            await model.changeSessionLidMode(self == .enableClosed)
            guard !model.error, model.pending == nil else { throw ModeError(model.message) }
        case .isTrigger: return model.verifiedWork && model.triggerOwnedMode != nil
        case .triggersEnabled: return model.triggers.enabled
        case .enableTriggers: await model.setTriggersEnabled(true)
        case .disableTriggers: await model.setTriggersEnabled(false)
        case .driveEnabled: return model.sessions.driveAlive
        case .enableDrive, .disableDrive:
            model.sessions.driveAlive = self == .enableDrive
            await model.sessions.tick(now: Date())
        case .extend: break
        }
        return model.headline
    }
}
