// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import OrexinRuntime

extension AppearanceController.Theme {
    var colorScheme: ColorScheme? { switch self { case .dark, .amber: .dark; case .light: .light; case .glass, .system: nil } }
}

extension View {
    func glassSelection(_ selected: Bool, radius: CGFloat = 16) -> some View {
        modifier(GlassSelection(selected: selected, radius: radius))
    }
}

private struct GlassSelection: ViewModifier {
    let selected: Bool
    let radius: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false

    func body(content: Content) -> some View {
        if TerminalStyle.isGlass {
            let shape = PanelShape(radius)
            content.overlay {
                shape.fill(TerminalStyle.accent.opacity(selected ? 0.07 : hovering ? 0.04 : 0))
                    .strokeBorder(TerminalStyle.accent.opacity(selected ? 1 : hovering ? 0.45 : 0),
                                  lineWidth: selected ? 2 : 1)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
            .onHover { hovering = $0 }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: hovering)
            .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: selected)
        } else { content.contentShape(Rectangle()) }
    }
}

struct GlassCanvas: View {
    var body: some View {
        ZStack {
            TerminalStyle.paper
            LinearGradient(colors: [.cyan.opacity(0.16), .clear, .indigo.opacity(0.12)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

/// Keep the straight edges visible even on short controls.
struct PanelShape: InsettableShape {
    var radius: CGFloat = 16
    private var insetAmount: CGFloat = 0

    init(_ radius: CGFloat = 16) { self.radius = radius }

    func path(in rect: CGRect) -> Path {
        let corner = TerminalStyle.isGlass ? min(radius, min(rect.width, rect.height) * 0.31) : 0
        return RoundedRectangle(cornerRadius: corner, style: .continuous)
            .inset(by: insetAmount).path(in: rect)
    }

    func inset(by amount: CGFloat) -> Self {
        var result = self
        result.insetAmount += amount
        return result
    }
}

struct GlassControlStyle: ButtonStyle {
    let prominent: Bool
    let width: CGFloat?
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let tint: Color = configuration.role == .destructive ? .red : .accentColor
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        configuration.label.font(.system(size: 12, weight: .semibold))
            .lineLimit(1).minimumScaleFactor(0.65)
            .padding(.horizontal, width == 36 ? 0 : 12).frame(width: width, height: 36)
            .foregroundStyle(prominent ? Color.white : configuration.role == .destructive ? .red : .primary)
            .background {
                if #available(macOS 26, *) {
                    shape.fill(.clear).glassEffect(.regular.tint(prominent ? tint : nil).interactive(), in: shape)
                } else {
                    shape.fill(prominent ? tint : TerminalStyle.silver)
                }
            }
            .contentShape(shape)
            .opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.45)
    }
}

struct GlassSwitch: View {
    @Binding var isOn: Bool
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button { isOn.toggle() } label: {
            RoundedRectangle(cornerRadius: 8).fill(isOn ? Color.accentColor : Color.secondary.opacity(0.32))
                .frame(width: 50, height: 28)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    RoundedRectangle(cornerRadius: 6).fill(.white)
                        .frame(width: 23, height: 22).shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                        .padding(3)
                }
                .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: isOn)
                .opacity(enabled ? 1 : 0.45)
        }.buttonStyle(TerminalPlainButtonStyle(sound: false))
    }
}

extension View {
    func selectionStyle(_ selected: Bool) -> some View {
        glassSelection(selected)
            .overlay(alignment: .top) {
                if selected && !TerminalStyle.isGlass {
                    Rectangle().fill(TerminalStyle.accent).frame(height: 2).allowsHitTesting(false)
                }
            }
    }
}
