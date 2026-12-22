// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import SwiftUI
import AppKit
import OrexinRuntime

struct AdvancedView: View {
    @ObservedObject var appearance: AppearanceController
    @ObservedObject var notifier: LocalNotifier
    let availableWidth: CGFloat
    private let iconControlWidth: CGFloat = 176
    @AppStorage("orexin.appearance.language") private var languageID = "zh-Hans"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if availableWidth > 1000 {
                HStack(alignment: .top, spacing: 16) {
                    leadingColumn.frame(width: (availableWidth - 16) * 0.55)
                    trailingColumn.frame(width: (availableWidth - 16) * 0.45)
                }
            } else {
                leadingColumn
                trailingColumn
            }
            if !appearance.message.isEmpty { WorkNote(text: appearance.message) }
        }.frame(width: availableWidth, alignment: .leading)
    }
    private var leadingColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            themes
            controlAudio
            languageSettings
            if appearance.theme == .glass && availableWidth > 1000 { notificationAudio }
        }
    }
    private var trailingColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            OrbitalMoon().frame(height: 286).padding(18).background(TerminalGrid()).modifier(AppearanceRackSurface())
            menuAppearance
            if appearance.theme != .glass || availableWidth <= 1000 { notificationAudio }
        }
    }
    private var themes: some View {
        VStack(alignment: .leading, spacing: 16) {
            panelHeading("01", title: "界面主题", code: "GUI CHROMATIC MATRIX")
            if appearance.theme != .glass {
            HStack(spacing: 10) {
                TerminalIcon(name: "terminal", size: 19).foregroundStyle(TerminalStyle.accent)
                VStack(alignment: .leading, spacing: 5) {
                    Text("CURRENT ACTIVE RACK").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                    Text(appearance.theme.title).font(.system(size: 16, weight: .semibold))
                }
                Spacer(minLength: 0)
            }.padding(12).background(TerminalStyle.recess, in: PanelShape())
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 10) {
                ForEach([AppearanceController.Theme.dark, .light, .amber, .glass]) { theme in
                    themeCard(theme)
                }
            }
        }.padding(16).modifier(AppearanceRackSurface())
    }

    private func themeCard(_ theme: AppearanceController.Theme) -> some View {
        let selected = appearance.theme == theme
        return Button { appearance.theme = theme } label: {
            HStack(spacing: 12) {
                if let artwork = ConsoleAssets.artwork(for: theme) {
                    Image(nsImage: artwork).resizable().scaledToFit()
                        .frame(width: 72, height: 72).clipShape(PanelShape())
                        .accessibilityHidden(true)
                }
                Text(theme.title).font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(TerminalStyle.ink).lineLimit(3).minimumScaleFactor(0.8)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? TerminalStyle.selection : TerminalStyle.recess, in: PanelShape())
            .selectionStyle(selected)
        }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
            .accessibilityLabel(theme.title).accessibilityValue(L(selected ? "已选择" : "未选择"))
            .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
    private var controlAudio: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                panelHeading("02", title: "机械控件音效", code: "ACOUSTIC FEEDBACK")
                Spacer(minLength: 0)
                Toggle(L("机械控件音效"), isOn: $appearance.controlSounds).labelsHidden().toggleStyle(TerminalSwitchStyle())
            }
            HStack {
                Text(L("声音方案 // CONTROL VOICE")).font(TerminalStyle.mono(9)).foregroundStyle(TerminalStyle.muted)
                Spacer(minLength: 8)
                TerminalPicker("控件声音方案", selection: Binding(get: { appearance.controlSound }, set: { preset in
                    appearance.controlSound = preset
                    ControlAudio.shared.preview(volume: appearance.controlVolume, preset: preset)
                }), choices: AppearanceController.ControlSound.allCases.map { TerminalChoice($0.title, $0) }, selectionSound: false)
                    .frame(width: 210)
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    TerminalLabel("控件音量 // GAIN LEVEL", systemImage: "speaker.wave.2").font(.system(size: 11))
                    Spacer(minLength: 0)
                    Text("\(Int((appearance.controlVolume * 100).rounded()))%").font(TerminalStyle.mono(13)).foregroundStyle(TerminalStyle.accent)
                }
                TerminalSlider("控件音量", value: $appearance.controlVolume, in: 0...1)
                HStack {
                    ForEach([0, 25, 50, 75, 100], id: \.self) { percent in
                        if percent != 0 { Spacer(minLength: 0) }
                        Text("\(percent)%").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                    }
                }
                HStack {
                    ForEach(AppearanceController.ControlSound.allCases) { preset in
                        Button { ControlAudio.shared.preview(volume: appearance.controlVolume, preset: preset) } label: {
                            TerminalLabel(String(preset.title.prefix(1)) + " " + L("试听"), systemImage: "play.fill")
                                .frame(maxWidth: .infinity)
                        }.buttonStyle(TerminalButtonStyle(sound: false)).workKeyboardFocus(radius: 0)
                            .accessibilityLabel(L("试听") + " " + preset.title).help(preset.detail)
                    }
                }
            }.padding(12).background(TerminalStyle.recess, in: PanelShape())
        }.padding(16).modifier(AppearanceRackSurface())
    }
    private var menuAppearance: some View {
        VStack(alignment: .leading, spacing: 13) {
            panelHeading("03", title: "菜单栏外观", code: "GLYPH CONFIG")
            configurationRow {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L("菜单栏主题")).font(.system(size: 12, weight: .semibold))
                    HStack(spacing: 10) {
                        ForEach(AppearanceController.MenuLayout.allCases) { layout in
                            Button { appearance.menuLayout = layout } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 3) {
                                        if appearance.theme == .glass {
                                            TerminalIcon(name: layout == .deck ? "layout.dashboard" : "layout.band", size: 24)
                                        } else if layout == .deck {
                                            Rectangle().fill(TerminalStyle.accent.opacity(0.5)).frame(width: 28, height: 25)
                                            VStack(spacing: 3) { Rectangle().fill(TerminalStyle.muted); Rectangle().fill(TerminalStyle.accent) }.frame(width: 12, height: 25)
                                        } else {
                                            Rectangle().fill(TerminalStyle.accent.opacity(0.5)).frame(width: 76, height: 16)
                                        }
                                        Spacer(minLength: 0)
                                        if appearance.theme != .glass && appearance.menuLayout == layout { TerminalIcon(name: "checkmark", size: 12) }
                                    }.frame(height: 28)
                                    Text(layout.title).font(.system(size: 11, weight: .semibold))
                                }.padding(10).frame(maxWidth: .infinity, alignment: .leading)
                                    .foregroundStyle(appearance.menuLayout == layout ? TerminalStyle.accent : TerminalStyle.muted)
                                    .background(appearance.menuLayout == layout ? TerminalStyle.selection : TerminalStyle.surface, in: PanelShape())
                                    .overlay(PanelShape().strokeBorder(appearance.menuLayout == layout ? TerminalStyle.accent : TerminalStyle.line))
                                    .glassSelection(appearance.menuLayout == layout)
                            }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
                                .accessibilityLabel(layout.title).accessibilityValue(L(appearance.menuLayout == layout ? "已选择" : "未选择"))
                        }
                    }
                }
            }
            HStack(spacing: 10) {
                Image(nsImage: appearance.menuImage()).resizable().scaledToFit().frame(width: 27, height: 27).accessibilityHidden(true)
                Text(L("图标")).font(.system(size: 11))
                Spacer(minLength: 0)
                TerminalPicker("菜单栏图标", selection: $appearance.icon,
                               choices: AppearanceController.Icon.allCases.map { TerminalChoice($0.title, $0) })
                    .labelsHidden().frame(width: iconControlWidth)
            }.padding(12).frame(minHeight: 60).background(TerminalStyle.recess, in: PanelShape())
            configurationRow { HStack {
                Text("PNG / JPEG / TIFF / ICNS").font(TerminalStyle.mono(8)).foregroundStyle(TerminalStyle.muted)
                Spacer(minLength: 0)
                Button(L("选择图标…"), action: appearance.chooseIcon)
                    .buttonStyle(TerminalButtonStyle(width: iconControlWidth)).workKeyboardFocus(radius: 0)
            } }
            if appearance.icon == .custom {
                configurationRow {
                    WorkToggle(title: "图标跟随系统明暗", compact: true, isOn: $appearance.template)
                }
            }
            configurationRow {
                WorkToggle(title: "菜单栏显示结束时间", compact: true, isOn: $appearance.showEndTime)
            }
            configurationRow { WorkToggle(title: "使用 24 小时制", compact: true, isOn: $appearance.twentyFourHour) }
            configurationRow {
                HStack(spacing: 6) {
                    Text(L("图标两侧留白")).font(.system(size: 11))
                    Spacer(minLength: 0)
                    Text("\(paddingPoints) pt").font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.accent)
                    TerminalStepper("图标两侧留白", value: $appearance.iconPadding, in: 0...12).labelsHidden()
                }
            }
        }.padding(16).modifier(AppearanceRackSurface())
    }
    private var paddingPoints: Int { appearance.iconPadding.isFinite ? Int(min(12, max(0, appearance.iconPadding))) : 0 }
    private var notificationAudio: some View {
        VStack(alignment: .leading, spacing: 13) {
            panelHeading("04", title: "通知声音", code: "ALERT TONES")
            Text(appearance.soundName.isEmpty ? L("使用系统默认声音") : LF("已选择：%@", appearance.soundName))
                .font(.system(size: 10)).foregroundStyle(TerminalStyle.muted).fixedSize(horizontal: false, vertical: true)
            Text(L("支持短于 30 秒的 AIFF、WAV 或 CAF；通知权限仍由系统管理。"))
                .font(.system(size: 10)).foregroundStyle(TerminalStyle.muted).fixedSize(horizontal: false, vertical: true)
            configurationRow {
                HStack(spacing: 8) { soundActions }
                    .buttonStyle(TerminalButtonStyle(width: nil))
            }
            configurationRow { WorkToggle(title: "通知时播放声音", compact: true, isOn: $notifier.notificationSound) }
            configurationRow { WorkToggle(title: "会话开始与结束播放声音", compact: true, isOn: $notifier.lifecycleSound) }
            configurationRow { WorkToggle(title: "延长会话时播放声音", compact: true, isOn: $notifier.extensionSound) }
        }.padding(16).modifier(AppearanceRackSurface())
    }
    @ViewBuilder private var soundActions: some View {
        Button(action: appearance.chooseSound) { Text(L("选择声音…")).frame(maxWidth: .infinity) }.workKeyboardFocus(radius: 0)
        Button(action: appearance.previewSound) { Text(L("试听")).frame(maxWidth: .infinity) }.workKeyboardFocus(radius: 0)
        Button(action: appearance.resetSound) { Text(L("恢复默认")).frame(maxWidth: .infinity) }.workKeyboardFocus(radius: 0)
    }
    private var languageSettings: some View {
        VStack(alignment: .leading, spacing: 14) {
            panelHeading("05", title: "界面语言", code: "DISPLAY LANGUAGE")
            HStack(spacing: 12) {
                Text(L("语言 // LANGUAGE")).font(TerminalStyle.mono(10)).foregroundStyle(TerminalStyle.muted)
                Spacer(minLength: 0)
                TerminalPicker("界面语言", selection: Binding(get: { languageID }, set: { selected in
                    languageID = selected
                    (NSApp.delegate as? AppDelegate)?.configureApplicationMenu()
                }),
                               choices: AppLanguage.allCases.map { TerminalChoice($0.name, $0.rawValue) })
                    .frame(width: 210)
            }
            Text(AppLanguage(rawValue: languageID)?.name ?? AppLanguage.simplifiedChinese.name)
                .font(TerminalStyle.mono(11)).foregroundStyle(TerminalStyle.accent)
        }.padding(16).modifier(AppearanceRackSurface())
    }
    private func panelHeading(_ number: String, title: String, code: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(appearance.theme == .glass ? L(title) : number + " // " + L(title)).font(.system(size: 15, weight: .semibold)).accessibilityAddTraits(.isHeader)
            if appearance.theme != .glass { Text(code).font(TerminalStyle.mono(8)).tracking(0.5).foregroundStyle(TerminalStyle.muted) }
        }
    }
    private func configurationRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content().padding(12).frame(minHeight: 60).frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.recess, in: PanelShape())
    }
}

private struct AppearanceRackSurface: ViewModifier {
    func body(content: Content) -> some View {
        if TerminalStyle.isGlass {
            content.frame(maxWidth: .infinity, alignment: .leading).terminalSurface()
        } else { console(content) }
    }
    private func console(_ content: Content) -> some View {
        content.frame(maxWidth: .infinity, alignment: .leading).background(TerminalStyle.surface, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.7)))
            .overlay(TerminalBrackets().stroke(TerminalStyle.line, lineWidth: 0.7).padding(5).allowsHitTesting(false))
    }
}
