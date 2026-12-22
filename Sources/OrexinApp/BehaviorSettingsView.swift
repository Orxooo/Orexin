// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import OrexinRuntime

struct BehaviorSettingsView: View {
    @ObservedObject var behavior: BehaviorPreferences
    var resetStatistics: () -> Void = {}
    @State private var resetPrompt = false
    @State private var glassResetPrompt = false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            WorkCard(title: "默认会话") {
                WorkToggle(title: "默认无限期", isOn: $behavior.defaultIndefinite).padding(12).background(TerminalStyle.recess, in: PanelShape())
                if !behavior.defaultIndefinite { numberRow("默认时长", value: $behavior.defaultMinutes, range: 1...10080, suffix: "分钟") }
                WorkToggle(title: "应用启动后开始新会话", isOn: $behavior.startAtLaunch).padding(12).background(TerminalStyle.recess, in: PanelShape())
                WorkToggle(title: "系统唤醒后开始新会话", isOn: $behavior.startAfterWake).padding(12).background(TerminalStyle.recess, in: PanelShape())
            }
            WorkCard(title: "运行提醒") {
                WorkToggle(title: "定期提醒会话仍在运行", isOn: $behavior.reminderEnabled).padding(12).background(TerminalStyle.recess, in: PanelShape())
                if behavior.reminderEnabled { numberRow("提醒间隔", value: $behavior.reminderMinutes, range: 1...10080, suffix: "分钟") }
                WorkToggle(title: "合盖工作提示音", isOn: $behavior.lidToneEnabled).padding(12).background(TerminalStyle.recess, in: PanelShape())
                if behavior.lidToneEnabled {
                    WorkToggle(title: "重复提示音", isOn: $behavior.lidToneRepeat).padding(12).background(TerminalStyle.recess, in: PanelShape())
                    if behavior.lidToneRepeat { numberRow("声音间隔", value: $behavior.lidToneSeconds, range: 5...86400, suffix: "秒") }
                    HStack { Text(L("提示音音量")).font(WorkType.controlLabel); Spacer(); TerminalSlider("提示音音量", value: $behavior.lidToneVolume, in: 0...1).frame(width: 176, height: 36) }.padding(12).background(TerminalStyle.recess, in: PanelShape())
                }
            }
            WorkCard(title: "本机统计", subtitle: "仅记录 Orexin 已核验的运行时长，不上传。") {
                WorkToggle(title: "记录工作统计", isOn: $behavior.statisticsEnabled).padding(12).background(TerminalStyle.recess, in: PanelShape())
                HStack(spacing: 16) {
                    Text(LF("工作 %d 分钟 · 合盖 %d 分钟 · %d 次启动", Int(behavior.awakeSeconds / 60), Int(behavior.lidSeconds / 60), behavior.activations))
                        .font(WorkType.body).monospacedDigit().foregroundStyle(WorkStyle.muted)
                    Spacer(minLength: 0)
                    Button(L("清零统计")) {
                        if TerminalStyle.isGlass { glassResetPrompt = true }
                        else { resetPrompt = true }
                    }.workKeyboardFocus(radius: 0)
                }.padding(12).background(TerminalStyle.recess, in: PanelShape())
            }
        }.sheet(isPresented: $glassResetPrompt) {
            VStack(spacing: 20) {
                Text(L("清零本机工作统计？")).font(.headline)
                HStack {
                    Button(L("取消")) { glassResetPrompt = false }.keyboardShortcut(.cancelAction)
                    Button(L("清零统计"), role: .destructive) {
                        glassResetPrompt = false
                        resetStatistics()
                    }
                }
            }.padding(24).buttonStyle(TerminalButtonStyle())
        }.confirmationDialog("清零本机工作统计？", isPresented: $resetPrompt) {
            Button(L("清零统计"), role: .destructive) { resetStatistics() }
            Button(L("取消"), role: .cancel) {}
        }
    }
    private func numberRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String) -> some View {
        HStack(spacing: 10) {
            Text(L(title)).font(WorkType.controlLabel)
            Spacer(minLength: 0)
            Text(value.wrappedValue.formatted() + " " + L(suffix)).font(WorkType.body).monospacedDigit()
            TerminalStepper(title, value: value, in: range).labelsHidden()
        }.frame(minHeight: 36).padding(12).background(TerminalStyle.recess, in: PanelShape())
    }
}
