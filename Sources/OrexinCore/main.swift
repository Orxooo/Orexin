// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import OrexinRuntime

// The background core: engine only, without the interface's views.
MainActor.assumeIsolated { TaskServiceRuntime.runService() }
