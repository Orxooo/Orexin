// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo
import Foundation

public struct ControlMessage: Codable, Sendable {
    public var version = 1
    public var operation: String
    public var handle: WorkRequestHandle?
    public var spec: WorkRequestSpec?
    public var id: UUID?
    public var exitCode: Int32?
    public var document: Data?
    public var strategy: String?
    public var previewToken: String?
    public var mode: WorkMode?
    public var screen: RequestScreen?
    public var command: String?
    public var directory: String?
    public var owner: LocalProcessIdentity?
    public var enabled: Bool?
    /// The command wrapper needs only the renewed request's satisfaction state.
    public var compactHeartbeat: Bool?
    /// Sections a status poll already holds; see `StatusRevisions`.
    public var known: StatusRevisions?
    public init(_ operation: String, handle: WorkRequestHandle? = nil, spec: WorkRequestSpec? = nil, id: UUID? = nil, exitCode: Int32? = nil) {
        self.operation = operation; self.handle = handle; self.spec = spec; self.id = id; self.exitCode = exitCode
    }
}
/// Revisions of the large status sections of one service instance. A status poll that
/// returns them omits sections that are unchanged: `timeline` and `notices` stay nil and
/// `tasks` lists only active or still-running requests (`tasksArePartial`). A request
/// without `known`, or for another instance, always receives every section.
public struct StatusRevisions: Codable, Equatable, Sendable {
    public var service: UUID
    public var timeline: Int
    public var notices: Int
    public var settledTasks: Int
    public init(service: UUID, timeline: Int, notices: Int, settledTasks: Int) {
        self.service = service; self.timeline = timeline; self.notices = notices; self.settledTasks = settledTasks
    }
}
/// Access the core holds itself; location and Bluetooth carry the authorization state name.
public struct CorePermissions: Codable, Equatable, Sendable {
    public var inputMonitoring: Bool
    public var accessibility: Bool
    public var location: String
    public var bluetooth: String
    public init(inputMonitoring: Bool, accessibility: Bool, location: String, bluetooth: String) {
        self.inputMonitoring = inputMonitoring; self.accessibility = accessibility; self.location = location; self.bluetooth = bluetooth
    }
}
public struct ControlTaskStatus: Codable, Equatable, Sendable {
    public let request: WorkRequestRecord
    public let satisfied: Bool
    public let detail: String
    public let commandRunning: Bool
    public init(request: WorkRequestRecord, satisfied: Bool, detail: String, commandRunning: Bool) {
        self.request = request; self.satisfied = satisfied; self.detail = detail; self.commandRunning = commandRunning
    }
}
public struct ControlReply: Codable, Sendable {
    public var version = 1
    public var ok: Bool
    public var error: String?
    public var handle: WorkRequestHandle?
    public var tasks: [ControlTaskStatus]
    public var mode: WorkMode?
    public var verified: Bool
    public var sleepAt: Date?
    public var batterySleepAt: Date?
    public var timeline: Data?
    public var notices: Data?
    public var capabilities: [String]?
    public var document: Data?
    public var changes: [String]?
    public var previewToken: String?
    public var service: TaskServiceInfo?
    public var plans: [PlanRunSummary]?
    public var snapshot: Snapshot?
    public var commandLogs: [UUID: String]?
    public var unlockedWorkAuthorized: Bool?
    public var coreRuntime: Data?
    public var outcomeMessage: String?
    public var displayDimmingPaused: Bool?
    public var dimExitNeedsInputAccess: Bool?
    public var revisions: StatusRevisions?
    public var tasksArePartial: Bool?
    public var corePermissions: CorePermissions?
    public init(ok: Bool = true, error: String? = nil, handle: WorkRequestHandle? = nil, tasks: [ControlTaskStatus] = [], mode: WorkMode? = nil, verified: Bool = false, sleepAt: Date? = nil) {
        self.ok = ok; self.error = error; self.handle = handle; self.tasks = tasks; self.mode = mode; self.verified = verified; self.sleepAt = sleepAt
    }
}
public enum ControlCoding {
    public static func encode<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601; encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }
    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: data)
    }
}
