// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import AppKit
import ServiceManagement
import SwiftUI
import OrexinKit
import OrexinRuntime

/// Keep one-second invalidations inside the time-dependent controls.
struct ClockReadout<Content: View>: View {
    @ObservedObject var clock: RuntimeClock
    @ViewBuilder var content: () -> Content

    var body: some View { content() }
}

struct PowerHomeView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var sessions: SessionController
    var openSessions: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var working: Bool { model.active == .background || model.active == .desk || model.keepsAwake || model.runsWithLidClosed }
    private var statusColor: Color { model.error ? TerminalStyle.warning : model.awakeOptionsVerified ? TerminalStyle.signal : TerminalStyle.amber }
    private var idleSleep: String {
        guard model.snapshot != nil else { return "待核验" }
        if AppLanguage.selected == .english { return model.keepsAwake ? "Prevented" : "Allowed" }
        return model.keepsAwake ? "NoIdleSleep" : "None"
    }
    private var status: String {
        if model.busy { return "正在切换" }
        if model.pending != nil { return "等待设置" }
        if model.error { return "需要处理" }
        if model.snapshot == nil || model.active == nil { return "等待核验" }
        return model.verifiedWork ? (model.awakeOptionsVerified ? "唤醒选项已生效" : "正在核验唤醒选项") : "允许正常休眠"
    }
    private var endSummary: String {
        if let countdown = model.countdownText { return countdown }
        if sessions.isActive { return sessions.status }
        if model.aiReading != nil { return L("根据 AI 活动自动调整") }
        if model.triggerOwnedMode != nil { return model.triggerSummary }
        return working ? "手动结束 · 无时间限制" : "尚未开始"
    }
    var body: some View {
        VStack(spacing: 16) {
            hero
            ModeRack(model: model)
            controls
            if model.active == .normal && model.snapshot?.sleepDisabled == true {
                WorkCard(title: "系统状态") {
                    WorkNote(text: "Orexin 已停止保活；系统防休眠仍处于开启状态。")
                }
            }
            if model.pending != nil || model.error {
                WorkCard(title: "需要处理") {
                    WorkNote(text: model.message, icon: "exclamationmark.circle")
                    HStack {
                        if model.pending != nil { Button(L("打开锁屏设置"), action: model.openLockSettings).workKeyboardFocus(radius: 0) }
                        Button(L("重新检查")) { model.error = false; Task { await model.refresh() } }.workKeyboardFocus(radius: 0)
                    }
                }
            }
            OrbitalEventFeed(entries: model.history)
        }.buttonStyle(TerminalButtonStyle()).focusEffectDisabled()
    }
    private var systemUptime: String {
        let seconds = Int(ProcessInfo.processInfo.systemUptime)
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds / 60) % 60, seconds % 60)
    }
    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { heroMetadata; Spacer(minLength: 16); heroActions }
                VStack(alignment: .leading, spacing: 12) { heroMetadata; heroActions }
            }
            Rectangle().fill(TerminalStyle.line.opacity(0.6)).frame(height: 1)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 20) {
                    heroReadout.frame(minWidth: 610)
                    OrbitalMoon(phase: model.active?.rawValue ?? "unknown").frame(width: 220, height: 205)
                }
                heroReadout
            }
            if model.helperStatus != .enabled && !model.helperMessage.isEmpty {
                WorkNote(text: model.helperMessage)
            }
        }.padding(18).background(TerminalStyle.recess, in: PanelShape()).overlay(CRTLines()).terminalSurface()
    }
    private var heroReadout: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                Text(L(model.aiReading != nil ? "AI 模式" : model.active == .background || model.active == .desk ? "唤醒模式运行中" : model.active?.title ?? "等待核验"))
                    .font(TerminalStyle.display(TerminalStyle.isEnglishGlass ? 27 : 32)).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                HStack(spacing: 7) {
                    TerminalSignal(color: statusColor)
                    Text(L(status)).font(.system(size: TerminalStyle.isEnglishGlass ? 11 : 10, weight: .semibold)).foregroundStyle(statusColor).fixedSize(horizontal: true, vertical: false)
                }.padding(6).background(TerminalStyle.surface, in: PanelShape())
                if model.busy { ProgressView().controlSize(.small) }
            }
            if let reading = model.aiReading {
                Text(reading.summary).font(.system(size: 12)).foregroundStyle(TerminalStyle.muted).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                OrbitalReadout(label: "THERMAL // 温度压力", value: model.thermalSummary, color: model.thermalProtectionRequired ? TerminalStyle.warning : TerminalStyle.signal)
                OrbitalReadout(label: "ASSERTION // 系统断言", value: idleSleep)
                ClockReadout(clock: model.clock) {
                    OrbitalReadout(label: "UPTIME // 系统运行", value: systemUptime, color: TerminalStyle.signal)
                }
            }
            termination
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private var heroMetadata: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !TerminalStyle.isGlass { Text(L("SESSION STATUS // 实时会话状态")).font(TerminalStyle.mono(10)).tracking(0.8).foregroundStyle(TerminalStyle.muted)
            }
            HStack(spacing: 6) {
                TerminalIcon(name: "checkmark.shield", size: 13)
                Text(L(model.helperStatus == .enabled ? "合盖服务已授权" : "合盖服务尚未授权")).font(.system(size: TerminalStyle.isEnglishGlass ? 12 : 10))
            }.foregroundStyle(model.helperStatus == .enabled ? TerminalStyle.signal : TerminalStyle.amber)
        }
    }
    private var heroActions: some View {
        HStack(spacing: 10) {
            if model.helperStatus == .enabled {
                Button(L("重新核验")) { Task { await model.refresh() } }.disabled(model.busy)
            } else {
                Button(L(model.helperStatus == .requiresApproval ? "完成授权" : "启用合盖服务"), action: model.enableHelper).disabled(model.busy)
            }
            Button(role: .destructive) { Task { await model.requestQuit() } } label: {
                TerminalLabel("退出 Orexin", systemImage: "power")
            }.disabled(model.busy)
        }.workKeyboardFocus(radius: 0).fixedSize(horizontal: true, vertical: false)
    }
    private var termination: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                terminationSummary.frame(minWidth: 140)
                HStack(spacing: 10) { terminationButtons }.fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 10) {
                terminationSummary
                terminationActions
            }
        }.padding(12).background(TerminalStyle.surface, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.6)))
            .padding(.top, 16)
    }
    private var terminationSummary: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                Text(L("结束条件 // TERMINATION")).font(TerminalStyle.mono(TerminalStyle.isEnglishGlass ? 11 : 9)).foregroundStyle(TerminalStyle.muted)
                ClockReadout(clock: model.clock) {
                    let text = L(endSummary)
                    Text(text).font(.system(size: 11)).lineLimit(2).help(text)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            if sessions.deadline != nil {
                Button(L("+15 分钟")) { Task { _ = await sessions.extendRemotely(minutes: 15); model.onUpdate?() } }
                    .workKeyboardFocus(radius: 0).disabled(!model.verifiedWork)
            }
        }
    }
    private var terminationActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { terminationButtons }.fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 10) { terminationButtons }
        }
    }
    @ViewBuilder private var terminationButtons: some View {
        Button(action: openSessions) { terminationLabel("设置结束条件") }.workKeyboardFocus(radius: 0)
        Button { Task { await model.sleepDisplayNow() } } label: { terminationLabel("立即熄屏", icon: "display") }
            .workKeyboardFocus(radius: 0).help(L("只关闭显示器，唤醒后继续原屏幕策略"))
            .disabled(model.busy || !model.verifiedWork || sessions.isStarting || model.otherTasksRequireDisplay)
        Button { Task { await model.choose(.normal, sleep: true) } } label: { terminationLabel("立即休眠", icon: "power") }
            .buttonStyle(TerminalButtonStyle(prominent: true)).workKeyboardFocus(radius: 0)
            .disabled(model.busy || sessions.isStarting)
    }
    private func terminationLabel(_ title: String, icon: String? = nil) -> some View {
        HStack(spacing: 7) {
            if let icon { TerminalIcon(name: icon, size: 16) }
            Text(L(title)).lineLimit(1).minimumScaleFactor(0.7)
        }.frame(width: 102, height: 36)
    }
    private var controls: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L(TerminalStyle.isEnglishGlass ? "唤醒选项" : TerminalStyle.isGlass ? "唤醒配置" : "CONTROL MATRIX // 策略调控")).font(TerminalStyle.isEnglishGlass ? .headline : TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.muted).padding(.top, 16).padding(.bottom, 12)
            PowerAssertionRows(model: model, sessions: sessions).padding(.bottom, 16)
        }.padding(.horizontal, 18).background(TerminalStyle.surface, in: PanelShape())
    }
}

