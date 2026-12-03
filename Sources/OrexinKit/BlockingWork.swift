// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation

/// Runs blocking work on a dispatch thread. The Swift concurrency pool has one
/// thread per core, so long commands or socket waits must not hold its threads.
public func runBlocking<T: Sendable>(qos: DispatchQoS.QoSClass = .utility,
                                     _ work: @escaping @Sendable () throws -> T) async throws -> T {
    try await withCheckedThrowingContinuation { continuation in
        DispatchQueue.global(qos: qos).async { continuation.resume(with: Result { try work() }) }
    }
}
