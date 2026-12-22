// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import AppKit
import UniformTypeIdentifiers
import OrexinKit
import OrexinRuntime

extension EnvironmentValues {
    @Entry var editorWindowHeight: CGFloat = 780
}

struct TriggersView: View {
    @Environment(\.editorWindowHeight) private var editorWindowHeight
    @ObservedObject var controller: TriggerController
    @State private var editing: TriggerRule?
    @State private var diagnostics = TriggerSnapshot()
    @State private var refreshing = false
    @State private var showingMore = false
    @State private var expandedRules: Set<UUID> = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let ruleColumns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
    private let primaryKinds: Set<TriggerKind> = [.acConnected, .batteryCharging, .batteryAbove, .cpuAbove, .ciscoVPN, .audioOutput, .headphones]

    init(controller: TriggerController, showingMore: Bool = false) {
        self.controller = controller
        _showingMore = State(initialValue: showingMore)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            masterBus.terminalPopup(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } }), width: 650, centered: TerminalStyle.isGlass) {
                if let rule = editing {
                    TriggerRuleEditor(rule: rule, controller: controller) { editing = nil }
                        .environment(\.editorWindowHeight, editorWindowHeight).id(rule.id)
                }
            }
            HStack {
                Text(L("REG BAY // 规则机架")).font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.muted)
                Spacer()
                Text(TerminalStyle.isEnglishGlass ? (controller.rules.isEmpty ? "Templates" : String(controller.rules.count)) :
                    (controller.rules.isEmpty ? "DRAFT TEMPLATES · " + L("尚未配置规则") : "\(controller.rules.count) CONFIGURED PROFILES"))
                    .font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.muted)
            }
            ViewThatFits(in: .horizontal) {
                LazyVGrid(columns: ruleColumns, alignment: .leading, spacing: 14) { ruleCards }.frame(minWidth: 760)
                VStack(alignment: .leading, spacing: 14) { ruleCards }
            }
            telemetry
        }.buttonStyle(TerminalButtonStyle()).focusEffectDisabled()
            .task { await refreshTelemetry() }
            .onReceive(NotificationCenter.default.publisher(for: NativeTriggerObservations.permissionChanged)) { _ in
                Task { await refreshTelemetry() }
            }
            .onChange(of: showingMore) { _, expanded in
                if expanded { Task { await refreshTelemetry() } }
            }
    }

    @ViewBuilder private var ruleCards: some View {
        if controller.rules.isEmpty {
            ForEach(Array(RuleTemplate.allCases.enumerated()), id: \.element) { index, template in
                templateCard(template, number: index + 1)
            }
        } else {
            ForEach(Array(controller.rules.enumerated()), id: \.element.id) { index, rule in
                ruleCard(rule, number: index + 1)
            }
        }
    }

    private var masterBus: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 18) { masterSummary; masterActions }.frame(minWidth: 760)
            VStack(alignment: .leading, spacing: 16) {
                masterSummary
                masterActions.frame(maxWidth: .infinity, alignment: .trailing)
            }
        }.padding(16).modifier(TriggerRackSurface(active: controller.enabled))
    }
    private var masterSummary: some View {
        HStack(alignment: .center, spacing: 14) {
            TerminalIcon(name: "bolt.fill", size: 25).foregroundStyle(TerminalStyle.accent)
                .frame(width: 42, height: 48).background(TerminalStyle.recess, in: PanelShape())
                .overlay(PanelShape().strokeBorder(TerminalStyle.line))
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(L("启用自动触发")).font(.system(size: 17, weight: .semibold)).accessibilityAddTraits(.isHeader)
                    Text(TerminalStyle.isEnglishGlass ? (controller.enabled ? "On" : "Off") : (controller.enabled ? "BUS::ARMED" : "BUS::PAUSED")).font(TerminalStyle.mono(9))
                        .foregroundStyle(controller.enabled ? TerminalStyle.signal : TerminalStyle.muted)
                        .padding(.horizontal, 5).padding(.vertical, 3).background(TerminalStyle.recess, in: PanelShape())
                }
                Text(LF("%d 条启用 · %d 条暂停", controller.rules.filter(\.enabled).count, controller.rules.filter { !$0.enabled }.count))
                    .font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.signal)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private var masterActions: some View {
        HStack(alignment: .center, spacing: 14) {
            HStack(spacing: 12) {
                if !TerminalStyle.isEnglishGlass { Text("MASTER_BUS").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted) }
                Toggle(L("启用自动触发"), isOn: $controller.enabled).labelsHidden().toggleStyle(TerminalSwitchStyle())
            }.padding(.horizontal, 12).frame(height: 36).background(TerminalStyle.recess, in: PanelShape())
                .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.7)))
            Button { editing = TriggerRule() } label: {
                TerminalLabel("新建规则", systemImage: "plus")
            }.workKeyboardFocus(radius: 0)
        }.fixedSize(horizontal: true, vertical: false)
    }

    private func ruleCard(_ rule: TriggerRule, number: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            cardHeading(name: rule.name, icon: icon(for: rule.allConditions.first?.kind), number: number,
                        identifier: "RULE_ID :: " + String(rule.id.uuidString.prefix(8)),
                        status: ruleStatus(rule), color: ruleStatusColor(rule))
            ruleDefinition(rule)
            ruleControls(rule)
            ruleObservations(rule)
        }.padding(14).modifier(TriggerRackSurface(active: rule.enabled && controller.enabled))
    }

    private func ruleDefinition(_ rule: TriggerRule) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            rackRow("COND // 条件", rule.effectiveExpression.summary)
            rackRow("ACTION // 执行", L("唤醒模式") + " · " + L(rule.mode == .background ? "合盖继续运行" : "合盖后允许休眠"), color: TerminalStyle.accent)
            rackRow("LID // 合盖策略", rule.mode == .background ? "允许合盖继续运行" : "合盖后允许休眠", color: TerminalStyle.signal)
            rackRow("PRIORITY // 优先级", "\(rule.priority) · 持续 \(rule.sustainedMatchSeconds.formatted()) 秒 · 冷却 \(rule.cooldownSeconds.formatted()) 秒")
            rackRow("FALLBACK // 收尾", "条件解除后恢复正常模式")
        }.padding(10).background(TerminalStyle.recess, in: PanelShape())
    }

    private func ruleControls(_ rule: TriggerRule) -> some View {
        HStack(spacing: 7) {
            Text(displayBehavior(rule)).font(.system(size: 9)).foregroundStyle(TerminalStyle.muted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button { editing = rule } label: { TerminalIcon(name: "slider.horizontal.3", size: 16).frame(minHeight: 36) }
                .buttonStyle(TerminalButtonStyle(width: 36)).workKeyboardFocus(radius: 0).accessibilityLabel(LF("编辑 %@", rule.name))
            Button(role: .destructive) { controller.remove(rule.id) } label: { TerminalIcon(name: "trash", size: 14).frame(minHeight: 36) }
                .buttonStyle(TerminalButtonStyle(width: 36)).workKeyboardFocus(radius: 0).accessibilityLabel(LF("删除 %@", rule.name))
            Toggle(rule.name, isOn: Binding(get: { rule.enabled }, set: { controller.setEnabled(rule.id, $0) }))
                .labelsHidden().toggleStyle(TerminalSwitchStyle())
        }.padding(.top, 8).overlay(alignment: .top) { Rectangle().fill(TerminalStyle.line.opacity(0.5)).frame(height: 1) }
    }

    private func ruleObservations(_ rule: TriggerRule) -> some View {
        let expanded = expandedRules.contains(rule.id)
        return VStack(alignment: .leading, spacing: 10) {
            disclosureEntry("条件观测与判定", expanded: expanded) {
                if expanded { expandedRules.remove(rule.id) } else { expandedRules.insert(rule.id) }
            }
            if expanded {
                if let evaluation = controller.evaluationReport?.rules.first(where: { $0.id == rule.id }) {
                    Text(L(evaluation.state.title) + " · " + L(evaluation.detail)).font(.system(size: 11)).foregroundStyle(TerminalStyle.accent)
                }
                ForEach(rule.allConditions) { condition in
                    Text(observationText(condition))
                        .font(.system(size: 10)).foregroundStyle(TerminalStyle.muted).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                }
            }
        }.font(.system(size: 10)).foregroundStyle(TerminalStyle.muted)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: expanded)
    }

    private func observationText(_ condition: TriggerCondition) -> String {
        let title = conditionTitle(condition)
        guard let reading = controller.observations[condition.id] else {
            return title + ": " + L("尚未观测")
        }
        let state = L(stateTitle(reading.state))
        let detail = L(reading.detail)
        return "\(title): \(state) · \(detail)"
    }

    private func templateCard(_ template: RuleTemplate, number: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            cardHeading(name: template.title, icon: icon(for: template.kind), number: number,
                        identifier: "DRAFT TEMPLATE // 未保存", status: "OFF · 未配置", color: TerminalStyle.muted)
            VStack(alignment: .leading, spacing: 8) {
                rackRow("COND // 条件", template.condition)
                rackRow("ACTION // 执行", "启动唤醒模式并设置合盖行为")
                rackRow("LID // 合盖策略", "跟随所选工作模式")
                rackRow("FALLBACK // 收尾", "条件解除后恢复正常模式")
            }.padding(10).background(TerminalStyle.recess, in: PanelShape())
            HStack {
                Text(L("未配置 · 不会自动执行")).font(.system(size: 9)).foregroundStyle(TerminalStyle.muted)
                Spacer(minLength: 0)
                Button(L("配置模板")) { editing = template.draft() }.font(.system(size: 10)).workKeyboardFocus(radius: 0)
                Toggle(L("模板尚未启用"), isOn: .constant(false)).labelsHidden().toggleStyle(TerminalSwitchStyle()).disabled(true)
            }.padding(.top, 8).overlay(alignment: .top) { Rectangle().fill(TerminalStyle.line.opacity(0.5)).frame(height: 1) }
        }.padding(14).modifier(TriggerRackSurface(active: false))
    }

    private func cardHeading(name: String, icon: String, number: Int, identifier: String, status: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 9) {
            TerminalIcon(name: icon, size: 19).foregroundStyle(TerminalStyle.accent).frame(width: 28, height: 31)
                .background(TerminalStyle.recess, in: PanelShape()).overlay(PanelShape().strokeBorder(TerminalStyle.line))
            VStack(alignment: .leading, spacing: 5) {
                Text(L(name)).font(.system(size: 13, weight: .semibold))
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(L(identifier)).font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6) {
                if !TerminalStyle.isEnglishGlass { Text(String(format: "RACK_%02d", number)).font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.accent) }
                Text(L(status)).font(.system(size: 9)).foregroundStyle(color).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 6).padding(.vertical, 4).background(TerminalStyle.recess, in: PanelShape())
                    .overlay(PanelShape().strokeBorder(color.opacity(0.45)))
            }
        }.frame(minHeight: 42, alignment: .top)
    }

    private func rackRow(_ label: String, _ value: String, color: Color = TerminalStyle.ink) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(L(label)).font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted).frame(width: 96, alignment: .leading)
            Text(L(value)).font(.system(size: 10)).foregroundStyle(color).frame(maxWidth: .infinity, alignment: .trailing)
                .lineLimit(3).help(L(value))
        }.frame(minHeight: 20, alignment: .top)
    }

    private var telemetry: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(L("当前观测")).font(.system(size: 16, weight: .semibold)).accessibilityAddTraits(.isHeader)
                        Text("HARDWARE TELEMETRY").font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.accent)
                    }
                    Text(L("只读诊断不会切换模式；CPU 首次采样不可判定，再次刷新后显示采样间使用率。"))
                        .font(.system(size: 10)).foregroundStyle(TerminalStyle.muted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button { Task { await refreshTelemetry(refreshRules: true) } } label: { TerminalLabel("刷新观测", systemImage: "arrow.clockwise") }
                    .workKeyboardFocus(radius: 0).disabled(refreshing)
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 10) { telemetryCards }.frame(minWidth: 700)
                LazyVGrid(columns: ruleColumns, alignment: .leading, spacing: 10) { telemetryCards }
            }
            if let date = diagnostics.observedAt {
                Text("OBSERVED // " + date.formatted(date: .omitted, time: .standard)).font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
            }
            WorkNote(text: "VPN 条件只检测 macOS 网络设置中名称含 Cisco、AnyConnect 或 Secure Client 的服务。客户端没有向系统公开连接状态时显示未知，规则不会匹配。耳机条件读取内置输出标识；USB 或蓝牙耳机请使用指定音频输出规则。")
                .padding(10).background(TerminalStyle.recess, in: PanelShape())
            disclosureEntry("更多观测与权限", expanded: showingMore) { showingMore.toggle() }
            if showingMore {
                additionalObservations.transition(reduceMotion ? .identity : .opacity.combined(with: .offset(y: -6)))
            }
        }.padding(16).modifier(TriggerRackSurface(active: false))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: showingMore)
    }

    @ViewBuilder private var telemetryCards: some View {
        telemetryCard("电源输入 // POWER", icon: "bolt.fill", value: diagnostics.acConnected.map { $0 ? "已连接电源" : "电池供电" } ?? "未知",
                      detail: diagnostics.batteryPercent.map { LF("电池剩余 %d%%", $0) } ?? diagnostics.unavailable[.acConnected] ?? "系统未提供电池读数",
                      indicator: diagnostics.batteryPercent.map { Double($0) / 100 }, available: diagnostics.acConnected != nil)
        telemetryCard("CPU 采样 // LOAD", icon: "cpu", value: diagnostics.cpuPercent.map { String(format: "%.1f%%", $0) } ?? "待采样",
                      detail: diagnostics.cpuPercent == nil ? diagnostics.unavailable[.cpuAbove] ?? "需要两次有效采样" : "两次采样间的实际使用率",
                      indicator: diagnostics.cpuPercent.map { $0 / 100 }, available: diagnostics.cpuPercent != nil)
        telemetryCard("VPN 状态 // TUNNEL", icon: "key", value: diagnostics.ciscoVPN.map { $0 ? "已连接" : "未连接" } ?? "未知",
                      detail: diagnostics.unavailable[.ciscoVPN] ?? "系统 Cisco VPN 服务状态", available: diagnostics.ciscoVPN != nil)
        telemetryCard("音频输出 // SINK", icon: "headphones", value: diagnostics.audioOutput?.name ?? "未知",
                      detail: diagnostics.audioOutput.map { "UID: " + $0.id } ?? diagnostics.unavailable[.audioOutput] ?? "系统未提供当前输出",
                      available: diagnostics.audioOutput != nil)
    }

    private func telemetryCard(_ title: String, icon: String, value: String, detail: String, indicator: Double? = nil, available: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                TerminalIcon(name: icon, size: 12)
                Text(L(title)).font(TerminalStyle.mono(8))
                Spacer(minLength: 0)
                Circle().fill(available ? TerminalStyle.signal : TerminalStyle.amber).frame(width: 4, height: 4)
            }.foregroundStyle(TerminalStyle.muted)
            Text(L(value)).font(.system(size: 17, weight: .semibold, design: .monospaced)).lineLimit(2)
                .minimumScaleFactor(0.75).foregroundStyle(available ? TerminalStyle.ink : TerminalStyle.muted)
            Text(L(detail)).font(.system(size: 9)).foregroundStyle(TerminalStyle.muted).lineLimit(3).help(detail).textSelection(.enabled)
            Spacer(minLength: 0)
            if let indicator, indicator.isFinite {
                GeometryReader { geometry in
                    Rectangle().fill(TerminalStyle.recess)
                        .overlay(alignment: .leading) { Rectangle().fill(TerminalStyle.signal).frame(width: geometry.size.width * min(1, max(0, indicator))) }
                }.frame(height: 3).accessibilityHidden(true)
            }
        }.frame(maxWidth: .infinity, alignment: .leading).frame(height: 124).padding(12)
            .background(TerminalStyle.recess, in: PanelShape()).overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.7)))
    }

    private var additionalObservations: some View {
        VStack(alignment: .leading, spacing: 12) {
            rackRow("DISPLAY", diagnostics.externalDisplay.map { $0 ? "已连接外接显示器" : "无外接显示器" } ?? "未知")
            rackRow("MIRROR", diagnostics.displayMirroring.map { $0 ? "正在镜像" : "未镜像" } ?? "未知")
            rackRow("WI-FI", diagnostics.wifiSSID ?? diagnostics.unavailable[.wifiSSID] ?? "未知")
            rackRow("IP", diagnostics.ipAddresses.map { $0.sorted().joined(separator: "、") } ?? "未知")
            rackRow("DNS", diagnostics.dnsServers.map { $0.sorted().joined(separator: "、") } ?? "未知")
            rackRow("USB", describe(diagnostics.usbDevices))
            rackRow("BLUETOOTH", describe(diagnostics.bluetoothDevices))
            rackRow("APPS", describe(diagnostics.runningAppChoices))
            rackRow("FRONTMOST", diagnostics.frontmostApp ?? "未知")
            rackRow("PROCESSES", describe(diagnostics.processes))
            rackRow("VOLUMES", describe(diagnostics.mountedVolumes))
            rackRow("IDLE", diagnostics.idleSeconds.map { LF("%.0f 秒", $0) } ?? "未知")
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 14) { permissionPanels }.frame(minWidth: 680)
                VStack(alignment: .leading, spacing: 14) { permissionPanels }
            }.padding(.top, 4)
        }
    }
    @ViewBuilder private var permissionPanels: some View {
        permissionRow(kind: .wifiSSID, title: "Wi-Fi 网络名称", explanation: diagnostics.unavailable[.wifiSSID] ?? (controller.permissionState(for: .wifiSSID) == .authorized ? "定位权限已授权，可读取 Wi-Fi 网络名称。" : "macOS 需要定位权限才会提供网络名称。拒绝或未授权时不会匹配。"))
        permissionRow(kind: .bluetoothDevice, title: "蓝牙设备", explanation: diagnostics.unavailable[.bluetoothDevice] ?? (controller.permissionState(for: .bluetoothDevice) == .authorized ? "蓝牙权限已授权，可读取已连接设备。" : "仅读取已配对且当前连接的设备。需要蓝牙权限。"))
    }
    private func disclosureEntry(_ title: String, expanded: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                TerminalIcon(name: "chevron.down", size: 13).foregroundStyle(TerminalStyle.accent)
                    .rotationEffect(.degrees(expanded ? 180 : 0))
                Text(L(title)).font(.system(size: 12, weight: .semibold))
                Spacer(minLength: 12)
                Text(L(expanded ? "收起" : "展开")).font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.accent)
            }.padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 46)
                .background(expanded ? TerminalStyle.selection.opacity(0.5) : TerminalStyle.recess, in: PanelShape())
                .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.7)))
                .contentShape(Rectangle())
        }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
            .accessibilityLabel(L(title)).accessibilityValue(L(expanded ? "已展开" : "已折叠"))
    }

    private func refreshTelemetry(refreshRules: Bool = false) async {
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        if refreshRules { await controller.refreshDiagnostics() }
        let kinds = showingMore ? Set(TriggerKind.allCases) : primaryKinds
        diagnostics = await controller.preview(kinds: kinds)
    }

    private func describe(_ devices: [TriggerDevice]?) -> String {
        guard let devices else { return "未知" }
        return devices.isEmpty ? "未发现设备或应用" : devices.map { $0.name + " [" + $0.id + "]" }.joined(separator: "、")
    }
    private func icon(for kind: TriggerKind?) -> String {
        switch kind {
        case .weeklySchedule: return "clock"
        case .acConnected, .acDisconnected, .batteryCharging, .batteryAbove: return "bolt.fill"
        case .wifiSSID, .ipAddress, .dnsServer: return "wifi"
        case .appRunning, .appFrontmost, .processRunning: return "terminal"
        default: return "bolt.badge.clock"
        }
    }
    private func ruleStatus(_ rule: TriggerRule) -> String {
        if !rule.enabled { return "PAUSED · 已暂停" }
        if !controller.enabled { return "BUS PAUSED" }
        return controller.evaluationReport?.rules.first(where: { $0.id == rule.id })?.state.title ?? "等待观测"
    }
    private func ruleStatusColor(_ rule: TriggerRule) -> Color {
        guard rule.enabled, controller.enabled else { return TerminalStyle.muted }
        switch controller.evaluationReport?.rules.first(where: { $0.id == rule.id })?.state {
        case .matched: return TerminalStyle.signal
        case .unknown, .sustaining, .coolingDown: return TerminalStyle.amber
        default: return TerminalStyle.muted
        }
    }
    private func stateTitle(_ state: TriggerMatchState) -> String {
        switch state { case .matched: return "满足"; case .unmatched: return "未满足"; case .unknown: return "未知" }
    }
    private func displayBehavior(_ rule: TriggerRule) -> String {
        let display = rule.preventDisplaySleep.map { $0 ? "保持亮屏" : "允许熄屏" } ?? "显示器跟随全局"
        let saver = rule.preventScreenSaver.map { $0 ? "暂停屏保" : "允许屏保" } ?? "屏保跟随全局"
        return L(display) + " · " + L(saver)
    }
    private func conditionTitle(_ condition: TriggerCondition) -> String {
        if condition.kind == .weeklySchedule { return condition.kind.title + ": " + (condition.schedule?.summary ?? L("尚未设置")) }
        if condition.kind == .externalDisplay && !condition.ignoreBuiltInDisplay { return L("连接显示器（包括内建）") }
        if condition.kind == .processRunning { return condition.kind.title + "：" + URL(fileURLWithPath: condition.value).lastPathComponent }
        guard condition.kind.requiresValue else { return condition.kind.title }
        if (condition.kind == .appRunning || condition.kind == .appFrontmost),
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: condition.value) {
            return condition.kind.title + "：" + FileManager.default.displayName(atPath: url.path)
        }
        return condition.kind.title + "：" + condition.value
    }
    private func permissionRow(kind: TriggerKind, title: String, explanation: String) -> some View {
        let authorized = controller.permissionState(for: kind) == .authorized
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                TerminalIcon(name: kind == .wifiSSID ? "wifi" : "bluetooth", size: 16).foregroundStyle(TerminalStyle.accent)
                Text(L(title)).font(.system(size: 13, weight: .semibold))
            }
            Text(L(explanation)).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            HStack(spacing: 10) {
                Text(L(authorized ? "已授权" : "未授权")).font(WorkType.caption).foregroundStyle(WorkStyle.muted)
                Button(L("打开权限设置")) { NotificationCenter.default.post(name: .orexinOpenCorePreferences, object: nil) }
                    .buttonStyle(WorkButtonStyle()).workKeyboardFocus(radius: 0)
            }.frame(minHeight: 36)
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.recess, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.6)))
    }
}

