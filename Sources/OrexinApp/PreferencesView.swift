// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import AppKit
import ServiceManagement
import OrexinKit
import OrexinRuntime

struct HardwareSecurityStatus: View {
    @ObservedObject var model: AppModel
    private var policyActive: Bool {
        if model.unlockedWorkEnabled { return model.awakeOptionsVerified && model.snapshot?.lockPolicy == .off }
        return !model.error && (model.requiresImmediateLock ? model.snapshot?.lockPolicy == .immediate : model.snapshot != nil)
    }
    private var policyState: String {
        if model.unlockedWorkEnabled { return policyActive ? "生效中" : "待启用" }
        return model.requiresImmediateLock ? model.snapshot?.lockPolicy == .immediate ? "即时保护" : "待核验" : "跟随系统"
    }
    private var policyDetail: String {
        model.unlockedWorkEnabled ? "工作会话内生效" : model.requiresImmediateLock ? "锁屏后立即要求密码" : "使用系统锁屏策略"
    }
    private var serviceState: String {
        switch model.helperStatus {
        case .enabled: model.runsWithLidClosed ? "运行中" : "已授权"
        case .requiresApproval: "等待批准"
        default: "未授权"
        }
    }
    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                Circle().fill(model.error ? TerminalStyle.warning : TerminalStyle.signal).frame(width: 5, height: 5)
                Text("HARDWARE SECURITY").font(TerminalStyle.mono(7)).tracking(0.2).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text(model.error ? "CHECK" : model.snapshot == nil ? "READING" : "MONITORING")
                    .font(TerminalStyle.mono(6)).foregroundStyle(model.error ? TerminalStyle.warning : TerminalStyle.signal)
                    .padding(.horizontal, 3).padding(.vertical, 3)
                    .background(TerminalStyle.signal.opacity(0.05))
                    .overlay(Rectangle().strokeBorder(TerminalStyle.signal.opacity(0.25)))
            }
            Rectangle().fill(TerminalStyle.accent.opacity(0.20)).frame(height: 1)
            statusRow(title: model.lockSummary, detail: policyDetail, state: policyState,
                      icon: "checkmark.shield", color: policyActive ? TerminalStyle.accent : TerminalStyle.muted)
            statusRow(title: "合盖服务", detail: "系统后台辅助服务", state: serviceState,
                      icon: "laptopcomputer", color: model.helperStatus == .enabled ? TerminalStyle.signal : TerminalStyle.amber)
        }.padding(6).background(TerminalStyle.paper)
            .overlay(Rectangle().strokeBorder(TerminalStyle.accent.opacity(0.22)))
    }
    private func statusRow(title: String, detail: String, state: String, icon: String, color: Color) -> some View {
        HStack(spacing: 5) {
            TerminalIcon(name: icon, size: 13).foregroundStyle(color).frame(width: 20, height: 22)
                .background(color.opacity(0.07))
                .overlay(Rectangle().strokeBorder(color.opacity(0.24)))
            VStack(alignment: .leading, spacing: 2) {
                Text(L(title)).font(.system(size: 9, weight: .semibold)).foregroundStyle(TerminalStyle.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(L(detail)).font(.system(size: 7)).foregroundStyle(TerminalStyle.muted).lineLimit(1).minimumScaleFactor(0.7)
            }.frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 4, height: 4)
                Text(L(state)).font(.system(size: 7, weight: .medium)).foregroundStyle(color).lineLimit(2)
            }.frame(width: 31, alignment: .trailing)
        }.padding(.horizontal, 5).padding(.vertical, 4).frame(maxWidth: .infinity).frame(height: 36)
            .background(TerminalStyle.surface.opacity(0.35))
            .overlay(Rectangle().strokeBorder(TerminalStyle.accent.opacity(0.17)))
    }
}

