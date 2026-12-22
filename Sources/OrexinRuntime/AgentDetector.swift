// SPDX-License-Identifier: GPL-3.0-only
// Copyright (c) 2026 Orxooo

import Darwin
import Foundation

package struct AgentReading: Codable, Equatable, Sendable {
    package var running: [String]
    package var working: [String]
    package var available: Bool
}

/// Classify current-user executables and script launches locally.
/// An open terminal or desktop client alone does not imply an active turn.
struct AgentDetector: Sendable {
    struct Sample {
        let id: NativeProcessIdentity
        let executable: String
        let cpuSeconds: Double
        var ongoing = false
    }

    private struct History: Sendable {
        let executable: String
        let cpuSeconds: Double
        let observed: Date
        let active: Date?
    }
    private var history: [NativeProcessIdentity: History] = [:]

    private static let clients = [
        "codex": "Codex", "Codex": "Codex", "claude": "Claude Code", "Claude": "Claude",
        "gemini": "Gemini CLI", "Gemini": "Gemini", "Cursor": "Cursor", "cursor-agent": "Cursor Agent",
        "ChatGPT": "ChatGPT", "opencode": "OpenCode", "OpenCode": "OpenCode",
        "copilot": "Copilot CLI", "aider": "Aider", "amp": "Amp"
    ]

    static func executable(_ path: String) -> String {
        let name = (path as NSString).lastPathComponent
        if path.contains("/claude/versions/"), name.first?.isNumber == true { return "claude" }
        return name
    }

    private static let shells: Set<String> = ["sh", "bash", "zsh", "fish", "dash", "ksh", "tcsh", "nu"]
    private static func interpreter(_ name: String) -> Bool {
        let lower = name.lowercased()
        return ["node", "nodejs", "bun", "deno", "ruby", "perl"].contains(lower)
            || (lower.hasPrefix("python") && lower.dropFirst(6).allSatisfy { $0.isNumber || $0 == "." })
    }

    static func validCustomName(_ name: String) -> Bool {
        !name.isEmpty && !name.hasPrefix("-") && !name.contains(where: { $0.isWhitespace || $0 == "/" || $0 == "\0" })
            && !shells.contains(name.lowercased()) && !interpreter(name) && clients[name] == nil
            && !["env", "uv", "npx", "npm", "java", "electron", ".", ".."].contains(name.lowercased())
    }

    private static let packages = [
        "/@anthropic-ai/claude-code/": "claude", "/@openai/codex/": "codex", "/@google/gemini-cli/": "gemini",
        "/cursor-agent/versions/": "cursor-agent", "/@github/copilot/": "copilot",
        "/opencode-ai/": "opencode", "/@sourcegraph/amp/": "amp"
    ]
    struct Launch: Equatable {
        let name: String
        let ongoing: Bool
    }

    static func classify(_ name: String, arguments: [String], custom: Set<String>) -> Launch? {
        var command = name
        var options = arguments[...]
        if interpreter(name) || shells.contains(name) {
            while let flag = options.first, flag.hasPrefix("-") {
                options.removeFirst()
                if ["-c", "-e", "--eval", "-p", "--print"].contains(flag) { return nil }
                if ["-r", "--require", "--import", "--loader", "-W", "-X"].contains(flag) {
                    guard !options.isEmpty else { return nil }
                    options.removeFirst()
                }
                if flag == "--" || flag == "-m" { break }
            }
            if ["bun", "deno"].contains(name), options.first == "run" { options.removeFirst() }
            guard let script = options.first else { return nil }
            options.removeFirst()
            command = packages.first { script.contains($0.key) }?.value ?? (script as NSString).lastPathComponent
            let stem = (command as NSString).deletingPathExtension
            if ["js","mjs","cjs","ts","py","sh","rb","pl"].contains((command as NSString).pathExtension),
               !custom.contains(command), custom.contains(stem) { command = stem }
        }
        if custom.contains(command) { return Launch(name: command, ongoing: true) }
        guard clients[command] != nil else { return nil }
        let flags = options.prefix { $0 != "--" }
        let verb = flags.first { !$0.hasPrefix("-") }
        if verb == "mcp" || verb == "mcp-server" || flags.contains("--chrome-native-host") { return nil }
        let ongoing: Bool
        switch command {
        case "codex": ongoing = verb == "exec" || verb == "e"
        case "opencode": ongoing = verb == "run"
        case "claude", "cursor-agent", "gemini", "copilot":
            let streaming = flags.contains("--input-format=stream-json")
                || zip(flags, flags.dropFirst()).contains { $0 == "--input-format" && $1 == "stream-json" }
            ongoing = !streaming && flags.contains { ["-p", "--print", "--prompt"].contains($0) || $0.hasPrefix("--prompt=") }
        case "amp": ongoing = flags.contains("-x") || flags.contains("--execute")
        case "aider": ongoing = flags.contains { ["-m", "--message", "--message-file"].contains($0) }
        default: ongoing = false
        }
        return Launch(name: command, ongoing: ongoing)
    }

