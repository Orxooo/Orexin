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
    private var serviceState: String {
        switch model.helperStatus {
        case .enabled: model.runsWithLidClosed ? "运行中" : "已授权"
        case .requiresApproval: "等待批准"
        default: "未授权"
        }
    }
    var body: some View {
        if TerminalStyle.isGlass {
            Grid(alignment: .leading, horizontalSpacing: 7, verticalSpacing: 10) {
                glassStatusRow("checkmark.shield", model.lockSummary, policyState)
                glassStatusRow("laptopcomputer", "合盖服务", serviceState)
            }.font(.caption).padding(.horizontal, 6).padding(.vertical, 5)
        } else { consoleStatus }
    }
    private func glassStatusRow(_ icon: String, _ title: String, _ state: String) -> some View {
        GridRow {
            TerminalIcon(name: icon, size: 15).frame(width: 18)
            Text(L(title)).frame(maxWidth: .infinity, alignment: .leading)
            Text(L(state)).foregroundStyle(.secondary).gridColumnAlignment(.trailing)
        }
    }

    private var consoleStatus: some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                Circle().fill(model.error ? TerminalStyle.warning : TerminalStyle.signal).frame(width: 5, height: 5)
                Text("HARDWARE SECURITY").font(TerminalStyle.mono(7)).tracking(0.2).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text(model.error ? "CHECK" : model.snapshot == nil ? "READING" : "MONITORING")
                    .font(TerminalStyle.mono(6)).foregroundStyle(model.error ? TerminalStyle.warning : TerminalStyle.signal)
                    .padding(.horizontal, 3).padding(.vertical, 3)
                    .background(TerminalStyle.signal.opacity(0.05))
                    .overlay(PanelShape().strokeBorder(TerminalStyle.signal.opacity(0.25)))
            }
            Rectangle().fill(TerminalStyle.accent.opacity(0.20)).frame(height: 1)
            statusRow(title: model.lockSummary, state: policyState,
                      icon: "checkmark.shield", color: policyActive ? TerminalStyle.accent : TerminalStyle.muted)
            statusRow(title: "合盖服务", state: serviceState,
                      icon: "laptopcomputer", color: model.helperStatus == .enabled ? TerminalStyle.signal : TerminalStyle.amber)
        }.padding(6).background(TerminalStyle.paper)
            .overlay(PanelShape().strokeBorder(TerminalStyle.accent.opacity(0.22)))
    }
    private func statusRow(title: String, state: String, icon: String, color: Color) -> some View {
        HStack(spacing: 5) {
            TerminalIcon(name: icon, size: 13).foregroundStyle(color).frame(width: 20, height: 22)
                .background(color.opacity(0.07))
                .overlay(PanelShape().strokeBorder(color.opacity(0.24)))
            VStack(alignment: .leading, spacing: 2) {
                Text(L(title)).font(.system(size: 9, weight: .semibold)).foregroundStyle(TerminalStyle.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }.frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 4, height: 4)
                Text(L(state)).font(.system(size: 7, weight: .medium)).foregroundStyle(color).lineLimit(2)
            }.frame(width: 31, alignment: .trailing)
        }.padding(.horizontal, 5).padding(.vertical, 4).frame(maxWidth: .infinity).frame(height: 36)
            .background(TerminalStyle.surface.opacity(0.35), in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.accent.opacity(0.17)))
    }
}

