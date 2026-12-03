// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation
import notify

/// The interface announces its preference writes; the core re-reads preferences when
/// announced instead of on every tick.
@MainActor package final class PreferenceChangeRelay {
    static let defaultName = "com.orxooo.Orexin.preferences"
    private let name: String
    private let preferences: UserDefaults?
    private var observer: NSObjectProtocol?
    private var token: Int32?
    private var pendingPost: Task<Void, Never>?

    /// Posts after writes to `preferences`.
    package init(publishing preferences: UserDefaults, name: String = defaultName) {
        self.name = name; self.preferences = preferences
        observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: preferences, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.schedulePost() }
        }
    }

    /// Calls `onChange` on the main actor for each post.
    package init(observing name: String = defaultName, onChange: @escaping @MainActor () -> Void) {
        self.name = name; preferences = nil
        var registered: Int32 = 0
        if notify_register_dispatch(name, &registered, .main, { _ in MainActor.assumeIsolated { onChange() } }) == UInt32(NOTIFY_STATUS_OK) {
            token = registered
        }
    }

    func stop() {
        pendingPost?.cancel()
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        if let token { notify_cancel(token) }
        token = nil
    }

    private func schedulePost() {
        pendingPost?.cancel()
        pendingPost = Task { [weak self] in
            // Coalesce a burst of writes and hand them to cfprefsd before the core reads them.
            try? await Task.sleep(for: .milliseconds(200))
            guard let self, !Task.isCancelled else { return }
            self.preferences?.synchronize()
            notify_post(self.name)
        }
    }
}