    // KERN_PROCARGS2 includes the environment after argc strings. Stop at argc,
    // discard argv[0], and keep only the launch classification across samples.
    private static func arguments(_ pid: pid_t, script: Bool, buffer: inout [UInt8]) -> [String] {
        var mib = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = buffer.count
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0, size > 4 else { return [] }
        let count = buffer.withUnsafeBytes { $0.loadUnaligned(as: Int32.self) }
        guard count > 1, let end = buffer[4..<size].firstIndex(of: 0) else { return [] }
        var offset = end
        while offset < size && buffer[offset] == 0 { offset += 1 }
        var result: [String] = []
        var lookingForScript = script
        var skipValue = false
        for index in 0..<min(count, 64) {
            guard let nul = buffer[offset..<size].firstIndex(of: 0) else { break }
            if index > 0 {
                let token = nul - offset <= 1024 ? String(decoding: buffer[offset..<nul], as: UTF8.self) : ""
                if skipValue {
                    result.append("")
                    skipValue = false
                } else if lookingForScript && !token.hasPrefix("-") {
                    result.append(token)
                    lookingForScript = token == "run"
                } else {
                    let key = String(token.prefix { $0 != "=" })
                    skipValue = lookingForScript && ["-r", "--require", "--import", "--loader", "-W", "-X"].contains(key)
                    if token == "--input-format=stream-json" {
                        result.append(token)
                    } else if ["exec", "run", "e", "mcp", "mcp-server", "stream-json"].contains(token) || key.hasPrefix("-") {
                        result.append(key)
                    } else {
                        result.append("")
                    }
                }
            }
            offset = nul + 1
        }
        return result
    }

    mutating func sample(custom: [String], now: Date, inventory: ProcessDiscoverySnapshot? = nil) -> AgentReading {
        let inventory = inventory ?? ProcessDiscovery.snapshot(for: .agents, now: now)
        guard inventory.isAvailable else { return .init(running: [], working: [], available: false) }
        var clock = mach_timebase_info()
        mach_timebase_info(&clock)
        let secondsPerTick = Double(clock.numer) / Double(clock.denom) / 1e9
        let names = Set(custom.filter(Self.validCustomName))
        var buffer = [UInt8](repeating: 0, count: Int(sysconf(_SC_ARG_MAX)))
        var samples: [Sample] = []
        let parents = inventory.parents
        var shellPIDs = Set<pid_t>()
        for process in inventory.processes {
            let name = Self.executable(process.executablePath)
            let pid = process.id.pid
            let shell = Self.shells.contains(name)
            if shell { shellPIDs.insert(pid) }
            let interpreter = Self.interpreter(name)
            guard Self.clients[name] != nil || names.contains(name) || interpreter || (shell && !names.isEmpty) else { continue }
            let script = shell || interpreter
            // Only candidates need CPU counters. Revalidate their identity before reading launch flags.
            var info = proc_taskallinfo()
            let size = MemoryLayout<proc_taskallinfo>.size
            guard proc_pidinfo(pid, PROC_PIDTASKALLINFO, 0, &info, Int32(size)) == size,
                  info.pbsd.pbi_uid == getuid(), info.pbsd.pbi_start_tvsec == process.id.startedSeconds,
                  info.pbsd.pbi_start_tvusec == process.id.startedMicroseconds else { continue }
            let args = script || (Self.clients[name] != nil && name.first?.isLowercase == true)
                ? Self.arguments(pid, script: script, buffer: &buffer) : []
            guard let launch = Self.classify(name, arguments: args, custom: names) else { continue }
            let cpu = Double(info.ptinfo.pti_total_user + info.ptinfo.pti_total_system) * secondsPerTick
            samples.append(.init(id: process.id, executable: launch.name, cpuSeconds: cpu, ongoing: launch.ongoing))
        }
        // A running command under an agent's tool shell can outlive the model's CPU burst.
        let toolOwners = Set(parents.values.compactMap { shellPIDs.contains($0) ? parents[$0] : nil })
        for i in samples.indices where toolOwners.contains(samples[i].id.pid) {
            samples[i].ongoing = true
        }
        return update(samples, now: now)
    }

    mutating func update(_ samples: [Sample], now: Date) -> AgentReading {
        var next: [NativeProcessIdentity: History] = [:]
        var running = Set<String>(), working = Set<String>()
        for sample in samples {
            let name = Self.clients[sample.executable] ?? sample.executable
            running.insert(name)
            var active: Date?
            if let prior = history[sample.id], prior.executable == sample.executable {
                let elapsed = now.timeIntervalSince(prior.observed)
                if elapsed > 0 && elapsed <= 30 {
                    // Desktop clients also consume CPU for rendering and animations.
                    let threshold = sample.executable.first?.isUppercase == true ? 0.10 : 0.01
                    if sample.cpuSeconds - prior.cpuSeconds >= max(0.01, elapsed * threshold) {
                        active = now
                    } else if let last = prior.active, now.timeIntervalSince(last) < 120 {
                        active = last
                    }
                }
            }
            if sample.ongoing { active = now }
            if active != nil { working.insert(name) }
            next[sample.id] = History(executable: sample.executable, cpuSeconds: sample.cpuSeconds, observed: now, active: active)
        }
        history = next
        return .init(running: running.sorted(), working: working.sorted(), available: true)
    }
}