private enum PreferencePage: String, CaseIterable {
    case power = "工作模式", sessions = "唤醒配置", triggers = "自动触发", automation = "自动收尾", command = "任务管理", settings = "偏好设置", thermal = "温度保护", advanced = "主题外观", notices = "消息提醒", history = "运行记录", about = "关于软件"
    var icon: String {
        switch self { case .power: "sun.max"; case .sessions: "hourglass"; case .triggers: "bolt.badge.clock"; case .automation: "timer"; case .command: "terminal"; case .settings: "slider.horizontal.3"; case .thermal: "thermometer"; case .advanced: "paintbrush.pointed"; case .notices: "bell"; case .history: "clock.arrow.circlepath"; case .about: "info.circle" }
    }
    var code: String {
        switch self { case .power: "MODES"; case .sessions: "SESS"; case .triggers: "TRIG"; case .automation: "TEAR"; case .command: "TASKS"; case .settings: "CONF"; case .thermal: "TEMP"; case .advanced: "STYLE"; case .notices: "ALERTS"; case .history: "LOGS"; case .about: "ABOUT & UPDATES" }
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
    @Namespace private var navigationHighlight
    private let pageInset: CGFloat = 20
    private var englishGlass: Bool { appearance.theme == .glass && languageID == AppLanguage.english.rawValue }
    private var sidebarWidth: CGFloat { englishGlass ? 218 : 206 }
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
            if appearance.theme != .glass { consoleHeader }
            HStack(spacing: 0) {
            if appearance.theme == .glass { glassSidebar } else { sidebar.fixedSize(horizontal: true, vertical: false) }
            contentPane(width: max(0, window.size.width - sidebarWidth))
                .environment(\.editorWindowHeight, window.size.height)
        }
        }.frame(width: window.size.width, height: window.size.height, alignment: .topLeading)
        }
        // Rebuild rendered controls when the palette changes. Page and command drafts
        // remain owned by PreferencesView; power/session state remains in controllers.
        .id(appearance.theme.rawValue + "/" + languageID)
        .environment(\.locale, (AppLanguage(rawValue: languageID) ?? .simplifiedChinese).locale)
        .frame(minWidth: 860, minHeight: 630)
        .background {
            if appearance.theme == .glass { GlassCanvas() }
            else { TerminalStyle.paper; TerminalAtmosphere() }
        }
        .overlay { if appearance.theme != .glass { CRTLines() } }
        .clipShape(RoundedRectangle(cornerRadius: appearance.theme == .glass ? 24 : 0))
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

    private var glassSidebar: some View {
        VStack(spacing: 12) {
            HStack {
                ConsoleWindowControls()
                WindowDragRegion().frame(maxWidth: .infinity)
            }.frame(height: 26).padding(.horizontal, 12)
            HStack(spacing: 9) {
                ApplicationBadge().frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Orexin").font(.headline)
                    Text(OrexinRelease.displayVersion).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }.padding(.horizontal, 8)
            ScrollView {
                VStack(spacing: 3) {
                    ForEach(PreferencePage.allCases, id: \.self) { item in
                        Button { page = item } label: {
                            HStack(spacing: 10) {
                                TerminalIcon(name: item.icon, size: 16).frame(width: 18).foregroundStyle(Color.accentColor)
                                Text(L(item.rawValue)).font(.system(size: 13, weight: page == item ? .semibold : .regular))
                                    .lineLimit(2).minimumScaleFactor(0.8)
                                Spacer(minLength: 0)
                                if item == .notices && notices.unreadCount > 0 {
                                    Text(String(notices.unreadCount)).font(.caption).foregroundStyle(.secondary)
                                }
                            }.padding(.horizontal, 10).frame(minHeight: 34)
                                .background {
                                    if page == item {
                                        RoundedRectangle(cornerRadius: 10).fill(TerminalStyle.selection)
                                            .matchedGeometryEffect(id: "page", in: navigationHighlight)
                                    }
                                }
                                .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: page)
                                .contentShape(Rectangle())
                        }.buttonStyle(TerminalPlainButtonStyle())
                            .accessibilityAddTraits(page == item ? [.isSelected] : [])
                    }
                }
            }.scrollIndicators(.hidden)
            Divider()
            HardwareSecurityStatus(model: model)
        }.padding(10).frame(width: sidebarWidth - 20).background { WorkGlassBackground(radius: 20) }.padding(10)
    }

    private func contentPane(width: CGFloat) -> some View {
        let glass = appearance.theme == .glass
        return VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 18) {
                VStack(alignment: .leading, spacing: 7) {
                    if appearance.theme != .glass {
                    Text("\(page.number) // \(page.code) · POWER TERMINAL").font(TerminalStyle.mono(10)).tracking(0.6).foregroundStyle(TerminalStyle.accent)
                    }
                    HStack(alignment: glass ? .center : .firstTextBaseline, spacing: 12) {
                        Text(L(page.rawValue)).font(.system(size: 27, weight: .semibold)).accessibilityAddTraits(.isHeader)
                        if appearance.theme == .glass {
                            WindowDragRegion().frame(maxWidth: .infinity).frame(height: 32)
                            if let battery = model.battery {
                                TerminalLabel("\(battery.percent)%", systemImage: battery.onBattery ? "battery.75percent" : "battery.100percent.bolt")
                                    .font(.callout).foregroundStyle(.secondary)
                            }
                        } else {
                        Text(page.englishTitle).font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.muted)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Spacer()
                        }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                    if page == .settings { serviceHeaderStatus }
                    if page == .history { historyHeaderStatus }
                }.padding(.vertical, 18).padding(.horizontal, glass ? pageInset : 22)
                    .frame(width: width)
                    .overlay(alignment: .bottom) {
                        if !glass { Rectangle().fill(TerminalStyle.line.opacity(0.5)).frame(height: 1) }
                    }
                if notices.unreadCount > 0 && page != .notices {
                    HStack {
                        Text(languageID == AppLanguage.english.rawValue && notices.unreadCount == 1 ? "1 unread alert" : LF("有 %d 条未读提醒", notices.unreadCount)).font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Button(L("查看消息")) { page = .notices }
                    }.padding(.horizontal, glass ? 18 : 22).padding(.vertical, 10)
                        .background(TerminalStyle.recess, in: PanelShape())
                        .padding(.horizontal, glass ? pageInset : 0)
                        .frame(width: width)
                }
                ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        Color.clear.frame(height: 0).id("page-top")
                        VStack(alignment: .leading, spacing: 16) {
                            pageContent(page, contentWidth: width)
                        }
                        .environment(\.consoleArtworkModule, page.artworkModule)
                        .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
                        .padding(.horizontal, pageInset).padding(.top, 18).padding(.bottom, 20)
                    }.frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                }.modifier(GlassScrollIndicator()).frame(width: width)
                    .defaultScrollAnchor(.topLeading)
                    .onChange(of: taskSection) { _, _ in proxy.scrollTo("page-top", anchor: .top) }
                }
                .id(page)
                .transition(reduceMotion ? .identity : .asymmetric(
                    insertion: .opacity.combined(with: .offset(y: 12)),
                    removal: .opacity.combined(with: .offset(y: -6))))
            }.frame(width: width, alignment: .topLeading)
                .frame(maxHeight: .infinity, alignment: .topLeading).clipped()
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: page)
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
                Text(englishGlass ? "Lid helper" : "SM_SERVICE_STATE").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                Text(englishGlass ? (model.helperStatus == .enabled ? "Authorized" : model.helperStatus == .requiresApproval ? "Pending" : "Off") : (model.helperStatus == .enabled ? "AUTHORIZED" : model.helperStatus == .requiresApproval ? "AWAITING APPROVAL" : "NOT REGISTERED"))
                    .font(TerminalStyle.mono(10)).foregroundStyle(model.helperStatus == .enabled ? TerminalStyle.signal : TerminalStyle.amber)
            }
            Rectangle().fill(TerminalStyle.line).frame(width: 1, height: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(englishGlass ? "Sleep prevention" : "POWER ASSERTION").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                Text(englishGlass ? (model.snapshot == nil ? "Unknown" : model.keepsAwake ? "On" : "Off") : (model.snapshot == nil ? "UNKNOWN" : model.keepsAwake ? "ENGAGED" : "RELEASED"))
                    .font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.accent)
            }
        }.padding(10).background(TerminalStyle.recess, in: PanelShape()).overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.6)))
    }

    private var historyHeaderStatus: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text(englishGlass ? "Local events" : "RING_BUFFER_STATUS").font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.muted)
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text("\(model.history.count) / \(HistoryStore.totalCapacity)").font(TerminalStyle.mono(18))
                    if !englishGlass {
                        Text("LOCAL").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.signal)
                            .padding(3).background(TerminalStyle.selection, in: PanelShape())
                    }
                }
            }
            TerminalIcon(name: "cpu", size: 22).foregroundStyle(TerminalStyle.accent).frame(width: 40, height: 40)
                .background(TerminalStyle.silver, in: PanelShape()).accessibilityHidden(true)
        }.padding(12).background(TerminalStyle.surface, in: PanelShape()).overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.7)))
    }

    private var consoleHeader: some View {
        HStack(spacing: 12) {
            ConsoleWindowControls()
            ApplicationBadge().frame(width: 26, height: 26)
            Text("OREXIN").font(TerminalStyle.mono(14)).tracking(1.5)
            Text("SYS // \(OrexinRelease.displayVersion)")
                .font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.accent).padding(.horizontal, 6).padding(.vertical, 3).background(TerminalStyle.silver, in: PanelShape())
            WindowDragRegion().frame(maxWidth: .infinity, maxHeight: .infinity)
            if let battery = model.battery {
                TerminalLabel("BAT: \(battery.percent)% · " + L(battery.onBattery ? "电池供电" : "已接电源"), systemImage: battery.onBattery ? "battery.75percent" : "battery.100percent.bolt")
                    .font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.signal)
            }
        }.padding(.horizontal, 18).frame(height: 50).background(TerminalStyle.surface, in: PanelShape())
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
        }.frame(width: 206).frame(maxHeight: .infinity).background(TerminalStyle.recess, in: PanelShape())
    }

    private func sessionsTab(contentWidth: CGFloat) -> some View {
        SessionsView(model: model, controller: model.sessions, availableWidth: max(0, contentWidth - 40))
    }

    func settingsTab(contentWidth: CGFloat) -> some View {
        Group {
            Text(L("核心与授权")).font(.system(size: 19, weight: .semibold)).accessibilityAddTraits(.isHeader)
            CoreRuntimePreferencesView(model: model)
            PreferencesConsoleRack(number: "02", title: "合盖运行特权服务", code: "SMAPPSERVICE CLAMSHELL DAEMON", metadata: "DAEMON CONTROL") {
                if model.helperStatus != .enabled {
                    Text(L("合盖继续运行需要启用 Orexin 自带的系统服务，并在系统设置中批准一次。"))
                        .font(.system(size: 12)).foregroundStyle(WorkStyle.muted)
                }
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
                if !model.helperMessage.isEmpty {
                    WorkNote(text: model.helperMessage)
                }
            }
            PreferencesConsoleRack(number: "03", title: "锁屏与密码策略", code: "SECURITY & PRIVACY GUARDS", accent: TerminalStyle.secondary, metadata: "AUTHENTICATION POLICY") {
                WorkToggle(title: "工作时保持未锁定", detail: "熄屏或合盖返回时免输密码，工作结束后恢复即时密码保护。", isOn: Binding(get: { model.unlockedWorkEnabled }, set: { enabled in Task { await model.setUnlockedWork(enabled) } }))
                    .disabled(model.busy || (!model.unlockedWorkEnabled && model.helperStatus != .enabled))
                    .padding(12).background(TerminalStyle.recess, in: PanelShape())
                RememberAccountPasswordView(credentials: model.unlockedCredentials)
                WorkToggle(title: "要求即时密码保护", detail: "默认开启。关闭后跟随 macOS 的密码要求，可使用系统设置的延迟或不要求密码。", isOn: Binding(get: { model.requiresImmediateLock }, set: { enabled in Task { await model.setRequireImmediateLock(enabled) } }))
                    .disabled(model.busy || model.unlockedWorkEnabled).padding(12).background(TerminalStyle.recess, in: PanelShape())
                    .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.45)))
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
                WorkToggle(title: "菜单栏显示模式和倒计时", isOn: Binding(get: { model.menuLabelEnabled }, set: { model.setMenuLabel($0) }))
                    .padding(12).background(TerminalStyle.recess, in: PanelShape())
                WorkToggle(title: "登录时启动 // Launch at Login", isOn: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) }))
                    .padding(12).background(TerminalStyle.recess, in: PanelShape())
                WorkToggle(title: "低电量保护", detail: LF("电池供电且电量达到 %d%% 时，留出 60 秒取消后请求休眠。", model.automation.batteryThreshold), isOn: Binding(get: { model.automation.batteryEnabled }, set: { model.setBatteryProtection(enabled: $0, threshold: model.automation.batteryThreshold) }))
                    .padding(12).background(TerminalStyle.recess, in: PanelShape())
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
                }.padding(12).background(TerminalStyle.recess, in: PanelShape())
                if !notifier.message.isEmpty { WorkNote(text: notifier.message) }
            }.toggleStyle(TerminalSwitchStyle()).controlSize(.small)
            settingsEventStream
            PreferencesAdditionalSettings {
                PreferencesConsoleRack(number: "06", title: "会话通知", code: "SESSION EVENT DELIVERY", accent: TerminalStyle.signal) {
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
                        if !hotkeys.message.isEmpty {
                            Text(L(hotkeys.message)).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
                        }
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
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.recess, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.55)))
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
