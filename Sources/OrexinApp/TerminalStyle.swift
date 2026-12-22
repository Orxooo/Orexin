// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import AppKit
import CoreText
import SwiftUI
import OrexinRuntime

/// The same instrument hierarchy in dark orbital and light cobalt appearances.
enum TerminalStyle {
    static var isGlass: Bool {
        UserDefaults.standard.string(forKey: "orexin.appearance.theme") == AppearanceController.Theme.glass.rawValue
    }
    static var isEnglishGlass: Bool { isGlass && AppLanguage.selected == .english }
    static var ink: Color { isGlass ? .primary : adaptive(0x242A30, 0xCEE8EB) }
    static var muted: Color { isGlass ? .secondary : adaptive(0x65717D, 0x82959B) }
    static var line: Color { isGlass ? Color(nsColor: .separatorColor) : adaptive(0xBBC5D0, 0x2C3C44) }
    static var paper: Color { isGlass ? Color(nsColor: .windowBackgroundColor) : adaptive(0xF3F5F7, 0x0C141C) }
    static var surface: Color { isGlass ? Color(nsColor: .controlBackgroundColor) : adaptive(0xFFFFFF, 0x151F28) }
    static var recess: Color { isGlass ? Color(nsColor: .quaternaryLabelColor).opacity(0.55) : adaptive(0xEAF0F5, 0x070F17) }
    static var silver: Color { isGlass ? Color.primary.opacity(0.08) : adaptive(0xE0E5EA, 0x202D37) }
    static var accent: Color { isGlass ? .accentColor : adaptive(0x002FA7, 0x00D9EB) }
    static var selection: Color { isGlass ? Color.accentColor.opacity(0.15) : adaptive(0xE4E9F7, 0x103B43) }
    static var signal: Color { isGlass ? Color(nsColor: .systemGreen) : adaptive(0x002FA7, 0x42EDAE) }
    static var amber: Color { isGlass ? .orange : adaptive(0xA97125, 0xF3A567) }
    static var steel: Color { adaptive(0x5D7D9B, 0x789BA9) }
    static var warning: Color { isGlass ? .red : adaptive(0xA14E43, 0xF3A29A) }
    static var secondary: Color { isGlass ? .indigo : adaptive(0x63509B, 0xBFA2E1) }
    static var onAccent: Color { isGlass ? .white : adaptive(0xFFFFFF, 0x06212B) }
    static var switchOn: Color { adaptive(0x0087FF, 0x00D9EB, amber: 0xFFB52E) }
    static var switchLabel: Color { adaptive(0x0059B3, 0x00D9EB, amber: 0xFFB52E) }
    static var switchOff: Color { adaptive(0xA9C5D8, 0x789BA9, amber: 0x795B3E) }
    static var switchTrack: Color { adaptive(0xF0F9FF, 0x070F17, amber: 0x14100B) }
    static var switchLine: Color { adaptive(0x9BC3E0, 0x2C3C44, amber: 0x665036) }
    static var switchMuted: Color { adaptive(0x4580A3, 0x82959B, amber: 0xBA9A70) }
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold) }
    static func mono(_ size: CGFloat) -> Font { isGlass ? .system(size: size).monospacedDigit() : .custom("IBMPlexMono", size: size) }
    // NSCache is thread-safe.
    nonisolated(unsafe) private static let colors = NSCache<NSString, NSColor>()
    private static func adaptive(_ light: UInt32, _ dark: UInt32, amber amberOverride: UInt32? = nil) -> Color {
        let selectedTheme = UserDefaults.standard.string(forKey: "orexin.appearance.theme") ?? "dark"
        let key = "Orexin.\(selectedTheme).\(light).\(dark).\(amberOverride ?? 0)" as NSString
        if let color = colors.object(forKey: key) { return Color(nsColor: color) }
        let color = NSColor(name: NSColor.Name(key as String)) { appearance in
            let darkMode = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let amber = selectedTheme == "amber"
            let amberColor: UInt32 = amberOverride ?? (dark == 0x00D9EB ? 0xF3A567 : dark == 0x42EDAE ? 0xFFC568 : dark == 0x103B43 ? 0x3B2C1C : dark)
            let hex = darkMode ? (amber ? amberColor : dark) : light
            return NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255,
                           green: CGFloat((hex >> 8) & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        colors.setObject(color, forKey: key)
        return Color(nsColor: color)
    }
    @MainActor static func registerFonts() {
        guard let url = Bundle.main.url(forResource: "IBMPlexMono-Regular", withExtension: "ttf", subdirectory: "Fonts") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

struct TerminalFrame: Shape {
    var cut: CGFloat = 0
    func path(in r: CGRect) -> Path {
        if TerminalStyle.isGlass { return PanelShape().path(in: r) }
        let c = min(cut, min(r.width, r.height) / 2)
        return Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY + c))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.closeSubpath()
        }
    }
}

