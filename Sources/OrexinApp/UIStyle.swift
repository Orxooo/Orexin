// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import AppKit
import OrexinRuntime

enum WorkStyle {
    static let cardRadius: CGFloat = 0
    static let inputRadius: CGFloat = 0
    static var blue: Color { TerminalStyle.accent }
    static var canvas: Color { TerminalStyle.paper }
    static var surface: Color { TerminalStyle.surface }
    static var sidebar: Color { TerminalStyle.silver }
    static var selection: Color { TerminalStyle.selection }
    static var line: Color { TerminalStyle.line.opacity(0.55) }
    static var ink: Color { TerminalStyle.ink }
    static var muted: Color { TerminalStyle.muted }
}

/// Shared semantic hierarchy for the main window, sheets, and compact panel.
enum WorkType {
    static let pageTitle = Font.system(size: 28, weight: .semibold, design: .default)
    static let sectionTitle = TerminalStyle.display(17)
    static let dialogTitle = TerminalStyle.display(22)
    static let controlLabel = Font.system(size: 13, weight: .regular)
    static let body = Font.system(size: 12, weight: .regular)
    static let caption = Font.system(size: 11, weight: .regular)
    static let compactLabel = Font.system(size: 12, weight: .regular)
    static let compactCaption = Font.system(size: 10, weight: .regular)
}

// Use the style itself so SwiftUI installs its enabled / reduced-motion environment.
typealias WorkButtonStyle = TerminalButtonStyle

/// Native macOS backdrop sampling; the window stays transparent so the
/// material responds to the desktop rather than an opaque painted surface.
struct WorkGlassBackground: NSViewRepresentable {
    var radius: CGFloat = 0
    func makeNSView(context: Context) -> NSView {
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .regular
            glass.cornerRadius = radius
            return glass
        }
        let material = NSVisualEffectView()
        material.material = .popover
        material.blendingMode = .behindWindow
        material.state = .active
        return material
    }
    func updateNSView(_ view: NSView, context: Context) {
        if #available(macOS 26.0, *), let glass = view as? NSGlassEffectView {
            glass.cornerRadius = radius
        }
    }
}

struct WorkGlassGroup<Content: View>: View {
    @ViewBuilder var content: Content
    @ViewBuilder var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: 12) { content }
        } else { content }
    }
}

extension View {
    func workGlassControl() -> some View {
        self.padding(1).background(WorkStyle.surface, in: PanelShape())
            .overlay(TerminalFrame(cut: 0).stroke(TerminalStyle.line))
    }
}

struct WorkCard<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text(L(title)).font(WorkType.sectionTitle).accessibilityAddTraits(.isHeader)
                if let subtitle { Text(L(subtitle)).font(WorkType.caption).foregroundStyle(WorkStyle.muted).fixedSize(horizontal: false, vertical: true) }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(WorkStyle.surface, in: PanelShape())
        .clipShape(TerminalFrame(cut: 0))
        .overlay(TerminalFrame(cut: 0).stroke(TerminalStyle.line))
        .overlay(alignment: .topLeading) { if !TerminalStyle.isGlass { Rectangle().fill(TerminalStyle.accent.opacity(0.75)).frame(width: 48, height: 2).padding(.leading, 20) } }
    }
}

