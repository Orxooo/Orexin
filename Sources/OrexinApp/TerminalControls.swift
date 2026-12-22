// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import OrexinRuntime

struct TerminalChoice<Value: Hashable> {
    let title: String
    let value: Value
    init(_ title: String, _ value: Value) { self.title = title; self.value = value }
}

struct TerminalDisclosureSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { expanded.toggle() } label: {
                HStack(spacing: 10) {
                    TerminalIcon(name: "chevron.right", size: 13).rotationEffect(.degrees(expanded ? 90 : 0))
                    Text(L(title)).font(.system(size: 12, weight: .semibold))
                    Spacer(minLength: 8)
                    Text(L(expanded ? "收起" : "展开")).font(TerminalStyle.mono(9))
                }.foregroundStyle(TerminalStyle.accent).padding(.horizontal, 14).frame(minHeight: 46)
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0)
                .accessibilityValue(L(expanded ? "已展开" : "已折叠"))
            if expanded {
                Rectangle().fill(TerminalStyle.line.opacity(0.5)).frame(height: 1)
                content.padding(14).frame(maxWidth: .infinity, alignment: .leading)
            }
        }.background(TerminalStyle.recess, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line.opacity(0.65)))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: expanded)
    }
}

struct TerminalPicker<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let choices: [TerminalChoice<Value>]
    let selectionSound: Bool
    let localizeChoices: Bool
    let controlHeight: CGFloat
    init(_ title: String, selection: Binding<Value>, choices: [TerminalChoice<Value>], selectionSound: Bool = true, localizeChoices: Bool = true, controlHeight: CGFloat = 36) {
        self.title = title; _selection = selection; self.choices = choices; self.selectionSound = selectionSound
        self.localizeChoices = localizeChoices
        self.controlHeight = controlHeight
    }
    var body: some View {
        TerminalMenuControl(title: title, value: choices.first { $0.value == selection }?.title ?? "请选择",
                            titles: choices.map(\.title), selected: choices.firstIndex { $0.value == selection }, selectionSound: selectionSound, localizeChoices: localizeChoices, controlHeight: controlHeight) { index in
            guard choices.indices.contains(index) else { return }
            selection = choices[index].value
        }
    }
}

struct TerminalActionMenu: View {
    let title: String
    let titles: [String]
    var action: (Int) -> Void
    var body: some View { TerminalMenuControl(title: title, value: title, titles: titles, selected: titles.firstIndex(of: title), action: action) }
}

private struct TerminalMenuControl: View {
    let title: String
    let value: String
    let titles: [String]
    let selected: Int?
    var selectionSound = true
    var localizeChoices = true
    var controlHeight: CGFloat = 36
    let action: (Int) -> Void
    @State private var showing = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        Button { showing.toggle() } label: {
            HStack(spacing: 6) {
                Text(localizeChoices ? L(value) : value).font(WorkType.body).lineLimit(1).truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                TerminalIcon(name: "chevron.down", size: 12).foregroundStyle(TerminalStyle.accent)
                    .rotationEffect(.degrees(showing && !reduceMotion ? 180 : 0))
                    .frame(width: 24, height: 24).background(TerminalStyle.silver, in: PanelShape())
            }.padding(.leading, 9).padding(.trailing, 3).frame(height: controlHeight)
                .background(WorkStyle.surface, in: PanelShape())
                .overlay(PanelShape().strokeBorder(showing ? TerminalStyle.ink.opacity(0.65) : TerminalStyle.line))
                .opacity(enabled && !titles.isEmpty ? 1 : 0.45).contentShape(Rectangle())
        }.buttonStyle(TerminalPlainButtonStyle()).workKeyboardFocus(radius: 0).disabled(titles.isEmpty)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: showing)
            .accessibilityLabel(L(title)).accessibilityValue(localizeChoices ? L(value) : value).accessibilityHint("展开选项；方向键选择，回车确认，Esc 取消")
            .terminalPopup(isPresented: $showing, width: 260) {
                TerminalMenuPanel(title: title, titles: titles, selected: selected, selectionSound: selectionSound, localizeChoices: localizeChoices) { index in
                    if let index { action(index) }
                    showing = false
                }
            }
    }
}

