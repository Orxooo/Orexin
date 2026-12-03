// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import SwiftUI
import OrexinRuntime

extension AppearanceController.Theme {
    var colorScheme: ColorScheme? { switch self { case .dark, .amber: .dark; case .light: .light; case .system: nil } }
}
