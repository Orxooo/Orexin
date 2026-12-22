// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import Foundation
import Combine
import AppKit

@MainActor package final class BehaviorPreferences: ObservableObject {
    @Published package var startAtLaunch: Bool { didSet { save() } }
    @Published package var startAfterWake: Bool { didSet { save() } }
    @Published package var defaultIndefinite: Bool { didSet { save() } }
    @Published package var defaultMinutes: Double { didSet { save() } }
    @Published package var reminderEnabled: Bool { didSet { save() } }
    @Published package var reminderMinutes: Double { didSet { save() } }
    @Published package var lidToneEnabled: Bool { didSet { save() } }
    @Published package var lidToneRepeat: Bool { didSet { save() } }
    @Published package var lidToneSeconds: Double { didSet { save() } }
    @Published package var lidToneVolume: Double { didSet { save() } }
    @Published package var statisticsEnabled: Bool { didSet { previousSample = nil; save() } }
    @Published package private(set) var awakeSeconds: Double
    @Published package private(set) var lidSeconds: Double
    @Published package private(set) var activations: Int
    private let preferences: UserDefaults
    private var previousSample: Date?
    private var previouslyWorking = false
    private var previouslyClosed = false
    private var lastReminder: Date?
    private var lastTone: Date?
    private var lastSave: Date?
    enum Action: Equatable { case reminder, lidTone }

    init(preferences: UserDefaults) {
        self.preferences = preferences
        startAtLaunch = preferences.bool(forKey: "orexin.behavior.startAtLaunch")
        startAfterWake = preferences.bool(forKey: "orexin.behavior.startAfterWake")
        defaultIndefinite = preferences.object(forKey: "orexin.behavior.defaultIndefinite") as? Bool ?? true
        defaultMinutes = preferences.object(forKey: "orexin.behavior.defaultMinutes") as? Double ?? 60
        reminderEnabled = preferences.bool(forKey: "orexin.behavior.reminderEnabled")
        reminderMinutes = preferences.object(forKey: "orexin.behavior.reminderMinutes") as? Double ?? 60
        lidToneEnabled = preferences.bool(forKey: "orexin.behavior.lidToneEnabled")
        lidToneRepeat = preferences.bool(forKey: "orexin.behavior.lidToneRepeat")
        lidToneSeconds = preferences.object(forKey: "orexin.behavior.lidToneSeconds") as? Double ?? 60
        lidToneVolume = preferences.object(forKey: "orexin.behavior.lidToneVolume") as? Double ?? 0.5
        statisticsEnabled = preferences.bool(forKey: "orexin.behavior.statisticsEnabled")
        awakeSeconds = max(0, preferences.double(forKey: "orexin.statistics.awakeSeconds"))
        lidSeconds = max(0, preferences.double(forKey: "orexin.statistics.lidSeconds"))
        activations = max(0, preferences.integer(forKey: "orexin.statistics.activations"))
    }
    func sample(working: Bool, closed: Bool, docked: Bool, now: Date) -> [Action] {
        var actions: [Action] = []
        if statisticsEnabled {
            if working && !previouslyWorking { activations += 1 }
            if working, previouslyWorking, let previousSample {
                let delta = now.timeIntervalSince(previousSample)
                // Do not count suspension, a clock correction, or unobserved gaps as verified work.
                if delta >= 0 && delta <= 15 { awakeSeconds += delta; if closed && previouslyClosed { lidSeconds += delta } }
            }
            previousSample = now
            if lastSave == nil || now.timeIntervalSince(lastSave!) >= 60 || working != previouslyWorking { saveStatistics(); lastSave = now }
        }
        if working && reminderEnabled && reminderMinutes.isFinite && (1...10080).contains(reminderMinutes) {
            if let lastReminder, now.timeIntervalSince(lastReminder) >= reminderMinutes * 60 { actions.append(.reminder); self.lastReminder = now }
            else if lastReminder == nil { lastReminder = now }
        } else { lastReminder = nil }
        if working && closed && !docked && lidToneEnabled {
            let interval = lidToneSeconds.isFinite ? min(max(lidToneSeconds, 5), 86400) : 60
            if lastTone == nil || (lidToneRepeat && now.timeIntervalSince(lastTone!) >= interval) { actions.append(.lidTone); lastTone = now }
        } else { lastTone = nil }
        previouslyWorking = working; previouslyClosed = closed
        return actions
    }
    func reloadConfiguration() {
        let source = BehaviorPreferences(preferences: preferences)
        if startAtLaunch != source.startAtLaunch { startAtLaunch = source.startAtLaunch }
        if startAfterWake != source.startAfterWake { startAfterWake = source.startAfterWake }
        if defaultIndefinite != source.defaultIndefinite { defaultIndefinite = source.defaultIndefinite }
        if defaultMinutes != source.defaultMinutes { defaultMinutes = source.defaultMinutes }
        if reminderEnabled != source.reminderEnabled { reminderEnabled = source.reminderEnabled }
        if reminderMinutes != source.reminderMinutes { reminderMinutes = source.reminderMinutes }
        if lidToneEnabled != source.lidToneEnabled { lidToneEnabled = source.lidToneEnabled }
        if lidToneRepeat != source.lidToneRepeat { lidToneRepeat = source.lidToneRepeat }
        if lidToneSeconds != source.lidToneSeconds { lidToneSeconds = source.lidToneSeconds }
        if lidToneVolume != source.lidToneVolume { lidToneVolume = source.lidToneVolume }
        if statisticsEnabled != source.statisticsEnabled { statisticsEnabled = source.statisticsEnabled }
    }
    func observeStatistics(_ value: CoreStatisticsSnapshot) {
        if awakeSeconds != value.awakeSeconds { awakeSeconds = value.awakeSeconds }
        if lidSeconds != value.lidSeconds { lidSeconds = value.lidSeconds }
        if activations != value.activations { activations = value.activations }
    }
    func saveStatistics() {
        preferences.set(awakeSeconds, forKey: "orexin.statistics.awakeSeconds"); preferences.set(lidSeconds, forKey: "orexin.statistics.lidSeconds")
        preferences.set(activations, forKey: "orexin.statistics.activations")
    }
    func resetStatistics() {
        awakeSeconds = 0; lidSeconds = 0; activations = 0; previousSample = nil; saveStatistics()
    }
    private func save() {
        for (key, value) in [("startAtLaunch", startAtLaunch), ("startAfterWake", startAfterWake), ("defaultIndefinite", defaultIndefinite), ("reminderEnabled", reminderEnabled), ("lidToneEnabled", lidToneEnabled), ("lidToneRepeat", lidToneRepeat), ("statisticsEnabled", statisticsEnabled)] { preferences.set(value, forKey: "orexin.behavior." + key) }
        for (key, value) in [("defaultMinutes", defaultMinutes), ("reminderMinutes", reminderMinutes), ("lidToneSeconds", lidToneSeconds), ("lidToneVolume", lidToneVolume)] { preferences.set(value, forKey: "orexin.behavior." + key) }
        if !statisticsEnabled { saveStatistics() }
    }
}

extension AppModel {
    package func beginDefaultSession() async {
        guard !busy, !sessions.isStarting, !sessions.isActive, !verifiedWork else { return }
        sessions.endCondition = behavior.defaultIndefinite ? .indefinite : .duration
        sessions.durationMinutes = behavior.defaultMinutes
        await sessions.start()
    }
    func tickBehavior(now: Date) {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), count: UInt32 = 0
        let hasExternal = CGGetOnlineDisplayList(16, &ids, &count) == .success && ids.prefix(Int(count)).contains { CGDisplayIsBuiltin($0) == 0 }
        let docked = battery?.onBattery == false && hasExternal
        for action in behavior.sample(working: verifiedWork, closed: runsWithLidClosed && display.lidClosed == true, docked: docked, now: now) {
            switch action {
            case .reminder: record("工作会话仍在运行：" + headline, notify: true)
            case .lidTone: appearance.playLidTone(volume: behavior.lidToneVolume)
            }
        }
    }
}