struct TerminalBrackets: Shape {
    func path(in r: CGRect) -> Path {
        if TerminalStyle.isGlass { return Path() }
        return Path { p in
            for (x, y, dx, dy) in [(r.minX, r.minY, 1.0, 1.0), (r.maxX, r.minY, -1.0, 1.0),
                                  (r.minX, r.maxY, 1.0, -1.0), (r.maxX, r.maxY, -1.0, -1.0)] {
                p.move(to: CGPoint(x: x + dx * 8, y: y))
                p.addLine(to: CGPoint(x: x, y: y))
                p.addLine(to: CGPoint(x: x, y: y + dy * 8))
            }
        }
    }
}

struct TerminalGrid: View {
    var body: some View {
        Canvas { context, size in
            guard !TerminalStyle.isGlass else { return }
            var path = Path()
            for x in stride(from: CGFloat(0), through: size.width, by: 16) {
                path.move(to: CGPoint(x: x, y: 0)); path.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: CGFloat(0), through: size.height, by: 16) {
                path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(path, with: .color(TerminalStyle.line.opacity(0.12)), lineWidth: 0.5)
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct TerminalButtonStyle: PrimitiveButtonStyle {
    var prominent = false
    var sound = true
    var width: CGFloat? = 132
    func makeBody(configuration: Configuration) -> some View {
        let button = Button(role: configuration.role) {
            if sound { ControlAudio.shared.click() }
            configuration.trigger()
        } label: { configuration.label }
        if TerminalStyle.isGlass {
            button.buttonStyle(GlassControlStyle(prominent: prominent, width: width))
        } else {
            button.buttonStyle(TerminalRenderedButtonStyle(prominent: prominent, width: width))
        }
    }
}

private struct TerminalRenderedButtonStyle: ButtonStyle {
    var prominent = false
    var width: CGFloat?
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        TerminalButtonBody(configuration: configuration, prominent: prominent, width: width, enabled: enabled, reduceMotion: reduceMotion)
    }
    private struct TerminalButtonBody: View {
        let configuration: Configuration
        let prominent: Bool
        let width: CGFloat?
        let enabled: Bool
        let reduceMotion: Bool
        @State private var hovered = false
        private var destructive: Bool { configuration.role == .destructive }
        private var color: Color { destructive ? TerminalStyle.warning : TerminalStyle.accent }
        var body: some View {
            configuration.label.font(.system(size: 12, weight: .semibold))
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, width == 36 ? 0 : 15).frame(width: width, height: 36)
                .foregroundStyle(prominent ? TerminalStyle.onAccent : destructive ? TerminalStyle.warning : TerminalStyle.ink)
                .background(prominent ? color : hovered && enabled ? TerminalStyle.selection : TerminalStyle.silver.opacity(0.65))
                .clipShape(Rectangle())
                .overlay(PanelShape().strokeBorder(prominent ? color : TerminalStyle.line, lineWidth: 1))
                .opacity(enabled ? 1 : 0.4)
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
                .offset(y: configuration.isPressed && !reduceMotion ? 2 : 0)
                .brightness(configuration.isPressed ? -0.15 : 0)
                .animation(reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.58), value: configuration.isPressed)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: hovered)
                .onHover { hovered = $0 }
                .modifier(ControlPressFeedback(pressed: configuration.isPressed, enabled: enabled))
        }
    }
}

