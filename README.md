<p align="center">
  <img src="Assets/README/cover.png" width="100%" alt="Orexin: a midnight-blue eclipse and amber orbital arcs. Stay awake. Rest on time.">
</p>

# Orexin

[简体中文](docs/i18n/README.zh-Hans.md) · [繁體中文](docs/i18n/README.zh-Hant.md) · **English** · [日本語](docs/i18n/README.ja.md) · [Français](docs/i18n/README.fr.md) · [Deutsch](docs/i18n/README.de.md) · [Español](docs/i18n/README.es.md)

[![Release](https://img.shields.io/github/v/release/Orxooo/Orexin?color=56d7df&label=release)](https://github.com/Orxooo/Orexin/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-8ba6b8)
[![CI](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml/badge.svg?branch=main)](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)
[![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-b7c8d6)](LICENSE)

**Keep your Mac awake while Claude Code or Codex works, even with the lid closed.**

Orexin runs in the macOS menu bar. Use AI Mode to follow your agents automatically, or keep your Mac awake until a build or download finishes.

[Download latest](https://github.com/Orxooo/Orexin/releases/latest) · [Changelog](CHANGELOG.md) · [Handbook](https://github.com/Orxooo/Orexin/wiki)

![Orexin 1.3.0 · Liquid Glass](Assets/README/orexin-1.3.0-en.png)

## 1.3.0 · Liquid Glass

Choose **Appearance → Liquid Glass** to follow your Mac’s light or dark appearance. Orexin uses native Liquid Glass on macOS 26 and later and translucent materials on macOS 15.

Activity Log prepares entries in the background and reuses unchanged rows. Alerts load as you scroll. Artwork pauses when it leaves the screen or the app becomes inactive.

## AI Mode

1. Open **Modes → AI Mode**. Orexin lists the agents it finds and shows which ones appear to be working. End any active session first.
2. For your own tools, click **Configure AI** on the card and enter process or script names such as `my-agent, worker.py`. Use names without paths. Custom tools and recognized one-shot commands such as `codex exec` and `claude -p` keep the Mac awake until they exit.
3. Choose **Keep Awake** for manual control or **Normal Sleep** to release Orexin’s holds. The background core keeps monitoring agents when you close the interface.

**Built in** · Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp

Orexin checks processes about every five seconds. It uses launch arguments, CPU activity, subprocesses and recent session file timestamps locally to infer activity. After two quiet minutes, an interactive agent releases its hold. New activity brings it back. Long network waits can look idle, so choose Keep Awake for uninterrupted runs.

AI Mode follows your lid and lock settings. With **Keep Unlocked** and a saved password, detected activity can automatically turn off the wake-password requirement during work.

## Features

- **Manual controls** · Choose Keep Awake to prevent idle sleep. Configure display brightness or sleep, screen saver prevention, temporary unlocked work, clamshell operation and disk access independently. Normal Sleep releases Orexin’s sleep prevention requests.
- **Screen controls** · Set brightness to 0%, keep normal brightness, follow the system display timer or turn the display off immediately. Starting a new awake session restores normal brightness after a previous minimum-brightness session.
- **Sessions** · End after a duration, at a set time, when an app or process exits, or when a download finishes.
- **Commands and plans** · Run commands concurrently with exit codes and logs. Define dependencies, concurrency limits and failure branches in JSON.
- **Rules and profiles** · Trigger work from power, display, device, app, network or time conditions. Supports nested conditions, trial runs and configuration import/export.
- **Protection and alerts** · Optional low-battery and thermal protection, service alerts, session-end warnings and update reminders, with system notifications and in-app popups. Updates are installed manually.

Orexin offers four themes (Liquid Glass, Tron, Zima Blue and Blade Runner 2049) and seven languages (Simplified Chinese, Traditional Chinese, English, Japanese, French, German and Spanish). See the [feature reference](docs/FEATURES.md) for details.

## Get started

Requires **Apple Silicon and macOS 15 or later**.

1. Download the Apple Silicon package (filename ending in `-arm64.zip`) from the [release page](https://github.com/Orxooo/Orexin/releases/latest), extract it and move `Orexin.app` to Applications.
2. Choose a work mode. To keep working with the lid closed, approve the helper in Settings and enable **Stay Awake with Lid Closed**.
3. To receive system notifications, allow them in **Alerts** and send a test alert.

The package is **Apple Development-signed and has not been Developer ID-notarized**. If macOS blocks the first launch, check the download source and follow the Privacy & Security prompt. There is no need to disable SIP or Gatekeeper globally.

To verify the download, place the ZIP and the release's `SHA256SUMS.txt` in the same directory:

```sh
shasum -a 256 -c SHA256SUMS.txt
```

### Upgrading

Wait for commands and plans to finish, end all keep-awake requests, then stop the background task service:

```sh
/Applications/Orexin.app/Contents/Helpers/orexin service-stop
```

Quit Orexin, replace the app and reopen it. Skip the service stop command if your old version has no `service-stop` command. Your settings, history and logs are retained. Old tasks do not run again.

### Before use

- “Keep Unlocked” is optional and requires account authentication. It disables the wake-password requirement for the work session and restores immediate password protection when work ends. In Settings → Core & Authorization, “Remember account password for automatic authorization” is off by default. When enabled, Orexin saves the password in the local macOS Keychain only after successful authentication and verification; it does not sync through iCloud. Turning it off deletes the saved password. Without a saved password, each new work session asks for it; a rejected saved password is deleted and allows one manual retry. Orexin cannot unlock a locked Mac.
- Zero brightness differs from display sleep. Turning the display off may affect screenshots or UI automation that depend on it.
- Returning to Normal Sleep releases Orexin's requests. Other apps may still prevent sleep.
- Thermal protection uses macOS thermal-pressure levels, not Celsius readings. Cooling does not restart stopped work.
- If the system helper disconnects and work stops, switch to Normal Sleep, then restart the core in Settings → Core & Authorization before starting work again.
- After changing session or rule notification settings, or first allowing system notifications, restart the core to apply them.

## Task management and CLI

The background core owns manual work modes, timed sessions, automatic rules, commands and execution plans. They continue after the interface quits. Hotkeys and AppleScript dispatch remain interface entry points and require the GUI process. After a core restart, previous work is not replayed; unfinished tasks are marked as lost.

The CLI is bundled with the app:

```sh
orexin=/Applications/Orexin.app/Contents/Helpers/orexin
"$orexin" service-start
"$orexin" run --title Build -- make
"$orexin" list --json
```

By default, finishing a command releases that task's keep-awake request. Add `--after sleep` to start a 60-second sleep countdown after success. All overlapping requests must succeed, and no other session or rule may still require wakefulness. Releasing a request does not terminate its command.

If “Keep Unlocked” is enabled, authorize it in the app first. The CLI does not show password dialogs. See the [CLI guide](docs/CLI.md) and [execution-plan guide](docs/EXECUTION-PLANS.md) for options, external integrations and plan formats.

## Build from source

Requires **Xcode 26+ and Swift 6**.

```sh
git clone https://github.com/Orxooo/Orexin.git
cd Orexin
swift test --arch arm64 --scratch-path /tmp/orexin-test-build
./scripts/build-app.sh
```

Local builds use the Dev channel by default and skip update checks. For a stable build, set `OREXIN_BUILD_CHANNEL=stable` and provide the public version with `OREXIN_VERSION`.

The output is `/tmp/orexin-dist/Orexin.app`, signed ad hoc by default. Lid-closed operation requires the app and helper to use the same Apple developer certificate:

```sh
OREXIN_SIGN_IDENTITY='Certificate name or SHA-1' ./scripts/build-app.sh
```

Use `OREXIN_BUILD_DIR` and `OREXIN_OUTPUT_DIR` to set build and output directories. CI is configured for Xcode 26.3 on macOS 15 / 26; see [Actions](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml) for results.

## Documentation and feedback

- [Work profiles](docs/WORK-CONFIGURATION.md) · [AppleScript dictionary](Resources/Orexin.sdef) · [Security](SECURITY.md)
- [Report a bug](https://github.com/Orxooo/Orexin/issues/new/choose) · [Discussions](https://github.com/Orxooo/Orexin/discussions) · [Private vulnerability reports](https://github.com/Orxooo/Orexin/security/advisories/new)
- [Contributing](.github/CONTRIBUTING.md) · [Code of conduct](.github/CODE_OF_CONDUCT.md)

Local history and logs are stored in `~/Library/Application Support/Orexin/`. Legacy WakeMac data is not migrated or deleted automatically. Check logs for private information before sharing them.

## License

[GPL-3.0-only](LICENSE) · © 2026 Orxooo. Third-party licenses are listed in [NOTICE](NOTICE).
