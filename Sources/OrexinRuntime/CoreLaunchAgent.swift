// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation
import ServiceManagement
import OrexinKit

/// Registers the background core as a launch agent of the installed app, so launchd restarts
/// it after a crash. If the person turns it off in Login Items, Orexin starts the core directly.
package enum CoreLaunchAgent {
    package static var service: SMAppService { SMAppService.agent(plistName: TaskServiceLauncher.agentLabel + ".plist") }
    package static func registerIfNeeded() {
        guard Bundle.main.bundleURL.pathExtension == "app",
              TaskServiceLauncher.usesLaunchAgent(socket: TaskServiceLauncher.socketPath, stateDirectory: TaskServiceLauncher.stateDirectory),
              service.status == .notRegistered else { return }
        try? service.register()
    }
}
