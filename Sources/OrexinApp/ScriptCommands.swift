// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import AppKit
import OrexinKit
import OrexinRuntime

@MainActor enum ScriptBridge { static weak var model: AppModel? }

struct ScriptSessionArguments {
    let mode: WorkMode
    let minutes: Double?
    init(_ args: [String: Any]) throws {
        let raw = args["mode"] as? String ?? "awake"
        switch raw { case "awake": mode = (args["clamshell"] as? Bool == true) ? .background : .desk; case "desktop": mode = .desk; case "background": mode = .background; default: throw ModeError("mode 必须为 awake。") }
        if let value = args["minutes"] {
            guard let number = value as? NSNumber, number.doubleValue.isFinite, (1...10080).contains(number.doubleValue) else { throw ModeError("for minutes 必须为 1–10080 分钟。") }
            minutes = number.doubleValue
        } else { minutes = nil }
    }
}

@objc(OrexinStartSessionCommand) final class StartSessionCommand: NSScriptCommand {
    override func performDefaultImplementation() -> Any? {
        let arguments: ScriptSessionArguments
        do { arguments = try ScriptSessionArguments(evaluatedArguments ?? [:]) }
        catch { scriptErrorNumber = -1700; scriptErrorString = error.localizedDescription; return nil }
        suspendExecution()
        // Cocoa scripting calls this on the main thread and expects the resume there.
        nonisolated(unsafe) let command = self
        Task { @MainActor in
            guard let model = ScriptBridge.model, !model.busy, !model.sessions.isStarting else {
                command.scriptErrorNumber = -1712; command.scriptErrorString = "Orexin 正忙，请稍后重试。"; command.resumeExecution(withResult: nil); return
            }
            if model.sessions.isActive { await model.sessions.end() }
            model.sessions.defaultMode = arguments.mode
            if let minutes = arguments.minutes { model.sessions.endCondition = .duration; model.sessions.durationMinutes = minutes }
            else { model.sessions.endCondition = .indefinite }
            await model.sessions.start()
            if !model.sessions.isActive { command.scriptErrorNumber = -10000; command.scriptErrorString = model.sessions.status }
            command.resumeExecution(withResult: model.sessions.status)
        }
        return nil
    }
}
@objc(OrexinEndSessionCommand) final class EndSessionCommand: NSScriptCommand {
    override func performDefaultImplementation() -> Any? {
        suspendExecution()
        nonisolated(unsafe) let command = self
        Task { @MainActor in
            guard let model = ScriptBridge.model, !model.busy else { command.scriptErrorNumber = -1712; command.scriptErrorString = "Orexin 正忙。"; command.resumeExecution(withResult: nil); return }
            await model.choose(.normal)
            if model.error || model.pending != nil { command.scriptErrorNumber = -10000; command.scriptErrorString = model.message }
            command.resumeExecution(withResult: model.headline)
        }
        return nil
    }
}
@objc(OrexinSessionStatusCommand) final class SessionStatusCommand: NSScriptCommand {
    override func performDefaultImplementation() -> Any? {
        suspendExecution()
        nonisolated(unsafe) let command = self
        Task { @MainActor in command.resumeExecution(withResult: ScriptBridge.model?.headline ?? "Orexin 不可用") }
        return nil
    }
}

@objc(OrexinControlCommand) final class ControlCommand: NSScriptCommand {
    override func performDefaultImplementation() -> Any? {
        guard let action = ScriptControlAction(rawValue: commandDescription.commandName.lowercased()) else {
            scriptErrorNumber = -1708; scriptErrorString = "不支持的 Orexin 命令。"; return nil
        }
        nonisolated(unsafe) let arguments = evaluatedArguments ?? [:]
        suspendExecution()
        nonisolated(unsafe) let command = self
        Task { @MainActor in
            guard let model = ScriptBridge.model else {
                command.scriptErrorNumber = -10000; command.scriptErrorString = "Orexin 不可用。"; command.resumeExecution(withResult: nil); return
            }
            do { command.resumeExecution(withResult: try await action.perform(model: model, arguments: arguments)) }
            catch { command.scriptErrorNumber = -10000; command.scriptErrorString = error.localizedDescription; command.resumeExecution(withResult: nil) }
        }
        return nil
    }
}
