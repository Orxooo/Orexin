// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import XCTest
import ServiceManagement
import OrexinPower
@testable import OrexinApp
@testable import OrexinRuntime

private final class RecoveryService: NSObject, PowerServiceProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var armed = false
    var rejection: String?
    var compatibilityDelay: TimeInterval = 0
    var recoveryArmed: Bool { lock.lock(); defer { lock.unlock() }; return armed }
    func checkCompatibility(_ version: Int, reply: @escaping @Sendable (String?) -> Void) {
        guard compatibilityDelay > 0 else { reply(nil); return }
        DispatchQueue.global().asyncAfter(deadline: .now() + compatibilityDelay) { reply(nil) }
    }
    func setBackground(_ enabled: Bool, reply: @escaping @Sendable (String?) -> Void) { reply(rejection) }
    func renew(reply: @escaping @Sendable (String?) -> Void) { reply(rejection) }
    func prepareUnlockedWork(reply: @escaping @Sendable (String?) -> Void) {
        lock.lock(); armed = rejection == nil; lock.unlock()
        reply(rejection)
    }
    func endUnlockedWork(reply: @escaping @Sendable (String?) -> Void) {
        lock.lock(); armed = false; lock.unlock()
        reply(nil)
    }
}

/// Thread-safe test value for closures the client may call concurrently.
private final class Locked<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Value
    init(_ value: Value) { stored = value }
    var value: Value {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}

private final class HelperEndpoint: NSObject, NSXPCListenerDelegate, @unchecked Sendable {
    let service = RecoveryService()
    let listener = NSXPCListener.anonymous()
    private let lock = NSLock()
    private var connections: [NSXPCConnection] = []
    override init() { super.init(); listener.delegate = self; listener.resume() }
    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        connection.exportedInterface = NSXPCInterface(with: PowerServiceProtocol.self)
        connection.exportedObject = service
        lock.lock(); connections.append(connection); lock.unlock()
        connection.resume()
        return true
    }
    func disconnect() { lock.lock(); let saved = connections; lock.unlock(); saved.forEach { $0.invalidate() } }
    var acceptedConnections: Int { lock.lock(); defer { lock.unlock() }; return connections.count }
    func connect() -> NSXPCConnection { NSXPCConnection(listenerEndpoint: listener.endpoint) }
    deinit { listener.invalidate(); connections.forEach { $0.invalidate() } }
}

final class PowerHelperClientTests: XCTestCase {
    func testReachableHelperArmsRecoveryDespiteUnavailableRegistrationMetadata() async throws {
        guard SMAppService.daemon(plistName: PowerService.plistName).status != .enabled else {
            throw XCTSkip("This regression requires a caller without registered app metadata.")
        }
        let endpoint = HelperEndpoint()
        let client = PowerHelperClient(makeConnection: endpoint.connect)
        try await client.prepareUnlockedWork()
        XCTAssertTrue(endpoint.service.recoveryArmed)
        try await client.endUnlockedWork()
        XCTAssertFalse(endpoint.service.recoveryArmed)
    }

    func testHelperRejectionIsPreservedInsteadOfReportedAsMissingApproval() async {
        let endpoint = HelperEndpoint()
        endpoint.service.rejection = "Another client owns the recovery lease"
        let client = PowerHelperClient(makeConnection: endpoint.connect)
        do { try await client.prepareUnlockedWork(); XCTFail("Rejected recovery must not succeed") }
        catch { XCTAssertEqual(error.localizedDescription, "Another client owns the recovery lease") }
        XCTAssertFalse(endpoint.service.recoveryArmed)
    }

    func testConnectionFailureExplainsTheRequestedFeatureAndCanRecoverWithoutRestart() async throws {
        let endpoint = HelperEndpoint()
        let unavailable = Locked(true)
        let client = PowerHelperClient(makeConnection: {
            if unavailable.value { throw NSError(domain: NSCocoaErrorDomain, code: NSXPCConnectionInvalid) }
            return endpoint.connect()
        })
        do { try await client.prepareUnlockedWork(); XCTFail("Unavailable helper must not succeed") }
        catch {
            XCTAssertTrue(error.localizedDescription.contains("保持未锁定"))
            XCTAssertFalse(error.localizedDescription.contains("桌面工作无需"))
        }
        unavailable.value = false
        try await client.prepareUnlockedWork()
        XCTAssertTrue(endpoint.service.recoveryArmed)
        try await client.endUnlockedWork()
    }
}