struct TerminalMenuPanel: View {
    let title: String
    let titles: [String]
    let selected: Int?
    var selectionSound = true
    var localizeChoices = true
    let finish: (Int?) -> Void
    @State private var highlighted = 0
    @FocusState private var keyboardFocus: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L(title)).font(WorkType.caption).foregroundStyle(TerminalStyle.muted)
                .padding(.horizontal, 12).padding(.vertical, 9)
            Rectangle().fill(TerminalStyle.line).frame(height: 1)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(titles.indices, id: \.self) { index in
                            Button { finish(index) } label: {
                                HStack(spacing: 10) {
                                    Text(localizeChoices ? L(titles[index]) : titles[index])
                                        .font(.system(size: 12, weight: selected == index ? .semibold : .regular)).lineLimit(2)
                                    Spacer(minLength: 0)
                                    if !TerminalStyle.isGlass {
                                        ZStack {
                                            Rectangle().fill(selected == index ? TerminalStyle.accent : .clear)
                                            if selected == index { TerminalIcon(name: "checkmark", size: 13).foregroundStyle(TerminalStyle.onAccent) }
                                        }.frame(width: 22, height: 22)
                                    }
                                }.padding(.horizontal, 10).frame(minHeight: 38)
                                    .foregroundStyle(TerminalStyle.ink)
                                    .background(selected == index ? TerminalStyle.selection : highlighted == index ? TerminalStyle.silver.opacity(0.65) : .clear, in: PanelShape())
                                    .overlay(PanelShape().strokeBorder(selected == index ? TerminalStyle.accent.opacity(0.7) : .clear,
                                                                       lineWidth: TerminalStyle.isGlass ? 2 : 1))
                                    .contentShape(Rectangle())
                            }.buttonStyle(TerminalPlainButtonStyle(sound: selectionSound)).workKeyboardFocus(radius: 0).id(index)
                                .accessibilityAddTraits(selected == index ? [.isSelected] : [])
                                .onHover { if $0 { highlighted = index } }
                        }
                    }.padding(4).background(GlassScroller())
                }.frame(height: CGFloat(min(titles.count, 9)) * 40 + 8)
                    .onChange(of: highlighted) { _, index in proxy.scrollTo(index) }
                    .onAppear { if let selected { proxy.scrollTo(selected) } }
            }
        }.frame(width: 260).background(WorkStyle.surface, in: PanelShape()).terminalReveal()
            .overlay(PanelShape().strokeBorder(TerminalStyle.line))
            .focusable().focusEffectDisabled().focused($keyboardFocus)
            .onAppear { highlighted = selected ?? 0; keyboardFocus = true }
            .onKeyPress(.downArrow) { highlighted = min(titles.count - 1, highlighted + 1); ControlAudio.shared.click(); return .handled }
            .onKeyPress(.upArrow) { highlighted = max(0, highlighted - 1); ControlAudio.shared.click(); return .handled }
            .onKeyPress(.return) { if titles.indices.contains(highlighted) { if selectionSound { ControlAudio.shared.click() }; finish(highlighted) }; return .handled }
            .onExitCommand { finish(nil) }
    }
}

struct TerminalTextFieldStyle: TextFieldStyle {
    var height: CGFloat? = nil
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration.textFieldStyle(.plain).padding(.horizontal, 9)
            .padding(.vertical, height == nil ? 7 : 0).frame(height: height)
            .background(WorkStyle.surface, in: PanelShape())
            .overlay(PanelShape().strokeBorder(TerminalStyle.line))
    }
}

