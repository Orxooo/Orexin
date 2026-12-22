// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import AppKit
import SwiftUI
import OrexinRuntime

// Only inputs that affect the hosted buttons belong here. The mission clock and
// telemetry live outside the scroll view and should not rebuild its document.
struct MenuRailState: Equatable {
    let modelID: ObjectIdentifier
    let language: String
    let theme: AppearanceController.Theme
    let compact: Bool
    let busy: Bool
    let disabled: Bool
    let helperEnabled: Bool
    let clamshellOn: Bool
    let displayOn: Bool
    let saverOn: Bool
    let unlockedOn: Bool
    let canControlScreen: Bool
    let canSleepDisplay: Bool
    let canControlSaver: Bool
    let canUsePreset: Bool
    let hasRequests: Bool
    let choices: [WorkScreenBehavior]
    let hasCountdown: Bool
    let pending: Bool
}

struct MenuActionRail<Content: View>: NSViewRepresentable {
    let state: MenuRailState
    let content: () -> Content
    let accent: Color
    let background: Color
    let border: Color
    let previousLabel: String
    let nextLabel: String

    init(state: MenuRailState, accent: Color, background: Color, border: Color, previousLabel: String, nextLabel: String,
         @ViewBuilder content: @escaping () -> Content) {
        self.state = state; self.content = content; self.accent = accent; self.background = background; self.border = border
        self.previousLabel = previousLabel; self.nextLabel = nextLabel
    }
    func makeNSView(context: Context) -> MenuRailView { MenuRailView() }
    func updateNSView(_ view: MenuRailView, context: Context) {
        guard state != view.renderedState else { return }
        view.renderedState = state
        view.configureArrows(accent: NSColor(accent), background: NSColor(background), border: NSColor(border), previousLabel: previousLabel, nextLabel: nextLabel)
        let offset = max(0, view.scrollView.contentView.bounds.minX)
        let root = AnyView(content().fixedSize(horizontal: true, vertical: false).frame(height: 44))
        let host: NSHostingView<AnyView>
        if let existing = view.scrollView.documentView as? NSHostingView<AnyView> {
            host = existing
            host.rootView = root
            host.invalidateIntrinsicContentSize()
        } else {
            host = NSHostingView(rootView: root)
            host.sizingOptions = [.intrinsicContentSize]
            view.scrollView.documentView = host
        }
        host.frame = NSRect(x: 0, y: 0, width: max(0, host.intrinsicContentSize.width), height: 44)
        view.scrollView.contentView.scroll(to: CGPoint(x: offset, y: 0))
        view.updateArrowStates()
    }
}

private final class MenuRailClipView: NSClipView {
    override func constrainBoundsRect(_ proposedBounds: NSRect) -> NSRect {
        var rect = proposedBounds
        rect.origin.x = min(max(0, proposedBounds.origin.x), max(0, (documentView?.frame.width ?? 0) - proposedBounds.width))
        rect.origin.y = 0
        return rect
    }
}