struct TerminalPlainButtonStyle: PrimitiveButtonStyle {
    var sound = true
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) {
            if sound { ControlAudio.shared.click() }
            configuration.trigger()
        } label: { configuration.label }
            .buttonStyle(TerminalRenderedPlainButtonStyle())
    }
}

private struct TerminalRenderedPlainButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .offset(y: configuration.isPressed && !reduceMotion && !TerminalStyle.isGlass ? 1.5 : 0)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.58), value: configuration.isPressed)
            .modifier(ControlPressFeedback(pressed: configuration.isPressed, enabled: enabled))
    }
}

struct TerminalSwitchStyle: ToggleStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        let binding = Binding(get: { configuration.isOn }, set: { value in
            guard value != configuration.isOn else { return }
            configuration.isOn = value
            ControlAudio.shared.click()
        })
        if TerminalStyle.isGlass {
            GlassSwitch(isOn: binding)
                .accessibilityRepresentation { Toggle(isOn: binding) { configuration.label }.toggleStyle(.checkbox) }
        } else {
        Button { binding.wrappedValue.toggle() } label: {
            ZStack(alignment: .leading) {
                HStack(spacing: 0) {
                    Text("ON").foregroundStyle(TerminalStyle.switchLabel).frame(width: 34).opacity(configuration.isOn ? 1 : 0)
                    Spacer(minLength: 0)
                    Text("OFF").foregroundStyle(TerminalStyle.switchMuted).frame(width: 34).opacity(configuration.isOn ? 0 : 1)
                }.frame(width: 76, height: 20)
                Rectangle()
                    .fill((configuration.isOn ? TerminalStyle.switchOn : TerminalStyle.switchOff).gradient)
                    .overlay(PanelShape().strokeBorder(configuration.isOn ? TerminalStyle.switchOn.opacity(0.9) : TerminalStyle.switchLine))
                    .overlay {
                        HStack(spacing: 2) {
                            ForEach(0..<3) { _ in Rectangle().fill(TerminalStyle.switchTrack.opacity(0.5)).frame(width: 1, height: 10) }
                        }
                    }
                    .frame(width: 36, height: 20)
                    .shadow(color: TerminalStyle.switchOn.opacity(configuration.isOn && enabled ? 0.65 : 0), radius: 4)
                    .shadow(color: TerminalStyle.switchOn.opacity(configuration.isOn && enabled ? 0.25 : 0), radius: 8)
                    .offset(x: configuration.isOn ? 40 : 0)
            }.font(TerminalStyle.mono(9))
                .padding(.horizontal, 5).padding(.vertical, 8).background(TerminalStyle.switchTrack)
                .overlay(PanelShape().strokeBorder(TerminalStyle.switchLine, lineWidth: 2))
                .overlay(PanelShape().strokeBorder(TerminalStyle.switchLine.opacity(0.55)).padding(3))
                .animation(reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.82), value: configuration.isOn)
                .opacity(enabled ? 1 : 0.4).contentShape(Rectangle())
        }.buttonStyle(TerminalPlainButtonStyle(sound: false)).workKeyboardFocus(radius: 0)
            .accessibilityRepresentation {
                Toggle(isOn: binding) { configuration.label }.toggleStyle(.switch)
            }
        }
    }
}

extension View {
    func terminalSurface(cut: CGFloat = 0) -> some View {
        background(TerminalStyle.surface)
            .clipShape(TerminalFrame(cut: cut))
            .overlay(TerminalFrame(cut: cut).stroke(TerminalStyle.line, lineWidth: 1))
            .overlay(TerminalBrackets().stroke(TerminalStyle.accent.opacity(0.6), lineWidth: 1).padding(6).allowsHitTesting(false))
    }
}

private struct TerminalReveal: ViewModifier {
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content.opacity(visible ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 10)
            .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { visible = true } }
    }
}

extension View {
    func terminalReveal() -> some View { modifier(TerminalReveal()) }
}
