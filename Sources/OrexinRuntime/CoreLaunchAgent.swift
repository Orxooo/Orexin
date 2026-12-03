// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation
import ServiceManagement
import OrexinKit

/// Registers the background core as a launch agent of the installed app, so launchd restarts
/// it after a crash. If the person turns it off in Login Items, Orexin starts the core directly.
package enum CoreLaunchAgent {
    package static var service: SMAppService { SMAppService.agent(plistName: TaskServiceLauncher.agentLabel + ".plist") }
    package struct Outcome: Sendable {
        /// Why launchd does not host the core; nil when it does or when it does not apply.
        package var issue: String?
        /// The app build the current registration belongs to.
        package var registeredBuild: String?
    }
    /// Registration waits on ServiceManagement and launchd; past the limit the interface goes on
    /// to start the core, and the registration finishes on its own.
    package static func registerIfNeeded(registeredBuild: String?, within seconds: Double = 8) async -> Outcome {
        let registration = Task.detached { await register(registeredBuild: registeredBuild) }
        let first = OutcomeGate()
        return await withCheckedContinuation { continuation in
            first.continuation = continuation
            Task.detached { first.resume(with: await registration.value) }
            Task.detached {
                try? await Task.sleep(for: .seconds(seconds))
                first.resume(with: .init(issue: L("登记系统托管超时。"), registeredBuild: registeredBuild))
            }
        }
    }
    private final class OutcomeGate: @unchecked Sendable {
        private let lock = NSLock()
        var continuation: CheckedContinuation<Outcome, Never>?
        func resume(with outcome: Outcome) {
            lock.lock(); let pending = continuation; continuation = nil; lock.unlock()
            pending?.resume(returning: outcome)
        }
    }
    private static func register(registeredBuild: String?) async -> Outcome {
        guard Bundle.main.bundleURL.pathExtension == "app",
              TaskServiceLauncher.usesLaunchAgent(socket: TaskServiceLauncher.socketPath, stateDirectory: TaskServiceLauncher.stateDirectory) else {
            return .init(issue: nil, registeredBuild: registeredBuild)
        }
        let service = self.service
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        var current = registeredBuild
        // launchd keeps the paths it resolved at registration. Register again once per build,
        // while no core runs, so an older registration cannot keep a stale path.
        if service.status == .enabled, current != build,
           (try? LocalControlSocket.call(.init("service-status"), path: TaskServiceLauncher.socketPath)) == nil {
            try? await service.unregister()
        }
        // An agent that was never registered can report notFound instead of notRegistered.
        if service.status == .notRegistered || service.status == .notFound {
            do { try service.register(); current = build } catch {
                let failure = error as NSError
                return .init(issue: LF("注册失败：%@（%@ %d）", failure.localizedDescription, failure.domain, failure.code), registeredBuild: current)
            }
        }
        switch service.status {
        case .enabled: return .init(issue: nil, registeredBuild: current)
        case .requiresApproval: return .init(issue: L("需要在「系统设置 → 通用 → 登录项与扩展」中允许 Orexin 在后台运行。"), registeredBuild: current)
        case .notFound: return .init(issue: L("应用包中没有找到后台核心的启动项。"), registeredBuild: current)
        case .notRegistered: return .init(issue: L("尚未注册。"), registeredBuild: current)
        @unknown default: return .init(issue: L("状态未知。"), registeredBuild: current)
        }
    }
}