final class MenuRailView: NSView {
    fileprivate var renderedState: MenuRailState?
    let scrollView = MenuRailScrollView()
    private lazy var leftArrow = makeArrow(direction: -1)
    private lazy var rightArrow = makeArrow(direction: 1)

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        scrollView.drawsBackground = false; scrollView.borderType = .noBorder
        scrollView.hasHorizontalScroller = false; scrollView.hasVerticalScroller = false
        scrollView.horizontalScrollElasticity = .none; scrollView.verticalScrollElasticity = .none
        scrollView.automaticallyAdjustsContentInsets = false
        let clip = MenuRailClipView(); clip.drawsBackground = false
        clip.postsBoundsChangedNotifications = true; scrollView.contentView = clip
        scrollView.rail = self
        addSubview(scrollView); addSubview(leftArrow); addSubview(rightArrow)
        NotificationCenter.default.addObserver(self, selector: #selector(boundsChanged(_:)), name: NSView.boundsDidChangeNotification, object: clip)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    private func makeArrow(direction: Int) -> MenuRailArrow {
        let button = MenuRailArrow(direction: direction)
        button.target = self; button.action = #selector(scrollFromArrow(_:))
        button.isContinuous = true
        button.setPeriodicDelay(0.35, interval: 0.12)
        button.sendAction(on: [.leftMouseUp, .periodic])
        return button
    }
    func configureArrows(accent: NSColor, background: NSColor, border: NSColor, previousLabel: String, nextLabel: String) {
        leftArrow.configure(accent: accent, background: background, border: border, label: previousLabel)
        rightArrow.configure(accent: accent, background: background, border: border, label: nextLabel)
    }
    override func layout() {
        super.layout()
        let width = min(30, max(0, (bounds.width - 40) / 2 - 4))
        let inset = width + 4
        leftArrow.frame = NSRect(x: 0, y: (bounds.height - 32) / 2, width: width, height: 32)
        rightArrow.frame = NSRect(x: bounds.width - width, y: (bounds.height - 32) / 2, width: width, height: 32)
        scrollView.frame = NSRect(x: inset, y: 0, width: max(0, bounds.width - inset * 2), height: bounds.height)
        scrollView.tile()
        updateArrowStates()
    }
    @objc private func boundsChanged(_ notification: Notification) { updateArrowStates() }
    @objc private func scrollFromArrow(_ sender: MenuRailArrow) {
        scrollHorizontally(by: CGFloat(sender.direction) * max(40, scrollView.contentView.bounds.width * 0.65))
    }
    func scrollHorizontally(by delta: CGFloat) {
        let clip = scrollView.contentView
        let limit = max(0, (scrollView.documentView?.frame.width ?? 0) - clip.bounds.width)
        clip.scroll(to: CGPoint(x: min(limit, max(0, clip.bounds.minX + delta)), y: 0))
        scrollView.reflectScrolledClipView(clip)
        updateArrowStates()
    }
    func updateArrowStates() {
        let clip = scrollView.contentView
        let limit = max(0, (scrollView.documentView?.frame.width ?? 0) - clip.bounds.width)
        leftArrow.isEnabled = clip.bounds.minX > 0.5
        rightArrow.isEnabled = clip.bounds.minX < limit - 0.5
    }
    deinit { NotificationCenter.default.removeObserver(self) }
}

final class MenuRailScrollView: NSScrollView {
    weak var rail: MenuRailView?
    override func scrollWheel(with event: NSEvent) {
        rail?.scrollHorizontally(by: event.scrollingDeltaX == 0 ? -event.scrollingDeltaY : -event.scrollingDeltaX)
    }
}

private final class MenuRailArrow: NSButton {
    let direction: Int
    private var fill = NSColor.clear
    private var stroke = NSColor.clear
    init(direction: Int) {
        self.direction = direction
        super.init(frame: .zero)
        identifier = NSUserInterfaceItemIdentifier(direction < 0 ? "rail.previous" : "rail.next")
        isBordered = false; title = ""; imagePosition = .imageOnly
        image = NSImage(systemSymbolName: direction < 0 ? "chevron.left" : "chevron.right", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .semibold))
        focusRingType = .none
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    func configure(accent: NSColor, background: NSColor, border: NSColor, label: String) {
        contentTintColor = accent; fill = background; stroke = border
        setAccessibilityLabel(label); toolTip = label; needsDisplay = true
    }
    override func draw(_ dirtyRect: NSRect) {
        let radius: CGFloat = TerminalStyle.isGlass ? 8 : 0
        let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
        let color = TerminalStyle.isGlass ? NSColor.controlBackgroundColor : fill
        color.withAlphaComponent(isEnabled ? 1 : 0.45).setFill()
        outline.fill()
        stroke.withAlphaComponent(isEnabled ? 1 : 0.4).setStroke()
        outline.stroke()
        super.draw(dirtyRect)
    }
}
