// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import SwiftUI
import AppKit
import ApplicationServices
import OrexinKit
import OrexinRuntime

extension Notification.Name {
    static let orexinOpenCorePreferences = Notification.Name("Orexin.OpenCorePreferences")
}

extension AppModel {
    /// Busy, or running work that stopping the core would interrupt.
    var coreWorking: Bool {
        busy || legacyWorkMode != nil || sessions.isActive || sessions.isStarting
        || !workRequests.active.isEmpty || !runningCommandIDs.isEmpty
        || servicePlans.contains { !$0.state.terminal }
    }
}

struct CoreRuntimePreferencesView: View {
    @ObservedObject var model: AppModel
    private var working: Bool { model.coreWorking }
    var body: some View {
        PreferencesConsoleRack(number: "01", title: "后台核心", code: "RUNTIME CORE") {
            Text(L("会话、自动规则和任务由后台核心管理，退出界面后继续运行。"))
                .font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
            HStack(spacing: 12) {
                Circle().fill(model.serviceInfo != nil && !model.serviceConnectionFailed ? TerminalStyle.signal : TerminalStyle.amber)
                    .frame(width: 7, height: 7)
                Text(L(model.serviceInfo == nil ? "核心未连接" : "核心已连接"))
                    .font(WorkType.controlLabel)
                if let info = model.serviceInfo {
                    Text("PID \(info.pid)").font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.muted)
                }
                Spacer(minLength: 0)
                Button(L(model.serviceInfo == nil ? "启动核心" : "重新连接")) {
                    Task { await model.connectTaskService() }
                }.disabled(model.busy)
                if model.coreUpgradeRequired {
                    Button(L("重启并升级核心")) { Task { await model.restartCoreService() } }.disabled(working)
                }
                Button(L("停止核心")) { Task { await model.stopCoreService() } }
                    .disabled(working || model.serviceInfo == nil)
            }.padding(12).background(TerminalStyle.recess, in: PanelShape())
            if let issue = model.coreAgentIssue {
                Text(L("系统托管未启用，崩溃后不会自动重启：") + issue).font(WorkType.caption).foregroundStyle(TerminalStyle.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if model.serviceConnectionFailed || model.error {
                Text(L(model.message)).font(WorkType.caption).foregroundStyle(TerminalStyle.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct RememberAccountPasswordView: View {
    @ObservedObject var credentials: UnlockedWorkCredentials
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            WorkToggle(title: "记住账户密码，自动授权",
                detail: "将 Mac 账户密码保存到本机钥匙串，用于自动授权“工作时保持未锁定”。关闭后删除保存的密码。",
                isOn: Binding(get: { credentials.enabled }, set: { enabled in
                    Task { do { try await credentials.setEnabled(enabled) } catch { /* The controller presents the failure. */ } }
                }))
                .disabled(credentials.busy)
            if let message = credentials.message {
                Text(L(message)).font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }.padding(12).background(TerminalStyle.recess, in: PanelShape())
    }
}

struct CorePermissionPreferencesView: View {
    @ObservedObject var model: AppModel
    @State private var input = false
    @State private var accessibility = false
    @State private var location = false
    @State private var bluetooth = false
    @State private var coreReports = false

    var body: some View {
        PreferencesConsoleRack(number: "04", title: "系统权限", code: "PERMISSION ACCESS") {
            permission("输入监控", detail: "用于 Esc 和亮度按键恢复屏幕亮度。", granted: input) {
                if input { openPrivacy("Privacy_ListenEvent") }
                else { request("input-monitoring", settings: "Privacy_ListenEvent") { _ = CGRequestListenEventAccess() } }
            }
            permission("辅助功能", detail: "用于工作期间的自动移动指针。", granted: accessibility) {
                if accessibility { openPrivacy("Privacy_Accessibility") }
                else { request("accessibility", settings: "Privacy_Accessibility") { model.sessions.requestCursorAccess() } }
            }
            if coreReports && (!input || !accessibility) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L("这两项权限由后台核心 OrexinCore 单独持有，系统设置列表中的「Orexin」只对应界面。列表里没有 OrexinCore 时，点击「+」后按下 ⌘⇧G，粘贴下方路径；也可以把 Finder 中显示的 OrexinCore 拖进列表。开启输入监控后，需要重启核心才会生效。"))
                        .font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: coreURL.path).font(TerminalStyle.mono(10)).textSelection(.enabled)
                    HStack(spacing: 12) {
                        Spacer(minLength: 0)
                        Button(L("复制路径")) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(coreURL.path, forType: .string)
                        }
                        Button(L("在 Finder 中显示核心")) { NSWorkspace.shared.activateFileViewerSelecting([coreURL]) }
                        Button(L("重启核心")) { Task { await model.restartCoreService(); refresh() } }
                            .disabled(model.coreWorking)
                    }
                }.padding(12).background(TerminalStyle.recess, in: PanelShape())
            }
            permission("定位服务", detail: "用于 Wi-Fi 网络名称触发条件。", granted: location) {
                if location { model.triggers.openPermissionSettings(for: .wifiSSID) }
                else { request("location", settings: "Privacy_LocationServices") { model.triggers.requestPermission(for: .wifiSSID) } }
            }
            permission("蓝牙", detail: "用于已连接蓝牙设备触发条件。", granted: bluetooth) {
                if bluetooth { model.triggers.openPermissionSettings(for: .bluetoothDevice) }
                else { request("bluetooth", settings: "Privacy_Bluetooth") { model.triggers.requestPermission(for: .bluetoothDevice) } }
            }
        }.onAppear(perform: refresh)
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: NativeTriggerObservations.permissionChanged)) { _ in refresh() }
    }
    private func permission(_ title: String, detail: String, granted: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L(title)).font(WorkType.controlLabel)
                Text(L(detail)).font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Text(L(granted ? "已授权" : "未授权")).font(WorkType.caption)
                .foregroundStyle(granted ? TerminalStyle.signal : TerminalStyle.amber)
            Button(L(granted ? "打开权限设置" : "请求授权")) { action(); refresh() }
        }.padding(12).background(TerminalStyle.recess, in: PanelShape())
    }
    private func refresh() {
        input = CGPreflightListenEventAccess()
        accessibility = AXIsProcessTrusted()
        location = model.triggers.permissionState(for: .wifiSSID) == .authorized
        bluetooth = model.triggers.permissionState(for: .bluetoothDevice) == .authorized
        model.refreshHelperStatus()
        // The core uses these permissions; under launchd it holds them separately from the interface.
        Task { if let core = await model.corePermissions() { show(core) } }
    }
    private func show(_ core: CorePermissions) {
        coreReports = true
        input = core.inputMonitoring; accessibility = core.accessibility
        location = core.location == TriggerPermissionState.authorized.rawValue
        bluetooth = core.bluetooth == TriggerPermissionState.authorized.rawValue
    }
    /// Asks through the core when one is connected, otherwise in the interface. A core started by
    /// launchd often gets no system prompt, so its settings page opens while access is missing.
    private func request(_ permission: String, settings: String? = nil, locally: @escaping () -> Void) {
        Task {
            guard let core = await model.corePermissions(requesting: permission) else { locally(); return }
            show(core)
            let authorized = TriggerPermissionState.authorized.rawValue
            let missing: Bool
            switch permission {
            case "input-monitoring": missing = !core.inputMonitoring
            case "accessibility": missing = !core.accessibility
            case "location": missing = core.location != authorized
            case "bluetooth": missing = core.bluetooth != authorized
            default: missing = false
            }
            if missing, let settings { openPrivacy(settings) }
        }
    }
    private var coreURL: URL { Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/OrexinCore") }
    private func openPrivacy(_ anchor: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?" + anchor) else { return }
        NSWorkspace.shared.open(url)
    }
}