private struct TriggerRackSurface: ViewModifier {
    var active: Bool
    func body(content: Content) -> some View {
        content.frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.surface, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.7)))
            .selectionStyle(active)
            .overlay(TerminalBrackets().stroke(TerminalStyle.line, lineWidth: 0.7).padding(5).allowsHitTesting(false))
    }
}

private enum RuleTemplate: CaseIterable, Hashable {
    case power, application, schedule, wifi
    var title: String {
        switch self { case .power: return "外接电源连接"; case .application: return "应用 / 进程守护"; case .schedule: return "工作日时间表"; case .wifi: return "指定 Wi-Fi 网络" }
    }
    var kind: TriggerKind {
        switch self { case .power: return .acConnected; case .application: return .appRunning; case .schedule: return .weeklySchedule; case .wifi: return .wifiSSID }
    }
    var condition: String {
        switch self { case .power: return "连接外部电源时"; case .application: return "选择应用或进程后配置"; case .schedule: return "周一至周五 · 09:00–17:00，可编辑"; case .wifi: return "填写目标 Wi-Fi 名称后配置" }
    }
    func draft() -> TriggerRule {
        TriggerRule(name: title, enabled: false,
                    conditions: [TriggerCondition(kind: kind, schedule: self == .schedule ? TriggerWeeklySchedule() : nil)])
    }
}