struct TerminalStepper<Value, Content: View>: View where Value: Strideable, Value.Stride: SignedNumeric & Comparable {
    @Binding var value: Value
    let range: ClosedRange<Value>
    let step: Value.Stride
    @ViewBuilder let label: Content
    var accessibilityTitle = ""
    @Environment(\.isEnabled) private var enabled
    init(value: Binding<Value>, in range: ClosedRange<Value>, step: Value.Stride = 1, @ViewBuilder label: () -> Content) {
        _value = value; self.range = range; self.step = step; self.label = label()
    }
    init(_ title: String, value: Binding<Value>, in range: ClosedRange<Value>, step: Value.Stride = 1) where Content == EmptyView {
        _value = value; self.range = range; self.step = step; label = EmptyView(); accessibilityTitle = title
    }
    var body: some View {
        HStack(spacing: 8) {
            label
            HStack(spacing: 0) {
                Button { adjust(increment: false) } label: { Text("−").frame(width: 36, height: 36) }
                    .workKeyboardFocus(radius: 0).disabled(value <= range.lowerBound).accessibilityLabel(L("减少") + " " + L(accessibilityTitle))
                Rectangle().fill(TerminalStyle.line).frame(width: 1, height: 36)
                Button { adjust(increment: true) } label: { Text("+").frame(width: 36, height: 36) }
                    .workKeyboardFocus(radius: 0).disabled(value >= range.upperBound).accessibilityLabel(L("增加") + " " + L(accessibilityTitle))
            }.font(TerminalStyle.mono(14)).buttonStyle(TerminalPlainButtonStyle(sound: false)).focusEffectDisabled().background(TerminalStyle.silver.opacity(0.5), in: PanelShape())
                .overlay(PanelShape().strokeBorder(TerminalStyle.line))
        }
        .accessibilityValue(String(describing: value))
        .accessibilityAdjustableAction { direction in
            guard enabled else { return }
            switch direction {
            case .increment: adjust(increment: true)
            case .decrement: adjust(increment: false)
            @unknown default: break
            }
        }
    }
    private func adjust(increment: Bool) {
        guard enabled else { return }
        let next = increment ? min(range.upperBound, value.advanced(by: step)) : max(range.lowerBound, value.advanced(by: -step))
        guard next != value else { return }
        value = next
        ControlAudio.shared.click()
    }
}

struct TerminalSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let title: String
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging = false
    @FocusState private var focused: Bool
    private let thumbWidth: CGFloat = 20
    init(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>) {
        self.title = title; _value = value; self.range = range
    }
    private var fraction: Double { min(1, max(0, (value - range.lowerBound) / (range.upperBound - range.lowerBound))) }
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                if TerminalStyle.isGlass {
                    let travel = max(0, geometry.size.width - thumbWidth)
                    let offset = travel * fraction
                    let track = RoundedRectangle(cornerRadius: 1.5)
                    track.fill(Color.secondary.opacity(0.21))
                        .overlay(alignment: .leading) {
                            Rectangle().fill(Color.accentColor).frame(width: offset + thumbWidth / 2)
                        }
                        .frame(height: 5).clipShape(track)
                    let thumb = RoundedRectangle(cornerRadius: 6, style: .continuous)
                    thumb.fill(Color(nsColor: .controlBackgroundColor))
                        .overlay(thumb.strokeBorder(focused || dragging ? Color.accentColor : TerminalStyle.line,
                                                    lineWidth: focused || dragging ? 2 : 1))
                        .frame(width: thumbWidth, height: 20)
                        .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
                        .offset(x: offset)
                } else {
                    Rectangle().fill(TerminalStyle.silver).frame(height: 6)
                        .overlay(PanelShape().strokeBorder(TerminalStyle.line))
                    Rectangle().fill(TerminalStyle.accent).frame(width: max(0, geometry.size.width * fraction), height: 6)
                        .shadow(color: TerminalStyle.accent.opacity(enabled ? 0.3 : 0), radius: 4)
                    PanelShape(4).fill(TerminalStyle.accent).frame(width: 12, height: 20)
                        .overlay(PanelShape().strokeBorder(TerminalStyle.ink.opacity(0.7)))
                        .shadow(color: TerminalStyle.accent.opacity(enabled ? (dragging ? 0.7 : 0.45) : 0), radius: dragging ? 10 : 6)
                        .scaleEffect(dragging && !reduceMotion ? 1.12 : 1)
                        .offset(x: max(0, (geometry.size.width - 12) * fraction))
                }
            }.frame(height: 24).contentShape(Rectangle())
                .animation(reduceMotion || dragging ? nil : .spring(response: 0.2, dampingFraction: 0.85), value: value)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: dragging)
        }.frame(height: 24).opacity(enabled ? 1 : 0.4)
            .focusable().focused($focused).focusEffectDisabled()
            .overlay(alignment: .bottom) {
                if focused && !TerminalStyle.isGlass {
                    Rectangle().fill(TerminalStyle.amber).frame(width: 16, height: 2).offset(y: 3).allowsHitTesting(false)
                }
            }
            .onKeyPress(.leftArrow) { adjust(-1); return enabled ? .handled : .ignored }
            .onKeyPress(.rightArrow) { adjust(1); return enabled ? .handled : .ignored }
            .accessibilityElement().accessibilityLabel(L(title))
            .accessibilityValue(value.formatted(.percent.precision(.fractionLength(0))))
            .accessibilityAdjustableAction { direction in
                guard enabled else { return }
                ControlAudio.shared.click()
                let delta = (range.upperBound - range.lowerBound) / 20
                switch direction {
                case .increment: value = min(range.upperBound, value + delta)
                case .decrement: value = max(range.lowerBound, value - delta)
                @unknown default: break
                }
            }
            .overlay {
                SliderPointer { x, width, pressed in
                    guard enabled else { return }
                    if pressed && !dragging {
                        focused = true
                        ControlAudio.shared.click()
                    }
                    dragging = pressed
                    setPosition(x, width: width)
                }
            }
    }
    private func setPosition(_ x: CGFloat, width: CGFloat) {
        let inset = TerminalStyle.isGlass ? thumbWidth / 2 : 0
        let position = (x - inset) / max(1, width - 2 * inset)
        value = range.lowerBound + min(1, max(0, position)) * (range.upperBound - range.lowerBound)
    }
    private func adjust(_ direction: Double) {
        guard enabled else { return }
        ControlAudio.shared.click()
        value = min(range.upperBound, max(range.lowerBound, value + direction * (range.upperBound - range.lowerBound) / 20))
    }
}