extension PowerHelperClientTests {
    func testStaleHelperIsReloadedBeforeStartingWork() async throws {
        let endpoint = HelperEndpoint()
        let unavailable = Locked(true), repairs = Locked(0)
        let client = PowerHelperClient(makeConnection: {
            if unavailable.value { throw NSError(domain: NSCocoaErrorDomain, code: NSXPCConnectionInvalid) }
            return endpoint.connect()
        }, recoverService: { repairs.value += 1; unavailable.value = false })
        try await client.prepareUnlockedWork()
        XCTAssertEqual(repairs.value, 1)
        XCTAssertTrue(endpoint.service.recoveryArmed)
        try await client.endUnlockedWork()
    }
    func testFailedReloadDoesNotLoopOrArmRecovery() async {
        let endpoint = HelperEndpoint()
        let repairs = Locked(0)
        let client = PowerHelperClient(makeConnection: {
            throw NSError(domain: NSCocoaErrorDomain, code: NSXPCConnectionInvalid)
        }, recoverService: { repairs.value += 1 })
        do { try await client.prepareUnlockedWork(); XCTFail("Unreachable service must fail") }
        catch { XCTAssertTrue(error is PowerHelperConnectionFailure) }
        XCTAssertEqual(repairs.value, 1)
        XCTAssertFalse(endpoint.service.recoveryArmed)
    }
    func testLeaseRenewalNeverReloadsHelper() async {
        let repairs = Locked(0)
        let client = PowerHelperClient(makeConnection: {
            throw NSError(domain: NSCocoaErrorDomain, code: NSXPCConnectionInvalid)
        }, recoverService: { repairs.value += 1 })
        do { try await client.renew(); XCTFail("Missing lease must fail") } catch {}
        XCTAssertEqual(repairs.value, 0)
    }
}

extension PowerHelperClientTests {
    func testAnsweredRequestKeepsItsConnectionAfterTheDeadlinePasses() async throws {
        let endpoint = HelperEndpoint()
        let client = PowerHelperClient(makeConnection: endpoint.connect)
        try await client.ensureReady()
        try await Task.sleep(for: .milliseconds(2_500))
        try await client.ensureReady()
        XCTAssertEqual(endpoint.acceptedConnections, 1, "A late deadline must not invalidate a connection that already replied.")
    }
    func testUnansweredRequestTimesOut() async {
        let endpoint = HelperEndpoint()
        endpoint.service.compatibilityDelay = 4
        let client = PowerHelperClient(makeConnection: endpoint.connect)
        let start = Date()
        do { try await client.ensureReady(); XCTFail("A silent helper must time out") }
        catch {
            XCTAssertTrue(error is PowerHelperConnectionFailure)
            XCTAssertTrue(error.localizedDescription.contains("响应超时"))
        }
        XCTAssertLessThan(Date().timeIntervalSince(start), 3.5)
    }
    func testConnectionLossDuringHeldWorkDoesNotReloadService() async throws {
        let endpoint = HelperEndpoint()
        let repairs = Locked(0), activeConnection = Locked<NSXPCConnection?>(nil)
        let client = PowerHelperClient(makeConnection: {
            let connection = endpoint.connect(); activeConnection.value = connection; return connection
        }, recoverService: { repairs.value += 1 })
        try await client.setBackground(true)
        try XCTUnwrap(activeConnection.value).invalidate()
        do { try await client.prepareUnlockedWork(); XCTFail("Lost held connection must fail") } catch {}
        XCTAssertEqual(repairs.value, 0)
    }
    func testFeatureRejectionDoesNotReloadService() async {
        let endpoint = HelperEndpoint()
        endpoint.service.rejection = "Another client owns the recovery lease"
        let repairs = Locked(0)
        let client = PowerHelperClient(makeConnection: endpoint.connect, recoverService: { repairs.value += 1 })
        do { try await client.prepareUnlockedWork(); XCTFail("Must reject") }
        catch { XCTAssertEqual(error.localizedDescription, "Another client owns the recovery lease") }
        XCTAssertEqual(repairs.value, 0)
    }
}