struct TriggerRuleEditor: View {
    @State var rule: TriggerRule
    @ObservedObject var controller: TriggerController
    let finish: () -> Void
    @State private var error: String?
    @State private var preview = TriggerSnapshot()
    @State private var trial: TriggerEvaluationReport?
    @State private var trying = false
    @State private var showingAdvanced = false
    @Environment(\.editorWindowHeight) private var editorWindowHeight
    private var editorHeight: CGFloat {
        let limit = TerminalStyle.isGlass ? editorWindowHeight - 40 : (NSScreen.main?.visibleFrame.height ?? 836) - 96
        return min(740, max(440, limit))
    }
    private var expression: Binding<TriggerExpression> {
        Binding(get: { rule.effectiveExpression }, set: { rule.expression = $0; trial = nil })
    }
    var body: some View {
        VStack(spacing: 0) {
            editorHeader
            separator
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    basicFields
                    separator
                    editorSection("触发条件") {
                        TriggerExpressionEditor(expression: expression, depth: 0) { condition in
                            AnyView(conditionFields(condition))
                        }
                    }
                    separator
                    displayFields
                    advancedFields
                    trialControls
                    if rule.enabled, !controller.enabled {
                        WorkNote(text: "自动触发总开关已关闭，保存后仍需开启自动触发。")
                    }
                }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
            }.modifier(GlassScrollIndicator()).frame(maxWidth: .infinity, maxHeight: .infinity)
            separator
            editorFooter
        }.frame(width: 650, height: editorHeight).background(WorkStyle.canvas)
            .clipShape(PanelShape(22))
            .overlay(PanelShape(22).strokeBorder(TerminalStyle.isGlass ? WorkStyle.line : .clear))
            .foregroundStyle(WorkStyle.ink)
            .font(.system(size: 12)).tint(WorkStyle.blue)
            .buttonStyle(WorkButtonStyle()).focusEffectDisabled().textFieldStyle(TerminalTextFieldStyle())
            .task(id: rule.allConditions.map(\.kind)) { await refreshPreview() }
            .onChange(of: rule) { _, _ in trial = nil }
    }
    private var separator: some View { Rectangle().fill(WorkStyle.line.opacity(0.6)).frame(height: 1) }
    private var editorHeader: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text(L("编辑触发规则")).font(.system(size: 20, weight: .semibold)).accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 8)
            VStack(spacing: 5) {
                Text(L("启用这条规则")).font(.system(size: 10)).foregroundStyle(WorkStyle.muted)
                Toggle(L("启用这条规则"), isOn: $rule.enabled).labelsHidden().toggleStyle(TerminalSwitchStyle())
            }
        }.padding(.horizontal, 22).padding(.vertical, 18)
    }
    private var basicFields: some View {
        VStack(alignment: .leading, spacing: 14) {
            labeledField("规则名称") { TextField(L("规则名称"), text: $rule.name) }
            labeledField("唤醒选项") {
                WorkToggle(title: "合盖继续运行", isOn: Binding(get: { rule.mode == .background }, set: { rule.mode = $0 ? .background : .desk }))
            }
        }
    }
    private func labeledField<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L(title)).font(.system(size: 11, weight: .medium)).foregroundStyle(WorkStyle.muted)
            content().frame(maxWidth: .infinity, alignment: .leading)
        }.frame(maxWidth: .infinity, alignment: .topLeading)
    }
    private func editorSection<Content: View>(_ title: String, detail: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(L(title)).font(.system(size: 13, weight: .semibold)).accessibilityAddTraits(.isHeader)
                if let detail { Text(L(detail)).font(.system(size: 11)).foregroundStyle(WorkStyle.muted).fixedSize(horizontal: false, vertical: true) }
            }
            content()
        }
    }
    private var displayFields: some View {
        editorSection("执行效果", detail: "仅在本规则接管工作模式时生效；锁屏后暂停亮屏与屏保保活。") {
            HStack(alignment: .top, spacing: 14) {
                labeledField("显示器") {
                    TerminalPicker("显示器", selection: $rule.preventDisplaySleep, choices: [TerminalChoice("使用全局设置", nil), TerminalChoice("保持亮屏", true), TerminalChoice("允许闲时息屏", false)])
                }
                labeledField("屏幕保护") {
                    TerminalPicker("屏幕保护", selection: $rule.preventScreenSaver, choices: [TerminalChoice("使用全局设置", nil), TerminalChoice("暂停屏保", true), TerminalChoice("允许屏保", false)])
                }
            }
            if rule.preventDisplaySleep == false, rule.preventScreenSaver == true {
                Text(L("允许熄屏时，屏保延后会暂停。")).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
            }
        }
    }
    private var advancedFields: some View {
        DisclosureGroup(isExpanded: $showingAdvanced) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 14) {
                    labeledField("优先级") {
                        TextField(L("优先级"), value: $rule.priority, format: .number)
                            .accessibilityHint(L("优先级（-1000 至 1000）"))
                    }
                    labeledField("持续满足（秒）") { TextField(L("持续满足秒数"), value: $rule.sustainedMatchSeconds, format: .number) }
                    labeledField("匹配结束后冷却（秒）") { TextField(L("冷却秒数"), value: $rule.cooldownSeconds, format: .number) }
                }
                DisclosureGroup(L("匹配与竞争说明")) {
                    WorkNote(text: "高优先级先执行；同级后台优先，再按规则 ID 升序。未知不会被取反成满足，并会中断持续计时。冷却从已满足时间要求的匹配解除时开始；每约 5 秒采样，超过 15 秒未采样会中断持续计时。")
                        .padding(.top, 6)
                }
            }.padding(.top, 12)
        } label: {
            HStack {
                Text(L("时间与优先级")).font(.system(size: 12, weight: .medium))
                Spacer()
                Text("\(rule.priority) · \(rule.sustainedMatchSeconds.formatted())s · \(rule.cooldownSeconds.formatted())s")
                    .font(TerminalStyle.mono(10)).foregroundStyle(WorkStyle.muted)
            }
        }.padding(12).background(TerminalStyle.surface, in: PanelShape())
    }
    private var trialControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button(L(trying ? "正在检查…" : "只读试运行")) {
                    Task {
                        trying = true
                        let original = rule
                        var candidate = original; candidate.enabled = true
                        let result = await controller.dryRun(candidate)
                        if rule == original { trial = result }
                        trying = false
                    }
                }.disabled(trying || rule.validationError != nil).workKeyboardFocus(radius: 0)
                Text(L("仅预览结果，不保存或切换模式。")).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
            }
            if let trial, let result = trial.rules.first(where: { $0.id == rule.id }) {
                VStack(alignment: .leading, spacing: 7) {
                    Text(L(result.state.title)).font(WorkType.controlLabel)
                    Text(L(result.detail)).font(.system(size: 11)).fixedSize(horizontal: false, vertical: true)
                    DisclosureGroup(L("查看条件和竞争规则")) {
                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(rule.allConditions) { condition in
                                if let value = trial.conditions[condition.id] {
                                    Text(verbatim: "\(condition.kind.title): \(L(value.state.title)) · \(L(value.detail))")
                                }
                            }
                            ForEach(trial.rules.filter { $0.id != rule.id }) { other in
                                Text(verbatim: "\(other.name): \(L(other.state.title)) · \(L(other.detail))")
                            }
                        }.font(.system(size: 10)).fixedSize(horizontal: false, vertical: true).padding(.top, 6)
                    }
                }.padding(12).background(TerminalStyle.surface, in: PanelShape())
            }
        }
    }
    private var editorFooter: some View {
        HStack(spacing: 14) {
            if let problem = error ?? rule.validationError {
                Text(L(problem)).font(.system(size: 11)).foregroundStyle(TerminalStyle.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(L("取消"), action: finish).workKeyboardFocus(radius: 0)
            Button(L("保存")) {
                error = controller.save(rule)
                if error == nil { finish() }
            }.buttonStyle(WorkButtonStyle(prominent: true)).workKeyboardFocus(radius: 0)
                .disabled(rule.validationError != nil || trying)
        }.padding(.horizontal, 22).padding(.vertical, 14)
    }
    private func conditionFields(_ condition: Binding<TriggerCondition>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            TerminalPicker("条件", selection: condition.kind, choices: TriggerKind.allCases.map { TerminalChoice($0.title, $0) })
            if condition.wrappedValue.kind == .weeklySchedule { scheduleInput(condition) }
            if condition.wrappedValue.kind == .externalDisplay {
                WorkToggle(title: "忽略内建显示器", isOn: condition.ignoreBuiltInDisplay)
            }
            if condition.wrappedValue.kind.requiresValue {
                conditionInput(condition)
                if condition.wrappedValue.kind != .appRunning && condition.wrappedValue.kind != .appFrontmost {
                    Text(L(condition.wrappedValue.kind.hint)).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
                }
            }
        }.onChange(of: condition.wrappedValue.kind) { _, kind in
            if kind == .weeklySchedule && condition.wrappedValue.schedule == nil { condition.wrappedValue.schedule = TriggerWeeklySchedule() }
        }
    }
    @ViewBuilder private func conditionInput(_ condition: Binding<TriggerCondition>) -> some View {
        let kind = condition.wrappedValue.kind
        let suggestions = preview.suggestions(for: kind)
        VStack(alignment: .leading, spacing: 8) {
            if kind == .appRunning || kind == .appFrontmost {
                HStack {
                    Button(L("选择应用…")) { chooseApplication(condition) }.workKeyboardFocus(radius: 0)
                    if !suggestions.isEmpty { suggestionMenu(suggestions, condition: condition, title: "选择运行中的应用") }
                }
                if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: condition.wrappedValue.value) {
                    Text(FileManager.default.displayName(atPath: appURL.path)).foregroundStyle(WorkStyle.ink)
                }
                DisclosureGroup("应用标识（高级）") {
                    TextField(L("应用 Bundle ID"), text: condition.value).padding(.top, 5)
                }
            } else {
                if !suggestions.isEmpty {
                    HStack {
                        suggestionMenu(suggestions, condition: condition, title: kind == .mountedVolume ? "选择已挂载磁盘" : kind == .processRunning ? "选择运行中的进程" : "选择当前观测")
                        Button(L("刷新")) { Task { await refreshPreview() } }.workKeyboardFocus(radius: 0)
                    }
                } else if [.usbDevice, .bluetoothDevice, .audioOutput, .mountedVolume, .processRunning].contains(kind) {
                    HStack {
                    Text(L(preview.unavailable[kind] ?? "没有可选设备，连接后可刷新。")).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
                        Button(L("刷新")) { Task { await refreshPreview() } }.workKeyboardFocus(radius: 0)
                    }
                }
                TextField(L(kind.hint), text: condition.value)
            }
        }
    }
    private func scheduleInput(_ condition: Binding<TriggerCondition>) -> some View {
        let schedule = Binding<TriggerWeeklySchedule>(get: { condition.wrappedValue.schedule ?? TriggerWeeklySchedule() }, set: { condition.wrappedValue.schedule = $0 })
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { day in
                    let selected = schedule.wrappedValue.weekdays.contains(day)
                    Button {
                        if selected { schedule.wrappedValue.weekdays.remove(day) }
                        else { schedule.wrappedValue.weekdays.insert(day) }
                    } label: {
                        Text(L([1: "周日", 2: "周一", 3: "周二", 4: "周三", 5: "周四", 6: "周五", 7: "周六"][day]!))
                    }.buttonStyle(WorkButtonStyle(prominent: selected, width: 64)).workKeyboardFocus(radius: 0)
                        .accessibilityValue(L(selected ? "已选择" : "未选择"))
                }
            }
            WorkToggle(title: "全天", isOn: schedule.allDay)
            if !schedule.wrappedValue.allDay {
                HStack {
                    scheduleTimePicker("开始", minute: schedule.startMinute)
                    scheduleTimePicker("结束", minute: schedule.endMinute)
                }
            }
            WorkNote(text: "使用 Mac 当前时区的当地时间，开始包含、结束不包含。结束早于开始时跨至次日，归属开始的星期。夏令时跳过的时间不匹配，重复小时两次均按当地时间匹配。")
        }
    }
    private func scheduleTimePicker(_ label: String, minute: Binding<Int>) -> some View {
        // A weekly wall-clock time is not an absolute Date. Native NSDatePicker's
        // AX value can apply the system timezone even when its visual timezone
        // is UTC, so represent hours/minutes directly for both display and AX.
        let hour = Binding<Int>(get: { minute.wrappedValue / 60 }, set: { minute.wrappedValue = min(max($0, 0), 23) * 60 + minute.wrappedValue % 60 })
        let fraction = Binding<Int>(get: { minute.wrappedValue % 60 }, set: { minute.wrappedValue = (minute.wrappedValue / 60) * 60 + min(max($0, 0), 59) })
        return HStack(spacing: 5) {
            Text(L(label)).font(WorkType.controlLabel)
            TextField(L("小时"), value: hour, format: .number.precision(.integerLength(2))).frame(width: 46).accessibilityLabel(L(label) + " · " + L("小时"))
            Text(":").foregroundStyle(WorkStyle.muted)
            TextField(L("分钟"), value: fraction, format: .number.precision(.integerLength(2))).frame(width: 46).accessibilityLabel(L(label) + " · " + L("分钟"))
        }.textFieldStyle(TerminalTextFieldStyle()).font(WorkType.body).monospacedDigit()
    }
    private func suggestionMenu(_ suggestions: [TriggerSuggestion], condition: Binding<TriggerCondition>, title: String) -> some View {
        TerminalActionMenu(title: title, titles: suggestions.map(\.title)) { index in
            if suggestions.indices.contains(index) { condition.wrappedValue.value = suggestions[index].value }
        }.frame(maxWidth: .infinity)
    }
    private func refreshPreview() async {
        let kinds = Set(rule.allConditions.map(\.kind))
        let updated = await controller.preview(kinds: kinds)
        guard kinds == Set(rule.allConditions.map(\.kind)) else { return }
        preview = updated
    }
    private func chooseApplication(_ condition: Binding<TriggerCondition>) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false; panel.canChooseFiles = true; panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "选择应用"; panel.message = "选择应用后自动保存它的标识，用于判断正在运行或位于前台。"
        guard let owner = NSApp.keyWindow else { return }
        panel.beginSheetModal(for: owner) { response in
            guard response == .OK, let url = panel.url else { return }
            guard let id = TriggerController.applicationBundleIdentifier(at: url) else { error = "所选应用没有有效的应用标识，请选择另一个应用。"; return }
            condition.wrappedValue.value = id
            error = nil
        }
    }
}