private enum PreferencePage: String, CaseIterable {
    case power = "工作模式", sessions = "唤醒配置", triggers = "自动触发", automation = "自动收尾", command = "任务管理", settings = "偏好设置", thermal = "温度保护", advanced = "主题外观", notices = "消息提醒", history = "运行记录", about = "关于软件"
    var icon: String {
        switch self { case .power: "sun.max"; case .sessions: "hourglass"; case .triggers: "bolt.badge.clock"; case .automation: "timer"; case .command: "terminal"; case .settings: "slider.horizontal.3"; case .thermal: "thermometer"; case .advanced: "paintbrush.pointed"; case .notices: "bell"; case .history: "clock.arrow.circlepath"; case .about: "info.circle" }
    }
    var code: String {
        switch self { case .power: "MODES"; case .sessions: "SESS"; case .triggers: "TRIG"; case .automation: "TEAR"; case .command: "TASKS"; case .settings: "CONF"; case .thermal: "TEMP"; case .advanced: "STYLE"; case .notices: "ALERTS"; case .history: "LOGS"; case .about: "ABOUT" }
    }
    var number: String { String(format: "%02d", (Self.allCases.firstIndex(of: self) ?? 0) + 1) }
    var artworkModule: ConsoleArtworkModule {
        switch self {
        case .power: .power; case .sessions: .sessions; case .triggers: .triggers
        case .automation: .automation; case .command: .command; case .settings: .settings
        case .thermal: .thermal; case .advanced: .advanced; case .notices: .notices
        case .history: .history; case .about: .about
        }
    }
    var englishTitle: String {
        switch self {
        case .power: "POWER CONTROL SYSTEM"
        case .sessions: "WAKE CONFIGURATION"
        case .triggers: "AUTO DISPATCH SYSTEM"
        case .automation: "AUTO TEARDOWN & POWER DEFENSE"
        case .command: "TASK MANAGEMENT"
        case .settings: "SYSTEM & DAEMON PREFERENCES"
        case .thermal: "THERMAL SAFEGUARD"
        case .advanced: "CONSOLE STYLE MATRIX"
        case .notices: "MESSAGES & NOTIFICATIONS"
        case .history: "SYSTEM AUDIT & EVENT LOGS"
        case .about: "ABOUT & UPDATES"
        }
    }
    var subtitle: String {
        switch self {
        case .power: "保持唤醒，合盖继续；工作结束后安心休眠。"
        case .sessions: "设置保持唤醒多久，或在应用退出、下载完成后自动结束。"
        case .triggers: "条件满足时自动开始，手动操作始终优先。"
        case .automation: "让工作按时结束，也照顾好电量。"
        case .command: "统一查看任务，独立保活，按结果收尾。"
        case .settings: "按你的习惯，安排每一次切换。"
        case .thermal: "监测系统温度压力，在过热时释放保活。"
        case .advanced: "调整主题、语言、菜单栏与声音。"
        case .notices: "更新、服务状态和保护事件，集中查看。"
        case .history: "模式切换与运行状态，都留在这里。"
        case .about: "了解 Orexin，查看更新与开源主页。"
        }
    }
}

