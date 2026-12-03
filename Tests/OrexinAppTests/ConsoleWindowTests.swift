// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import AppKit
import SwiftUI
import XCTest
@testable import OrexinApp
@testable import OrexinRuntime

@MainActor final class ConsoleWindowTests: XCTestCase {
    private final class CloseDelegate: NSObject, NSWindowDelegate {
        var allowsClose = true
        var closeRequests = 0
        var closeNotifications = 0
        func windowShouldClose(_ sender: NSWindow) -> Bool {
            closeRequests += 1
            return allowsClose
        }
        func windowWillClose(_ notification: Notification) { closeNotifications += 1 }
    }

    func testPerformCloseClosesBorderlessMainWindowAndQuickPanel() {
        _ = NSApplication.shared
        for style: NSWindow.StyleMask in [
            [.borderless, .closable, .miniaturizable, .resizable],
            [.borderless, .closable, .miniaturizable]
        ] {
            let window = ConsoleWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                                       styleMask: style, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            let delegate = CloseDelegate()
            window.delegate = delegate
            defer { window.delegate = nil; window.close() }

            window.performClose(nil)

            XCTAssertEqual(delegate.closeRequests, 1)
            XCTAssertEqual(delegate.closeNotifications, 1, "Closing a console must reach its lifecycle delegate.")
        }
    }

    func testPerformCloseRespectsDelegateVeto() {
        _ = NSApplication.shared
        let window = ConsoleWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                                   styleMask: [.borderless, .closable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let delegate = CloseDelegate()
        delegate.allowsClose = false
        window.delegate = delegate
        defer { window.delegate = nil; window.close() }

        window.performClose(nil)

        XCTAssertEqual(delegate.closeRequests, 1)
        XCTAssertEqual(delegate.closeNotifications, 0)
    }

    func testCloseMenuIsEnabledForBorderlessConsole() {
        _ = NSApplication.shared
        let window = ConsoleWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                                   styleMask: [.borderless, .closable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let item = NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        XCTAssertTrue(window.validateMenuItem(item), "The Close menu and Command-W must remain available without a native close button.")
    }

    func testHiddenConsolesHoldSwiftUIContentOnlyWhileVisible() {
        _ = NSApplication.shared
        let frame = NSRect(x: -4000, y: -4000, width: 100, height: 100)
        let window = ConsoleWindow(contentRect: frame, styleMask: [.borderless, .closable], backing: .buffered, defer: false)
        let panel = ConsoleMenuPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        for console in [window, panel] as [NSWindow] {
            console.isReleasedWhenClosed = false
            let host = NSHostingView(rootView: Text("Orexin"))
            console.contentView = host
            let content = HostedWindowContent(host)
            (console as? ConsoleWindow)?.hostedContent = content
            (console as? ConsoleMenuPanel)?.hostedContent = content
            XCTAssertFalse(console.contentView === host, "A hidden console must not keep refreshing its SwiftUI content.")
            console.orderFront(nil)
            XCTAssertTrue(console.contentView === host)
            console.orderOut(nil)
            XCTAssertFalse(console.contentView === host)
            console.makeKeyAndOrderFront(nil)
            XCTAssertTrue(console.contentView === host)
            console.close()
            XCTAssertFalse(console.contentView === host)
            console.orderFrontRegardless()
            XCTAssertTrue(console.contentView === host, "Content returns before the console is shown again.")
            console.orderOut(nil)
        }
    }

    func testRestoringContentNeverDetachesAWindowThatIsNotOnScreen() {
        _ = NSApplication.shared
        let window = ConsoleWindow(contentRect: NSRect(x: -4000, y: -4000, width: 100, height: 100),
                                   styleMask: [.borderless, .miniaturizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: Text("Orexin"))
        let content = HostedWindowContent(host)
        // A minimized console keeps its content and is not visible; deminiaturize does not order it in.
        window.contentView = host
        XCTAssertFalse(window.isVisible)
        content.restore(in: window)
        XCTAssertTrue(window.contentView === host, "Restoring on activation must not blank a minimized console.")
        window.orderFront(nil)
        content.restore(in: window)
        XCTAssertTrue(window.contentView === host)
        window.orderOut(nil)
    }
}