/// Both window surfaces use the same labels, state, actions and feedback.
struct PowerAssertionRows: View {
    @ObservedObject var model: AppModel
    @ObservedObject var sessions: SessionController
    @ObservedObject private var screen: WorkScreenPolicy
    var compact = false
    init(model: AppModel, sessions: SessionController, compact: Bool = false) {
        self.model = model; self.sessions = sessions; self.screen = model.workScreen; self.compact = compact
    }
    private var controlsDisabled: Bool { model.busy || model.snapshot == nil || model.pending != nil }
    var body: some View {
        VStack(spacing: compact ? 6 : 8) {
            TerminalPowerToggle(title: "保持唤醒", icon: "sun.max", code: "KEEP_AWAKE",
                                isOn: Binding(get: { model.keepsAwake }, set: { value in Task { await model.setKeepsAwake(value) } }), compact: compact)
                .disabled(controlsDisabled)
            TerminalPowerToggle(title: "合盖继续运行", icon: "laptopcomputer", code: "CLAMSHELL",
                                isOn: Binding(get: { model.clamshellOptionEnabled }, set: { value in Task { await model.setClamshellOption(value) } }), compact: compact)
                .disabled(controlsDisabled || model.helperStatus != .enabled)
            ForEach(WorkScreenBehavior.choices(for: model.active ?? .desk)) { behavior in
                TerminalPowerToggle(title: behavior.title, detail: model.allowsScreenChoice(behavior) ? nil : "其他任务仍要求屏幕保持工作。", icon: behavior.icon, code: behavior.code,
                                    isOn: Binding(get: { screen.behavior(for: model.active ?? .desk) == behavior }, set: { enabled in
                    let fallback: WorkScreenBehavior = behavior == .systemIdle
                        ? .normalBrightness : .systemIdle
                    Task { await model.setWorkScreenBehavior(enabled ? behavior : fallback) }
                }), compact: compact)
                    .disabled(controlsDisabled || !model.verifiedWork || sessions.isStarting || !model.allowsScreenChoice(behavior))
            }
            if screen.status.hasPrefix("屏幕策略未核验：") {
                Text(L(screen.status)).font(.system(size: 10)).foregroundStyle(TerminalStyle.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(9)
            }
            if model.active == .desk || model.active == .background {
                TerminalPowerToggle(title: "Esc / 亮度键恢复",
                                    icon: "keyboard", code: "RESTORE_BRIGHTNESS", isOn: $screen.restoreDesktopBrightnessOnKey, compact: compact)
                if screen.dimExitNeedsInputAccess {
                    Button(L("跨应用恢复需要输入监控权限")) {
                        NotificationCenter.default.post(name: .orexinOpenCorePreferences, object: nil)
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
                    }.font(.system(size: 10)).padding(.vertical, 4)
                }
            }
            TerminalPowerToggle(title: "防止闲时屏保", detail: model.otherTasksRequireScreenSaverPrevention ? "其他任务仍要求暂停屏保。" : "开启时也会保持显示器唤醒；锁定后暂停。",
                                icon: "sparkles", code: "PREVENT_SAVER",
                                isOn: Binding(get: { sessions.effectivePreventScreenSaver }, set: { value in Task { await model.changeScreenSaverPrevention(value) } }), compact: compact)
                .disabled(controlsDisabled || model.screenEffectsControlledByOtherTasks || (model.otherTasksRequireScreenSaverPrevention && sessions.effectivePreventScreenSaver))
            TerminalPowerToggle(title: "工作时保持未锁定", detail: "支持在偏好设置中启用自动授权；结束后恢复即时密码保护。",
                                icon: "lock.open", code: "KEEP_UNLOCKED",
                                isOn: Binding(get: { model.unlockedWorkEnabled }, set: { value in Task { await model.setUnlockedWork(value) } }), compact: compact)
                .disabled(controlsDisabled || (!model.unlockedWorkEnabled && model.helperStatus != .enabled))
            if model.otherTasksRequireDisplay {
                Text(L("其他任务需要屏幕，暂不能立即熄屏。"))
                    .font(.system(size: 10)).foregroundStyle(TerminalStyle.muted)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
            }
            if compact {
                HStack {
                    Spacer(minLength: 8)
                    Button(L("立即熄屏")) { Task { await model.sleepDisplayNow() } }
                        .workKeyboardFocus(radius: 0)
                        .help(L("只关闭显示器，唤醒后继续原屏幕策略"))
                        .disabled(controlsDisabled || !model.verifiedWork || sessions.isStarting || model.otherTasksRequireDisplay)
                }.padding(.top, 8)
            }
        }
    }
}

struct TerminalPowerToggle: View {
    let title: String
    var detail: String? = nil
    let icon: String
    let code: String
    @Binding var isOn: Bool
    var compact = false
    var body: some View {
        HStack(spacing: 12) {
            TerminalIcon(name: icon, size: 21).foregroundStyle(TerminalStyle.accent).frame(width: 32, height: 32)
                .background(TerminalStyle.recess, in: PanelShape()).overlay(PanelShape().strokeBorder(TerminalStyle.line))
            VStack(alignment: .leading, spacing: 5) {
                if TerminalStyle.isGlass { heading } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { heading; codeBadge }
                    VStack(alignment: .leading, spacing: 4) { heading; codeBadge }
                }
                }
                if let detail {
                    Text(L(detail)).font(.system(size: 10)).foregroundStyle(TerminalStyle.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 10)
            Toggle(L(title), isOn: $isOn).labelsHidden().toggleStyle(TerminalSwitchStyle())
        }.frame(minHeight: compact ? 40 : 46)
            .padding(.vertical, compact ? 8 : 12).padding(.horizontal, 12)
            .background(isOn ? TerminalStyle.selection.opacity(0.25) : TerminalStyle.recess.opacity(0.5), in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.45)))
            .overlay(alignment: .leading) { if !TerminalStyle.isGlass { Rectangle().fill(isOn ? TerminalStyle.accent : TerminalStyle.line).frame(width: 2) } }
    }
    private var heading: some View {
        Text(L(title)).font(.system(size: compact ? 12 : 13, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
    }
    private var codeBadge: some View {
        Text(code).font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.signal)
            .padding(.horizontal, 5).padding(.vertical, 3).background(TerminalStyle.silver.opacity(0.65), in: PanelShape())
    }
}

