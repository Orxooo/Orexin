// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import OrexinRuntime

struct PreferencesConsoleRack<Content: View>: View {
    let number: String
    let title: String
    let code: String
    var accent: Color = TerminalStyle.accent
    var metadata = ""
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if TerminalStyle.isGlass {
                Text(L(title)).font(WorkType.sectionTitle).accessibilityAddTraits(.isHeader)
            } else {
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text("RACK." + number + " //").font(TerminalStyle.mono(10)).foregroundStyle(accent)
                Text(L(title)).font(.system(size: 17, weight: .semibold)).lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Text("[" + code + "]").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                    .lineLimit(1).minimumScaleFactor(0.65)
                Spacer(minLength: 0)
                if !metadata.isEmpty {
                    Text(metadata).font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                        .lineLimit(1).minimumScaleFactor(0.65)
                }
            }
            Rectangle().fill(TerminalStyle.line.opacity(0.55)).frame(height: 1)
            }
            content
        }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(WorkStyle.surface, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.6)))
            .clipShape(RoundedRectangle(cornerRadius: TerminalStyle.isGlass ? 18 : 0))
            .overlay(TerminalBrackets().stroke(accent.opacity(0.8), lineWidth: 1.4).allowsHitTesting(false))
    }
}

struct PreferencesTelemetryLabel: View {
    let title: String
    let code: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            InterfaceIcon(name: icon, size: 14).font(.system(size: 13, weight: .regular))
                .frame(width: 15).accessibilityHidden(true)
            Text(L(title)).font(.system(size: 12, weight: .semibold)).lineLimit(1)
        }
    }
}

/// An authorized service is a status readout, not a disabled action.
struct PreferencesServiceReadyBadge: View {
    var body: some View {
        PreferencesTelemetryLabel(title: "系统已批准辅助服务", code: "DAEMON_READY", icon: "checkmark.shield")
            .padding(.horizontal, 15).frame(height: 36)
            .foregroundStyle(TerminalStyle.accent).background(TerminalStyle.selection.opacity(0.45), in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.accent.opacity(0.75)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("系统已批准辅助服务")
            .accessibilityValue("DAEMON_READY")
            .accessibilityAddTraits(.isStaticText)
    }
}

struct PreferencesConsoleFooter<Note: View, Action: View>: View {
    var stacked: Bool
    @ViewBuilder var note: Note
    @ViewBuilder var action: Action

    var body: some View {
        if stacked {
            VStack(alignment: .leading, spacing: 12) {
                note
                action.fixedSize(horizontal: true, vertical: false).frame(maxWidth: .infinity, alignment: .trailing)
            }
        } else {
            HStack(alignment: .center, spacing: 16) {
                note.frame(maxWidth: .infinity, alignment: .leading)
                action.fixedSize(horizontal: true, vertical: false)
            }
        }
    }
}

struct PreferencesAdditionalSettings<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { expanded.toggle() } label: {
                HStack(spacing: 10) {
                    TerminalIcon(name: "chevron.right", size: 13)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                    Text(L("附加设置")).font(.system(size: 13, weight: .semibold))
                    Text("// NOTIFICATIONS · SHORTCUTS · SESSION BEHAVIOR")
                        .font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                        .lineLimit(1).minimumScaleFactor(0.65)
                    Spacer(minLength: 0)
                    Text(L(expanded ? "收起" : "展开")).font(TerminalStyle.mono(9))
                }.foregroundStyle(TerminalStyle.accent).padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TerminalStyle.paper.opacity(0.8), in: PanelShape())
                    .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.6)))
            }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
                .accessibilityLabel("附加设置：会话通知、全局快捷键和会话行为")
                .accessibilityValue(expanded ? "已展开" : "已折叠")
            if expanded {
                content.transition(reduceMotion ? .identity : .opacity.combined(with: .offset(y: -8)))
            }
        }.animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: expanded)
    }
}

/// The existing idle-policy controls in the session's instrument-row composition.
struct IdleScreenConsoleView: View {
    @ObservedObject var controller: IdlePolicyController
    var immediateAuthentication: Bool
    var availableWidth: CGFloat

    var body: some View {
        PreferencesConsoleRack(number: "03", title: "闲置后的屏幕", code: "IDLE DISPLAY & SESSION GUARD", accent: TerminalStyle.secondary) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: availableWidth >= 580 ? 2 : 1), spacing: 12) {
                policyRow(number: "01", title: "闲置后熄屏锁定", code: "DISPLAY LOCK", detail: "显示器保活期间暂停；允许熄屏且 macOS 立即要求密码时执行。") {
                    Toggle(L("闲置后熄屏锁定"), isOn: $controller.lockEnabled).labelsHidden().toggleStyle(TerminalSwitchStyle())
                        .disabled(!immediateAuthentication)
                        .accessibilityLabel("闲置后熄屏锁定")
                } timing: {
                    timingControl("锁定等待", value: $controller.lockMinutes, accessibility: "闲置锁定等待时间")
                }
                policyRow(number: "02", title: "闲置后启动系统屏保", code: "SCREEN SAVER", detail: "启用「防止闲时屏保」时暂停；不会结束工作。") {
                    Toggle(L("闲置后启动系统屏保"), isOn: $controller.screenSaverEnabled).labelsHidden().toggleStyle(TerminalSwitchStyle())
                        .accessibilityLabel("闲置后启动系统屏保")
                } timing: {
                    timingControl("屏保等待", value: $controller.screenSaverMinutes, accessibility: "屏保等待时间")
                }
            }
            HStack(alignment: .top, spacing: 8) {
                TerminalIcon(name: "info.circle", size: 13).foregroundStyle(TerminalStyle.signal)
                Text(L(controller.status)).font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }.padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(TerminalStyle.selection.opacity(0.25), in: PanelShape())
                .overlay(PanelShape().strokeBorder(TerminalStyle.accent.opacity(0.35)))
        }
    }

    private func policyRow<Control: View, Timing: View>(number: String, title: String, code: String, detail: String,
                                                       @ViewBuilder control: () -> Control, @ViewBuilder timing: () -> Timing) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("[" + number + "] " + L(title)).font(.system(size: 12, weight: .semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(code).font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                }.frame(maxWidth: .infinity, alignment: .leading)
                control()
            }
            Text(L(detail)).font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, minHeight: 42, alignment: .topLeading)
            Rectangle().fill(TerminalStyle.line.opacity(0.4)).frame(height: 1)
            timing()
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.recess, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.4)))
    }

    private func timingControl(_ title: String, value: Binding<Double>, accessibility: String) -> some View {
        HStack {
            Text(L(title)).font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
            Spacer(minLength: 0)
            TerminalStepper(value: value, in: 1...240) {
                Text(LF("%d 分钟", Int(value.wrappedValue))).font(TerminalStyle.mono(12)).foregroundStyle(TerminalStyle.ink)
            }.fixedSize().accessibilityLabel(accessibility)
        }
    }
}
