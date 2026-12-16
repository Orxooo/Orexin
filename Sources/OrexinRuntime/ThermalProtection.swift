// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import Foundation

package enum ThermalThreshold: String, CaseIterable, Identifiable {
    case heavy, critical
    package var id: String { rawValue }
    package var title: String { self == .heavy ? L("严重") : L("危急") }
    package var code: String { rawValue.uppercased() }
    func reached(by state: ProcessInfo.ThermalState) -> Bool {
        switch state {
        case .nominal, .fair: return false
        case .serious: return self == .heavy
        case .critical: return true
        @unknown default: return true
        }
    }
}

extension AppModel {
    package var thermalProtectionRequired: Bool {
        thermalReleaseEnabled && thermalThreshold.reached(by: thermalStateProvider())
    }

    package func sampleThermalPressure(at date: Date = Date()) {
        let reading = thermalStateProvider()
        if thermalObservedState != reading { thermalObservedState = reading }
        thermalLastSampled = date
    }

    package func setThermalThreshold(_ threshold: ThermalThreshold) async {
        guard thermalThreshold != threshold else { return }
        thermalThreshold = threshold
        preferences.set(threshold.rawValue, forKey: "orexin.thermal.threshold")
        record("温度保护阈值：" + threshold.title + " // " + threshold.code)
        onUpdate?()
        await protectFromThermalPressure()
    }

    package func setThermalReleaseEnabled(_ enabled: Bool) async {
        guard thermalReleaseEnabled != enabled else { return }
        thermalReleaseEnabled = enabled
        preferences.set(enabled, forKey: "orexin.thermal.releaseEnabled")
        record("温度保护紧急释放" + (enabled ? "已开启。" : "已关闭；已触发的释放仍会完成。"))
        onUpdate?()
        await protectFromThermalPressure()
    }

    package func setThermalAudibleAlertEnabled(_ enabled: Bool) {
        guard thermalAudibleAlertEnabled != enabled else { return }
        thermalAudibleAlertEnabled = enabled
        preferences.set(enabled, forKey: "orexin.thermal.audibleAlert")
        record("温度保护声音警报" + (enabled ? "已开启。" : "已关闭。"))
        onUpdate?()
    }

    private func announceThermalIncident(releasing: Bool) {
        let text = "温度保护触发：系统温度压力达到" + thermalSummary
            + (releasing ? "，正在释放保活并取消自动休眠；正在执行的命令继续运行。" : "；紧急释放已关闭，保活状态保持不变。")
        record(text)
        notices.post(.thermal, title: "温度保护触发", body: text)
        if notices.onArrival == nil {
            if let thermalNotificationHandler { thermalNotificationHandler(text, thermalAudibleAlertEnabled) }
            else { notificationHandler?(text) }
        }
    }

    /// Release our inhibitors; do not terminate a command or force system sleep.
    /// A failed cleanup is retried even if the next reading is cooler.
    @discardableResult package func protectFromThermalPressure() async -> Bool {
        sampleThermalPressure()
        let aboveThreshold = thermalObservedState.map { thermalThreshold.reached(by: $0) } == true
        var updated = thermalGuard
        let assessment = updated.assess(aboveThreshold: aboveThreshold, releaseEnabled: thermalReleaseEnabled)
        if updated != thermalGuard { thermalGuard = updated }
        if assessment.announceIncident { announceThermalIncident(releasing: assessment.releasing) }
        if assessment.announceRecovery {
            notices.post(.thermalRecovery, title: "温度压力已回落",
                         body: "系统温度压力已低于保护阈值。已停止的工作不会自动恢复，可按需重新开始。")
        }
        guard assessment.protect else { return false }
        stopAI()
        suppressCurrentTriggers()
        automaticSleepRevision += 1
        automation.deadline = nil
        automation.cancelJobSleep(); automation.cancelBatterySleep()
        guard !busy else { thermalCleanupPending = true; return true }
        let needsCleanup = thermalCleanupPending || keepsAwake || runsWithLidClosed
            || active == .desk || active == .background || pending != nil
            || sessions.isActive
        // Normal's authentication handoff follows successful power release.
        // Let refresh finish that handoff without repeatedly opening settings.
        if pending == .normal { sessions.manualModeChanged(); return true }
        // Failed effect releases retain their assertion IDs for the next retry.
        guard needsCleanup else { sessions.manualModeChanged(); return true }
        thermalCleanupPending = true
        await choose(.normal, automatic: true)
        guard active == .normal, !error, pending == nil else { return true }
        thermalCleanupPending = false
        message = snapshot?.sleepDisabled == true ? "温度保护已结束保活；系统防休眠仍处于开启状态。" : "温度保护已结束保活，恢复正常休眠。降温后可重新开启工作。"
        convenienceMessage = message
        record(message); onUpdate?()
        return true
    }
}

extension AppModel {
    package var thermalSummary: String {
        switch thermalStateProvider() {
        case .nominal: return "正常"
        case .fair: return "轻度压力"
        case .serious: return "严重压力"
        case .critical: return "危急压力"
        @unknown default: return "未知"
        }
    }
}