private extension AgentReading {
    var summary: String {
        guard available else { return L("暂时无法读取进程") }
        guard !running.isEmpty else { return L("正在等待 AI 启动") }
        let idle = running.filter { !working.contains($0) }
        return [working.isEmpty ? nil : L("工作中") + " · " + working.joined(separator: ", "),
                idle.isEmpty ? nil : L("已识别") + " · " + idle.joined(separator: ", ")]
            .compactMap { $0 }.joined(separator: "    /    ")
    }
}

struct ModeRack: View {
    @ObservedObject var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var configuring = false
    @State private var names = ""
    @State private var scanning = false

    private func openAISettings() {
        names = model.customAgents.joined(separator: ", ")
        configuring = true
    }

    @ViewBuilder private var customizeAIButton: some View {
        if TerminalStyle.isGlass {
            Button(action: openAISettings) {
                HStack(spacing: 7) {
                    TerminalIcon(name: "gearshape", size: 16)
                    Text(L("自定义 AI"))
                }
            }
            .buttonStyle(TerminalButtonStyle(width: 112))
            .workKeyboardFocus(radius: 11)
            .padding(.trailing, 10).padding(.bottom, 9)
        } else {
            Button(action: openAISettings) {
                HStack(spacing: 5) {
                    TerminalIcon(name: "sliders", size: 13)
                    Text(L("自定义 AI")).font(.system(size: 11))
                }.foregroundStyle(TerminalStyle.accent).padding(12).padding(.bottom, 7)
            }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
        }
    }