struct WorkToggle: View {
    let title: String
    var detail: String? = nil
    var icon: String? = nil
    var compact = false
    @Binding var isOn: Bool
    var body: some View {
        HStack(spacing: 10) {
            if let icon {
                TerminalIcon(name: icon).font(.system(size: compact ? 15 : 18))
                    .foregroundStyle(isOn ? WorkStyle.blue : WorkStyle.muted).frame(width: 22)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(L(title)).font(compact ? WorkType.compactLabel : WorkType.controlLabel)
                if let detail, !detail.isEmpty { Text(L(detail)).font(compact ? WorkType.compactCaption : WorkType.caption).foregroundStyle(WorkStyle.muted)
                    .fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 12)
            Toggle(L(title), isOn: $isOn).labelsHidden().toggleStyle(TerminalSwitchStyle()).controlSize(.small)
                .accessibilityLabel(L(title)).accessibilityHint(detail.map(L) ?? "")
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct WorkNote: View {
    let text: String
    var icon = "info.circle"
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            TerminalIcon(name: icon).frame(width: 22)
                .alignmentGuide(.firstTextBaseline) { dimensions in
                    // Align the glyph's optical center with the first line's cap height.
                    dimensions.height / 2 + NSFont.systemFont(ofSize: 11).capHeight / 2
                }
            Text(L(text)).fixedSize(horizontal: false, vertical: true)
        }.font(WorkType.caption).foregroundStyle(WorkStyle.muted)
    }
}

/// Content-only vibrancy: NSWindow owns the outside corner and titlebar.
struct WorkWindowMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .windowBackground
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

private struct WorkKeyboardFocus: ViewModifier {
    let radius: CGFloat
    @FocusState private var focused: Bool
    func body(content: Content) -> some View {
        content.focused($focused).focusEffectDisabled()
            .overlay(alignment: .bottom) {
                if TerminalStyle.isGlass {
                    PanelShape().strokeBorder(TerminalStyle.accent.opacity(focused ? 0.6 : 0))
                        .allowsHitTesting(false)
                } else {
                    Rectangle().fill(TerminalStyle.amber)
                        .frame(width: 16, height: 2).offset(y: 3)
                        .opacity(focused ? 1 : 0).allowsHitTesting(false)
                }
            }
    }
}

extension View {
    func workKeyboardFocus(radius: CGFloat) -> some View {
        modifier(WorkKeyboardFocus(radius: radius))
    }
}

/// AppKit's legacy scroller paints an opaque gutter on translucent surfaces.
/// Attach inside the scroll content to affect only its owning scroll view.
struct GlassScroller: NSViewRepresentable {
    final class Anchor: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard window != nil else { return }
            // NSHostingView restores its scrollers after attaching to a window.
            DispatchQueue.main.async { [weak self] in self?.applyStyle() }
        }
        func applyStyle() {
            guard window != nil, TerminalStyle.isGlass, let scroll = enclosingScrollView else { return }
            if scroll.scrollerStyle != .overlay { scroll.scrollerStyle = .overlay }
            if scroll.drawsBackground { scroll.drawsBackground = false }
        }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
    func makeNSView(context: Context) -> Anchor { Anchor() }
    func updateNSView(_ view: Anchor, context: Context) { view.applyStyle() }
}

struct GlassScrollIndicator: ViewModifier {
    private struct Metrics: Equatable {
        var offset: CGFloat = 0
        var viewport: CGFloat = 0
        var document: CGFloat = 0
        var range: CGFloat { max(0, document - viewport) }
        var track: CGFloat { max(0, viewport - 32) }
        var length: CGFloat { min(track, max(36, track * viewport / max(1, document))) }
        var travel: CGFloat { track - length }
        var top: CGFloat { min(range, max(0, offset)) / max(1, range) * travel }
    }

    @State private var metrics = Metrics()
    @State private var position = ScrollPosition(edge: .top)
    @State private var dragStart: CGFloat?
    @State private var hovering = false

    func body(content: Content) -> some View {
        if TerminalStyle.isGlass {
            content
                .scrollIndicators(.never, axes: .vertical)
                .scrollPosition($position)
                .onScrollGeometryChange(for: Metrics.self) {
                    Metrics(offset: $0.visibleRect.minY, viewport: $0.containerSize.height,
                            document: $0.contentSize.height)
                } action: { _, value in metrics = value }
                .overlay(alignment: .topTrailing) {
                    if metrics.range > 0 && metrics.travel > 0 {
                        thumb.offset(y: 16 + metrics.top)
                    }
                }
        } else { content }
    }

    private var thumb: some View {
        let active = hovering || dragStart != nil
        return RoundedRectangle(cornerRadius: active ? 2.5 : 1.5)
            .fill(Color.primary.opacity(active ? 0.48 : 0.23))
            .frame(width: active ? 8 : 5, height: metrics.length)
            .frame(width: 18)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .onChanged { value in
                    if dragStart == nil { dragStart = metrics.top }
                    let top = (dragStart ?? metrics.top) + value.translation.height
                    let progress = min(1, max(0, top / max(1, metrics.travel)))
                    position.scrollTo(y: progress * metrics.range)
                }
                .onEnded { _ in dragStart = nil })
    }
}