/// Recursive, native controls preserve every branch when changing operators.
/// Each NOT has exactly one child; switching a multi-child group to NOT wraps it.
private struct TriggerExpressionEditor: View {
    @Binding var expression: TriggerExpression
    let depth: Int
    let conditionFields: (Binding<TriggerCondition>) -> AnyView
    var remove: (() -> Void)?
    private var operatorBinding: Binding<TriggerExpression.Kind> {
        Binding(get: { expression.kind }, set: { kind in
            let children = expression.children
            switch kind {
            case .all: expression = .all(children)
            case .any: expression = .any(children)
            case .not: expression = .not(children.count == 1 ? children[0] : expression)
            case .condition: break
            }
        })
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if case .condition(let item) = expression {
                HStack(spacing: 8) {
                    Text(L("条件")).font(.system(size: 10, weight: .medium)).foregroundStyle(WorkStyle.muted)
                    Spacer(minLength: 0)
                    TerminalActionMenu(title: "更多操作", titles: ["取反 NOT", "扩展为条件组"]) { index in
                        if index == 0 { expression = .not(expression) }
                        else { expression = .all([expression, .condition(TriggerCondition())]) }
                    }.frame(width: 118).disabled(depth >= 7)
                    removeButton
                }
                conditionFields(Binding(get: {
                    if case .condition(let current) = expression { return current }; return item
                }, set: { expression = .condition($0) }))
            } else {
                HStack(spacing: 10) {
                    Text(L(depth == 0 ? "匹配方式" : "条件组")).font(.system(size: 11)).foregroundStyle(WorkStyle.muted)
                    Spacer(minLength: 0)
                    TerminalPicker("逻辑组合", selection: operatorBinding, choices: [TerminalChoice("全部满足 ALL", .all), TerminalChoice("任一满足 ANY", .any), TerminalChoice("不满足 NOT", .not)])
                        .frame(width: 190)
                    if expression.children.count == 1 {
                        Button { expression = expression.children[0] } label: { TerminalIcon(name: "arrow.up.left", size: 13).frame(width: 24, height: 26) }
                            .buttonStyle(TerminalPlainButtonStyle()).help(L("移除这层逻辑")).accessibilityLabel(L("移除这层逻辑"))
                    }
                    removeButton
                }
                ForEach(Array(expression.children.indices), id: \.self) { index in
                    AnyView(TriggerExpressionEditor(expression: childBinding(index), depth: depth + 1,
                                                    conditionFields: conditionFields,
                                                    remove: expression.kind == .not ? nil : { removeChild(index) }))
                }
                if expression.kind != .not {
                    HStack(spacing: 18) {
                        Button { append(.condition(TriggerCondition())) } label: { TerminalLabel("添加条件", systemImage: "plus") }.disabled(depth >= 7)
                        Button { append(.any([.condition(TriggerCondition())])) } label: { TerminalLabel("添加分组", systemImage: "plus.rectangle") }.disabled(depth >= 6)
                    }.font(.system(size: 11)).buttonStyle(TerminalPlainButtonStyle()).padding(.top, 5)
                }
            }
        }.padding(depth == 0 ? 0 : 12).frame(maxWidth: .infinity, alignment: .leading)
            .background(depth == 0 ? Color.clear : TerminalStyle.surface, in: PanelShape())
            .overlay(alignment: .leading) {
                if depth > 0 {
                    if TerminalStyle.isGlass { PanelShape().strokeBorder(WorkStyle.line.opacity(0.6)) }
                    else { Rectangle().fill(WorkStyle.line.opacity(0.6)).frame(width: 2) }
                }
            }
    }
    @ViewBuilder private var removeButton: some View {
        if let remove {
            Button(action: remove) { TerminalIcon(name: "trash", size: 13).frame(width: 24, height: 26) }
                .buttonStyle(TerminalPlainButtonStyle()).foregroundStyle(WorkStyle.muted)
                .help(L("移除此条件或分组")).accessibilityLabel(L("移除此条件或分组"))
        }
    }
    private func childBinding(_ index: Int) -> Binding<TriggerExpression> {
        Binding(get: { expression.children.indices.contains(index) ? expression.children[index] : .all([]) }, set: { value in
            var children = expression.children
            guard children.indices.contains(index) else { return }
            children[index] = value; replaceChildren(children)
        })
    }
    private func replaceChildren(_ children: [TriggerExpression]) {
        switch expression {
        case .all: expression = .all(children)
        case .any: expression = .any(children)
        case .not: if let child = children.first { expression = .not(child) }
        case .condition: break
        }
    }
    private func append(_ child: TriggerExpression) { replaceChildren(expression.children + [child]) }
    private func removeChild(_ index: Int) {
        var children = expression.children
        guard children.indices.contains(index) else { return }
        children.remove(at: index); replaceChildren(children)
    }
}