    private func glassMode(ai: Bool, mode: WorkMode, selected: Bool) -> some View {
        HStack(spacing: 10) {
            TerminalIcon(name: ai ? "cpu" : mode == .normal ? "moon.zzz" : "sun.max", size: 22)
                .font(.title2).foregroundStyle(Color.accentColor)
            Text(ai ? L("AI 模式") : mode.title).font(.headline)
            Spacer(minLength: 0)
            if ai && scanning { ProgressView().controlSize(.small) }
        }.padding(16)
            .frame(maxWidth: .infinity, minHeight: model.sessions.isActive || model.sessions.isStarting ? 114 : 88, alignment: .topLeading)
            .overlay(alignment: .bottomLeading) {
                if ai && (model.sessions.isActive || model.sessions.isStarting) {
                    Text(L("请先结束当前会话。")).font(.caption2).padding(.horizontal, 12).padding(.bottom, 49)
                }
            }
            .background {
                let shape = RoundedRectangle(cornerRadius: 18)
                if #available(macOS 26, *) {
                    shape.fill(.clear).glassEffect(.regular.tint(selected ? Color.accentColor.opacity(0.22) : nil).interactive(), in: shape)
                } else {
                    shape.fill(selected ? TerminalStyle.selection : TerminalStyle.surface)
                }
            }
            .glassSelection(selected, radius: 18)
    }
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ForEach(0..<3, id: \.self) { index in
                let ai = index == 2
                let mode = index == 0 ? model.preferredAwakeMode : WorkMode.normal
                let selected = ai ? model.aiReading != nil : model.aiReading == nil && model.pending == nil && !model.error &&
                    (index == 1 ? model.active == .normal : model.active == .desk || model.active == .background)
                Button {
                    model.quitWhenReady = false
                    if ai {
                        scanning = true
                        Task { await model.selectAI(); scanning = false }
                    } else { Task { await model.selectWorkPreset(mode) } }
                } label: {
                    if TerminalStyle.isGlass {
                        glassMode(ai: ai, mode: mode, selected: selected)
                    } else {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("RACK \(String(format: "%02d", index + 1))").font(TerminalStyle.mono(9))
                            Spacer()
                            Rectangle().fill(selected ? TerminalStyle.signal : TerminalStyle.muted.opacity(0.5)).frame(width: 5, height: 5)
                        }.foregroundStyle(selected ? TerminalStyle.accent : TerminalStyle.muted)
                        HStack(spacing: 9) {
                            TerminalIcon(name: ai ? "cpu" : mode == .normal ? "moon.zzz" : "sun.max", size: 22).foregroundStyle(selected ? TerminalStyle.accent : TerminalStyle.muted)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(ai ? L("AI 模式") : mode.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(TerminalStyle.ink)
                                Text(ai ? "MODE 03 // AI" : mode == .normal ? "MODE 02 // NORMAL" : "MODE 01 // AWAKE")
                                    .font(TerminalStyle.mono(8)).foregroundStyle(selected ? TerminalStyle.accent : TerminalStyle.muted)
                            }
                        }
                        if ai && (model.sessions.isActive || model.sessions.isStarting) {
                            Text(L("请先结束当前会话。")).font(.system(size: 10)).foregroundStyle(TerminalStyle.muted)
                        }
                        Text(ai && scanning ? "SCANNING..." : selected ? "CURRENT ACTIVE" : "SELECT MODE").font(TerminalStyle.mono(9)).foregroundStyle(selected ? TerminalStyle.signal : TerminalStyle.muted)
                    }.frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading).padding(13)
                        .background(selected ? TerminalStyle.surface : TerminalStyle.recess)
                        .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.65)))
                        .overlay(alignment: .top) { Rectangle().fill(selected ? TerminalStyle.accent : TerminalStyle.line).frame(height: 2) }
                    }
                }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
                    .disabled(model.busy || scanning || (ai && (model.pending != nil || model.sessions.isActive || model.sessions.isStarting)))
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                    .overlay(alignment: .bottomTrailing) {
                        if ai { customizeAIButton }
                    }
            }
        }.animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.active)
        .terminalPopup(isPresented: $configuring, width: 480, centered: TerminalStyle.isGlass) {
            VStack(alignment: .leading, spacing: 14) {
                Text(L("AI 模式")).font(TerminalStyle.display(19))
                Text("Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp").font(TerminalStyle.mono(12))
                Text(L("根据进程和会话文件活动判断。交互任务静默 2 分钟后释放保活。"))
                Text(L("自定义进程或脚本运行期间持续保活。多个名称用逗号分隔。"))
                TextField("my-agent, worker.py", text: $names)
                    .textFieldStyle(TerminalTextFieldStyle(height: 36))
                    .workKeyboardFocus(radius: 11)
                if AppModel.parsedAgents(names) == nil {
                    Text(L("请输入独立的进程或脚本名称，避免路径和通用解释器。")).foregroundStyle(TerminalStyle.warning)
                }
                HStack {
                    Spacer()
                    Button(L("取消")) { configuring = false }
                    Button(L("保存")) {
                        guard let items = AppModel.parsedAgents(names) else { return }
                        configuring = false
                        model.customAgents = items
                        if model.aiReading != nil { Task { await model.selectAI(items) } }
                    }.buttonStyle(TerminalButtonStyle(prominent: TerminalStyle.isGlass))
                        .disabled(AppModel.parsedAgents(names) == nil)
                }
            }.font(.system(size: 13)).foregroundStyle(TerminalStyle.ink).padding(22)
                .background(TerminalStyle.surface, in: PanelShape(22))
                .overlay(PanelShape(22).strokeBorder(TerminalStyle.line).allowsHitTesting(false))
                .buttonStyle(TerminalButtonStyle())
        }
    }
}