/// Keep tracking the pointer through mouse-up even when keyboard focus changes.
private struct SliderPointer: NSViewRepresentable {
    let update: (CGFloat, CGFloat, Bool) -> Void

    final class Track: NSView {
        var update: ((CGFloat, CGFloat, Bool) -> Void)?
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) { track(event, pressed: true) }
        override func mouseDragged(with event: NSEvent) { track(event, pressed: true) }
        override func mouseUp(with event: NSEvent) { track(event, pressed: false) }
        private func track(_ event: NSEvent, pressed: Bool) {
            update?(convert(event.locationInWindow, from: nil).x, bounds.width, pressed)
        }
    }

    func makeNSView(context: Context) -> Track { Track() }
    func updateNSView(_ view: Track, context: Context) { view.update = update }
}

/// The existing audit-filter selection treatment, shared with in-page navigation.
struct TerminalSelectionButton<Label: View>: View {
    let selected: Bool
    let action: () -> Void
    var managesKeyboardFocus = true
    @ViewBuilder var label: Label
    var body: some View {
        if managesKeyboardFocus {
            button.workKeyboardFocus(radius: 0)
        } else {
            button
        }
    }
    private var button: some View {
        Button(action: action) {
            label.padding(.horizontal, 12).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 36)
                .foregroundStyle(selected ? WorkStyle.ink : WorkStyle.muted)
                .background(selected ? (TerminalStyle.isGlass ? TerminalStyle.selection : TerminalStyle.silver) : TerminalStyle.recess, in: PanelShape())
                .selectionStyle(selected)
        }.buttonStyle(TerminalPlainButtonStyle())
            .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// The same selection treatment for compact filters and in-page navigation.
struct TerminalSegmentedPicker<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let choices: [TerminalChoice<Value>]
    @FocusState private var focusedChoice: Value?
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        HStack(spacing: 2) {
            ForEach(choices.indices, id: \.self) { index in
                let choice = choices[index]
                TerminalSelectionButton(selected: selection == choice.value,
                                        action: { selection = choice.value },
                                        managesKeyboardFocus: false) {
                    Text(L(choice.title)).font(WorkType.body)
                        .fixedSize(horizontal: false, vertical: true)
                }.accessibilityLabel(L(choice.title))
                    .focused($focusedChoice, equals: choice.value)
                    .focusEffectDisabled()
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(TerminalStyle.amber)
                            .frame(width: 16, height: 2).offset(y: 3)
                            .opacity(!TerminalStyle.isGlass && focusedChoice == choice.value ? 1 : 0).allowsHitTesting(false)
                    }
            }
        }.padding(3).background(TerminalStyle.recess, in: PanelShape())
            .overlay(PanelShape().strokeBorder(WorkStyle.line))
            .accessibilityElement(children: .contain).accessibilityLabel(L(title))
            .onKeyPress(.leftArrow) { moveSelection(-1); return .handled }
            .onKeyPress(.rightArrow) { moveSelection(1); return .handled }
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: moveSelection(1)
                case .decrement: moveSelection(-1)
                @unknown default: break
                }
            }
    }

    private func moveSelection(_ offset: Int) {
        guard enabled, let current = choices.firstIndex(where: { $0.value == selection }) else { return }
        let next = min(choices.count - 1, max(0, current + offset))
        guard next != current else { return }
        selection = choices[next].value
        focusedChoice = choices[next].value
        ControlAudio.shared.click()
    }
}