struct PreferencesView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var hotkeys: GlobalHotKeys
    @ObservedObject var notifier: LocalNotifier
    @ObservedObject private var notices: ClientNoticeCenter
    @ObservedObject private var appearance: AppearanceController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("orexin.appearance.language") private var languageID = "zh-Hans"
    @State private var page = PreferencePage.power
    @State private var date = Date().addingTimeInterval(3600)
    @State private var teardownPreset = 60
    @State private var command = ""
    @State private var taskSection = TaskManagementSection.tasks
    @State private var directory = FileManager.default.homeDirectoryForCurrentUser.path
    @State private var shortcutDraft = ShortcutBinding.defaults
    @State private var shortcutEnabled = true
    init(model: AppModel, hotkeys: GlobalHotKeys, notifier: LocalNotifier) {
        self.model = model; self.hotkeys = hotkeys; self.notifier = notifier; self.appearance = model.appearance; self.notices = model.notices
    }

    var body: some View {
        GeometryReader { window in
        VStack(spacing: 0) {
            consoleHeader
            HStack(spacing: 0) {
            sidebar.fixedSize(horizontal: true, vertical: false)
            contentPane(width: max(0, window.size.width - 206))
        }
        }.frame(width: window.size.width, height: window.size.height, alignment: .topLeading)
        }
        // Rebuild rendered controls when the palette changes. Page and command drafts
        // remain owned by PreferencesView; power/session state remains in controllers.
        .id(appearance.theme.rawValue + "/" + languageID)
        .environment(\.locale, (AppLanguage(rawValue: languageID) ?? .simplifiedChinese).locale)
        .frame(minWidth: 860, minHeight: 630)
        .background { TerminalStyle.paper; TerminalAtmosphere() }
        .overlay(CRTLines())
        .font(WorkType.body).foregroundStyle(TerminalStyle.ink).tint(TerminalStyle.accent)
        .buttonStyle(TerminalButtonStyle()).focusEffectDisabled().preferredColorScheme(appearance.theme.colorScheme)
        .onChange(of: model.requestedTaskPage) { _, _ in page = .command; taskSection = .tasks }
        .onChange(of: model.requestedNoticePage) { _, _ in page = .notices }
        .onAppear { shortcutDraft = hotkeys.bindings; shortcutEnabled = hotkeys.enabled }
        .onReceive(NotificationCenter.default.publisher(for: .orexinOpenTemperature)) { _ in page = .thermal }
        .onReceive(NotificationCenter.default.publisher(for: .orexinOpenCommandTask)) { _ in page = .command; taskSection = .run }
        .onReceive(NotificationCenter.default.publisher(for: .orexinOpenAbout)) { _ in page = .about }
        .onReceive(NotificationCenter.default.publisher(for: .orexinOpenCorePreferences)) { _ in page = .settings }
    }

    private func contentPane(width: CGFloat) -> some View {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 18) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("\(page.number) // \(page.code) · POWER TERMINAL").font(TerminalStyle.mono(10)).tracking(0.6).foregroundStyle(TerminalStyle.accent)
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(L(page.rawValue)).font(.system(size: 27, weight: .semibold)).accessibilityAddTraits(.isHeader)
                        Text(page.englishTitle).font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.muted)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Spacer()
                    }
                    if page != .power { Text(L(page.subtitle)).font(.system(size: 12)).foregroundStyle(TerminalStyle.muted) }
                }.frame(maxWidth: .infinity, alignment: .leading)
                    if page == .settings { serviceHeaderStatus }
                    if page == .history { historyHeaderStatus }
                }.padding(.vertical, 18).padding(.horizontal, 22)
                    .overlay(alignment: .bottom) { Rectangle().fill(TerminalStyle.line.opacity(0.5)).frame(height: 1) }
                if notices.unreadCount > 0 && page != .notices {
                    HStack {
                        Text(LF("有 %d 条未读提醒", notices.unreadCount)).font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Button(L("查看消息")) { page = .notices }
                    }.padding(.horizontal, 22).padding(.vertical, 10).background(TerminalStyle.recess)
                }
                ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        Color.clear.frame(height: 0).id("page-top")
                        ZStack(alignment: .topLeading) {
                            ForEach(PreferencePage.allCases, id: \.self) { item in
                                if page == item {
                                    VStack(alignment: .leading, spacing: 16) { pageContent(item, contentWidth: width) }
                                        .environment(\.consoleArtworkModule, item.artworkModule)
                                        .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
                                        .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 20)
                                        .transition(reduceMotion ? .identity : .asymmetric(
                                            insertion: .opacity.combined(with: .offset(y: 12)),
                                            removal: .opacity.combined(with: .offset(y: -6))))
                                }
                            }
                        }.frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
                    }.frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: page)
                }.frame(width: width)
                    .defaultScrollAnchor(.topLeading)
                    .onChange(of: page) { _, _ in proxy.scrollTo("page-top", anchor: .top) }
                    .onChange(of: taskSection) { _, _ in proxy.scrollTo("page-top", anchor: .top) }
                }
            }.frame(width: width, alignment: .topLeading)
                .frame(maxHeight: .infinity, alignment: .topLeading).clipped()
    }

    @ViewBuilder private func pageContent(_ page: PreferencePage, contentWidth: CGFloat) -> some View {
        switch page {
        case .power: PowerHomeView(model: model, sessions: model.sessions) { self.page = .sessions }
        case .sessions: sessionsTab(contentWidth: contentWidth)
        case .triggers: TriggersView(controller: model.triggers)
        case .automation: AutoTeardownView(model: model, date: $date, preset: $teardownPreset, availableWidth: max(0, contentWidth - 40))
        case .command: CommandTasksView(model: model, command: $command, directory: $directory, availableWidth: max(0, contentWidth - 40), section: $taskSection)
        case .settings: settingsTab(contentWidth: contentWidth)
        case .thermal: ThermalProtectionView(model: model, availableWidth: max(0, contentWidth - 40))
        case .advanced: AdvancedView(appearance: model.appearance, notifier: notifier, availableWidth: max(0, contentWidth - 40))
        case .notices: ClientNoticesView(notices: notices, notifier: notifier, updates: model.updates, serviceNoticeSupport: model.serviceNoticeSupport)
        case .history: HistoryRecordsView(model: model, availableWidth: max(0, contentWidth - 40))
        case .about: AboutSoftwareView(updates: model.updates, availableWidth: max(0, contentWidth - 40))
        }
    }

    private var serviceHeaderStatus: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("SM_SERVICE_STATE").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                Text(model.helperStatus == .enabled ? "AUTHORIZED" : model.helperStatus == .requiresApproval ? "AWAITING APPROVAL" : "NOT REGISTERED")
                    .font(TerminalStyle.mono(10)).foregroundStyle(model.helperStatus == .enabled ? TerminalStyle.signal : TerminalStyle.amber)
            }
            Rectangle().fill(TerminalStyle.line).frame(width: 1, height: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text("POWER ASSERTION").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                Text(model.snapshot == nil ? "UNKNOWN" : model.keepsAwake ? "ENGAGED" : "RELEASED")
                    .font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.accent)
            }
        }.padding(10).background(TerminalStyle.recess).overlay(Rectangle().strokeBorder(TerminalStyle.line.opacity(0.6)))
    }

    private var historyHeaderStatus: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("RING_BUFFER_STATUS").font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.muted)
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text("\(model.history.count) / \(HistoryStore.maximumEntries)").font(TerminalStyle.mono(18))
                    Text("LOCAL").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.signal)
                        .padding(3).background(TerminalStyle.selection)
                }
            }
            TerminalIcon(name: "cpu", size: 22).foregroundStyle(TerminalStyle.accent).frame(width: 40, height: 40)
                .background(TerminalStyle.silver).accessibilityHidden(true)
        }.padding(12).background(TerminalStyle.surface).overlay(Rectangle().strokeBorder(TerminalStyle.line.opacity(0.7)))
    }

    private var consoleHeader: some View {
        HStack(spacing: 12) {
            ConsoleWindowControls()
            ApplicationBadge().frame(width: 26, height: 26)
            Text("OREXIN").font(TerminalStyle.mono(14)).tracking(1.5)
            Text("SYS // \(OrexinRelease.displayVersion)")
                .font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.accent).padding(.horizontal, 6).padding(.vertical, 3).background(TerminalStyle.silver)
            WindowDragRegion().frame(maxWidth: .infinity, maxHeight: .infinity)
            if let battery = model.battery {
                TerminalLabel("BAT: \(battery.percent)% · " + L(battery.onBattery ? "电池供电" : "已接电源"), systemImage: battery.onBattery ? "battery.75percent" : "battery.100percent.bolt")
                    .font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.signal)
            }
        }.padding(.horizontal, 18).frame(height: 50).background(TerminalStyle.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(TerminalStyle.line.opacity(0.6)).frame(height: 1) }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                Text("AVIONICS CORE").font(TerminalStyle.mono(9)).tracking(1.1).foregroundStyle(TerminalStyle.muted)
                Text("SUBSYSTEM NAVIGATION").font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.ink)
            }.padding(.horizontal, 18).padding(.top, 24).padding(.bottom, 22)
            ScrollView {
            VStack(spacing: 5) {
                ForEach(PreferencePage.allCases, id: \.self) { item in
                    Button {
                        withAnimation(reduceMotion ? nil : .smooth(duration: 0.2)) { page = item }
                    } label: {
                        HStack(spacing: 10) {
                            Text(item.number + " //").font(TerminalStyle.mono(9)).opacity(0.75)
                            Text(L(item.rawValue)).font(.system(size: 12, weight: page == item ? .semibold : .regular))
                                .lineLimit(2).minimumScaleFactor(0.85).frame(maxWidth: .infinity, alignment: .leading)
                            Spacer(minLength: 0)
                            Text(item.code).font(TerminalStyle.mono(9)).opacity(0.7)
                        }.padding(.horizontal, 12).frame(height: 37)
                            .foregroundStyle(page == item ? TerminalStyle.accent : TerminalStyle.muted)
                            .background {
                                if page == item { TerminalStyle.selection }
                            }
                            .contentShape(Rectangle())
                    }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
                        .accessibilityAddTraits(page == item ? [.isSelected] : [])
                }
            }.overlay(alignment: .topLeading) {
                Rectangle().fill(TerminalStyle.accent).frame(height: 2)
                    .offset(y: CGFloat(PreferencePage.allCases.firstIndex(of: page) ?? 0) * 42)
                    .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.8), value: page)
                    .allowsHitTesting(false)
            }.padding(.horizontal, 10)
            }.scrollIndicators(.hidden).frame(maxHeight: .infinity, alignment: .top)
            HardwareSecurityStatus(model: model).padding(10)
        }.frame(width: 206).frame(maxHeight: .infinity).background(TerminalStyle.recess)
    }

    private func sessionsTab(contentWidth: CGFloat) -> some View {
        SessionsView(model: model, controller: model.sessions, availableWidth: max(0, contentWidth - 40))
    }

    func settingsTab(contentWidth: CGFloat) -> some View {
        Group {
            Text(L("核心与授权")).font(.system(size: 19, weight: .semibold)).accessibilityAddTraits(.isHeader)
            CoreRuntimePreferencesView(model: model)
            PreferencesConsoleRack(number: "02", title: "合盖运行特权服务", code: "SMAPPSERVICE CLAMSHELL DAEMON", metadata: "DAEMON CONTROL") {
                Text(L("合盖继续运行需要启用 Orexin 自带的系统服务，并在系统设置中批准一次。"))
                    .font(.system(size: 12)).foregroundStyle(WorkStyle.muted)
                PreferencesConsoleFooter(stacked: contentWidth < 600) {
                    HStack(spacing: 8) {
                        if model.helperStatus == .enabled {
                            PreferencesServiceReadyBadge()
                        } else {
                            Button(action: model.enableHelper) {
                                PreferencesTelemetryLabel(title: model.helperStatus == .requiresApproval ? "完成授权" : "启用合盖服务",
                                    code: model.helperStatus == .requiresApproval ? "AUTHORIZE" : "DAEMON_ENABLE", icon: "checkmark.shield")
                            }.workKeyboardFocus(radius: 0).disabled(model.busy)
                        }
                        Button { SMAppService.openSystemSettingsLoginItems() } label: {
                            PreferencesTelemetryLabel(title: "打开系统设置", code: "SYS_SETTINGS", icon: "arrow.up.right.square")
                        }.workKeyboardFocus(radius: 0)
                    }
                } action: {
                    Button(role: .destructive) { Task { await model.removeHelper() } } label: {
                        PreferencesTelemetryLabel(title: "移除服务", code: "PURGE", icon: "trash")
                    }.workKeyboardFocus(radius: 0).disabled(model.busy)
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 8) {
                        Rectangle().fill(model.helperStatus == .enabled ? TerminalStyle.signal : TerminalStyle.amber).frame(width: 7, height: 7).padding(.top, 4)
                        Text(L(model.helperStatus == .enabled ? "系统已批准辅助服务；实际连接会在启动相关功能时核验。" : model.helperMessage.isEmpty ? "合盖服务尚未授权。" : model.helperMessage))
                            .font(.system(size: 11, weight: .semibold)).foregroundStyle(model.helperStatus == .enabled ? TerminalStyle.signal : TerminalStyle.amber)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    WorkNote(text: "切换回正常模式或停止核心会结束 Orexin 保活；退出界面后后台工作继续运行。")
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.recess)
                    .overlay(Rectangle().strokeBorder(TerminalStyle.line.opacity(0.45)))
            }
            PreferencesConsoleRack(number: "03", title: "锁屏与密码策略", code: "SECURITY & PRIVACY GUARDS", accent: TerminalStyle.secondary, metadata: "AUTHENTICATION POLICY") {
                WorkToggle(title: "工作时保持未锁定", detail: "熄屏或合盖返回时免输密码，工作结束后恢复即时密码保护。", isOn: Binding(get: { model.unlockedWorkEnabled }, set: { enabled in Task { await model.setUnlockedWork(enabled) } }))
                    .disabled(model.busy || (!model.unlockedWorkEnabled && model.helperStatus != .enabled))
                    .padding(12).background(TerminalStyle.recess)
                RememberAccountPasswordView(credentials: model.unlockedCredentials)
                WorkToggle(title: "要求即时密码保护", detail: "默认开启。关闭后跟随 macOS 的密码要求，可使用系统设置的延迟或不要求密码。", isOn: Binding(get: { model.requiresImmediateLock }, set: { enabled in Task { await model.setRequireImmediateLock(enabled) } }))
                    .disabled(model.busy || model.unlockedWorkEnabled).padding(12).background(TerminalStyle.recess)
                    .overlay(Rectangle().strokeBorder(TerminalStyle.line.opacity(0.45)))
                PreferencesConsoleFooter(stacked: contentWidth < 760) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        TerminalIcon(name: "info.circle", size: 13).foregroundStyle(TerminalStyle.signal)
                        Text(L(model.unlockedWorkEnabled ? "临时保持未锁定仅从即时密码策略开始；结束、退出或服务恢复后重新要求即时密码。不会解锁已经锁定的 Mac。" : "Orexin 不修改系统密码要求，也不解锁已锁定的 Mac。系统设为不要求密码时，熄屏后返回桌面也不再要求密码。"))
                            .font(WorkType.caption).foregroundStyle(WorkStyle.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } action: {
                    Button(action: model.openLockSettings) {
                        PreferencesTelemetryLabel(title: "打开锁屏设置", code: "LOCK_SETTINGS", icon: "shield")
                    }.workKeyboardFocus(radius: 0)
                }
            }
            CorePermissionPreferencesView(model: model)
            PreferencesConsoleRack(number: "05", title: "日常使用偏好", code: "CONSOLE INTERACTION", accent: TerminalStyle.muted, metadata: "LOCAL PREFERENCES") {
                WorkToggle(title: "菜单栏显示模式和倒计时", detail: "在 macOS 状态栏显示当前模式，以及剩余时长或结束时间。", isOn: Binding(get: { model.menuLabelEnabled }, set: { model.setMenuLabel($0) }))
                    .padding(12).background(TerminalStyle.recess)
                WorkToggle(title: "登录时启动 // Launch at Login", detail: "登录后启动 Orexin 菜单栏应用；是否自动开始会话由下方默认会话设置控制。", isOn: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) }))
                    .padding(12).background(TerminalStyle.recess)
                WorkToggle(title: "低电量保护", detail: LF("电池供电且电量达到 %d%% 时，留出 60 秒取消后请求休眠。", model.automation.batteryThreshold), isOn: Binding(get: { model.automation.batteryEnabled }, set: { model.setBatteryProtection(enabled: $0, threshold: model.automation.batteryThreshold) }))
                    .padding(12).background(TerminalStyle.recess)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("系统通知")).font(WorkType.controlLabel)
                        Text(L(notifier.enabled ? "通知已开启" : "接收任务结果与电量提醒")).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
                    }
                    Spacer()
                    if notifier.enabled {
                        Button { notifier.send("Orexin 测试通知：通知通道已触发。") } label: {
                            PreferencesTelemetryLabel(title: "测试通知", code: "EMIT_PING", icon: "bell")
                        }.workKeyboardFocus(radius: 0)
                    }
                    Button(L(notifier.enabled ? "通知设置…" : "开启通知…")) {
                        if notifier.enabled { notifier.showSettings() }
                        else { Task { _ = await notifier.request() } }
                    }.workKeyboardFocus(radius: 0)
                }.padding(12).background(TerminalStyle.recess)
                if !notifier.message.isEmpty { WorkNote(text: notifier.message) }
            }.toggleStyle(TerminalSwitchStyle()).controlSize(.small)
            settingsEventStream
            PreferencesAdditionalSettings {
                PreferencesConsoleRack(number: "06", title: "会话通知", code: "SESSION EVENT DELIVERY", accent: TerminalStyle.signal) {
                    Text(L("任务结果、低电量与错误提醒继续保留。"))
                        .font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
                    WorkToggle(title: "工作会话开始", isOn: $notifier.sessionStart)
                    WorkToggle(title: "工作会话结束", isOn: $notifier.sessionEnd)
                    WorkToggle(title: "自动触发开始与结束", isOn: $notifier.triggerChange)
                    WorkToggle(title: "自动清理已显示的 Orexin 通知", isOn: $notifier.autoClear)
                }
                PreferencesConsoleRack(number: "07", title: "全局快捷键", code: "GLOBAL KEY BINDINGS") {
                    WorkToggle(title: "启用快捷键", isOn: $shortcutEnabled)
                    ForEach(shortcutDraft.indices, id: \.self) { index in
                        HStack {
                            Text(L(shortcutDraft[index].title)).font(WorkType.controlLabel)
                            Spacer()
                            Toggle("启用" + shortcutDraft[index].title, isOn: $shortcutDraft[index].enabled)
                                .labelsHidden().toggleStyle(TerminalSwitchStyle()).controlSize(.small)
                            TerminalPicker("修饰键", selection: $shortcutDraft[index].modifiers, choices: GlobalHotKeys.modifiers.map { TerminalChoice($0.0, $0.1) }).labelsHidden().frame(width: 108)
                            TerminalPicker("按键", selection: $shortcutDraft[index].key, choices: GlobalHotKeys.keys.map { TerminalChoice($0.0, $0.1) }).labelsHidden().frame(width: 66)
                        }
                    }
                    HStack {
                        Text(L(hotkeys.message.isEmpty ? "模式默认使用 ⌃⌥ + 1 / 2 / 3；其他操作按需开启。" : hotkeys.message))
                            .font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
                        Spacer()
                        Button(L("保存快捷键")) { hotkeys.apply(shortcutDraft, enabled: shortcutEnabled) }.workKeyboardFocus(radius: 0)
                    }
                }
                BehaviorSettingsView(behavior: model.behavior, resetStatistics: { Task { await model.resetCoreStatistics() } })
            }
        }
    }

    private var settingsEventStream: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                TerminalIcon(name: "terminal", size: 13).foregroundStyle(TerminalStyle.accent)
                Text("DAEMON / SYSTEM EVENT STREAM").font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.muted)
                Spacer(minLength: 0)
                Text("LOCAL RECORDS").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.signal)
            }
            Rectangle().fill(TerminalStyle.line.opacity(0.5)).frame(height: 1)
            if model.history.isEmpty {
                Text(L("尚无运行记录")).font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
            }
            ForEach(model.history.prefix(4)) { entry in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("[" + entry.date.formatted(date: .omitted, time: .standard) + "]").foregroundStyle(TerminalStyle.muted)
                    Text(L(entry.text)).foregroundStyle(TerminalStyle.accent).lineLimit(3).help(L(entry.text))
                }.font(TerminalStyle.mono(9))
            }
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.recess)
            .overlay(Rectangle().strokeBorder(TerminalStyle.line.opacity(0.55)))
    }

    @ViewBuilder private func orbitalColumns<Leading: View, Trailing: View>(contentWidth: CGFloat, @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) -> some View {
        if contentWidth > 760 {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 16) { leading() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 16) { trailing() }
                    .frame(width: min(280, (contentWidth - 56) * 0.27))
            }
        } else {
            VStack(alignment: .leading, spacing: 16) { leading(); trailing() }
        }
    }

    @ViewBuilder private var feedback: some View {
        if !model.convenienceMessage.isEmpty { WorkNote(text: model.convenienceMessage) }
    }
}
