# Changelog

[简体中文](docs/changelogs/zh-Hans.md) · [繁體中文](docs/changelogs/zh-Hant.md) · **English** · [日本語](docs/changelogs/ja.md) · [Français](docs/changelogs/fr.md) · [Deutsch](docs/changelogs/de.md) · [Español](docs/changelogs/es.md)

[Back to README](README.md)

See [Releases](https://github.com/Orxooo/Orexin/releases) for downloads and upgrade instructions.

## 1.3.0 · Liquid Glass — 2026-12-22

### New

- Choose **Appearance → Liquid Glass** to follow your Mac’s light or dark appearance. Orexin uses native Liquid Glass on macOS 26 and later and translucent materials on macOS 15.
- The new theme brings Lucide icons, a floating sidebar and redesigned controls to the main window and both menu bar layouts. The English interface now uses shorter labels and adapts to narrow windows.

### Improved

- Activity Log prepares entries in the background and reuses unchanged rows. Alerts load as you scroll. Artwork pauses when it leaves the screen or the app becomes inactive.
- AI Mode and triggers share process scans. Orexin also reuses power and display readings, skips redundant menu updates and saves only changed execution plans. The CLI responds directly to command exits. Pending history writes finish before a normal shutdown.
- Stable builds still check for updates. Dev builds skip those checks and preserve your stable update preferences.

### Fixed

- When several alerts arrive together, only one dialog opens. Choose **Mark All as Read** to clear the unread count without deleting history.

## 1.2.0 · AI Mode — 2026-12-15

- Select **AI Mode** in Work Modes to see which agents are running and which appear busy. Orexin keeps your Mac awake while agents such as Claude Code and Codex work. It releases the AI hold after about two minutes of inactivity and resumes it when work returns. Other tasks can still keep the Mac awake.
- Recognized batch commands such as `claude -p` and `codex exec` keep the Mac awake until they exit. Add your own process or script names for the same behavior.
- Once registered and allowed, the background core runs as a macOS launch agent. macOS can restart the core after a crash. Location and Bluetooth settings now make the core’s separate permissions clearer.
- Automatic rules respond to system events. Orexin avoids sending unchanged status data, reduces duplicate power events in history and removes old task logs once their records are no longer retained.

## 1.1.2 — 2026-12-03

- Lower CPU and memory use while Orexin sits in the menu bar: hidden windows no longer refresh, and status syncs skip unchanged history and notices.
- Commands and the local control interface no longer poll or hold threads while waiting for results.
- The local control socket moved to `~/Library/Application Support/Orexin/Control/`, where other accounts cannot claim it first. After an in-place upgrade from 1.1.1, Orexin keeps using a 1.1.1 core that is still running.
- Fixed a race in which the heartbeat and a mode change could modify the lid-closed helper connection at the same time.
- The source now builds in the Swift 6 language mode, and all modules use Orexin names.

## 1.1.1 — 2026-11-16

- The background core manages work modes, sessions, automatic rules, commands and execution plans after the interface quits.
- Fixed an issue that could prevent the interface from reopening while the core was running.
- During lid-closed work, the core checks the sleep-prevention switch and restores it if switched off. A switch already enabled before work is preserved when Orexin has not changed it.
- Added optional Keychain-backed automatic authorization, disabled by default. The account password is saved only after successful authentication and verification.
- Corrected immediate-sleep feedback. A busy core rejects the sleep request without stopping existing work.

## 1.1.0 — 2026-11-04

### Added

- Choose between cockpit and horizontal menu bar panels in Appearance. Use the arrows to browse shortcuts in the horizontal panel.
- Tron, Zima Blue and Blade Runner 2049 have new artwork that rotates randomly, with different animations for each scene.

### Improved

- Work modes are now Awake and Normal. Configure the screen, lid, screen saver and unlocked-work options as needed. Work Sessions is now Wake Configuration.
- Reorganized the work mode, wake configuration, automatic trigger, automatic teardown and preferences pages, with consistent buttons, switches and status displays.

### Fixed

- Starting a new awake session restores normal brightness after a previous minimum-brightness session.
- Restoring the screen from minimum brightness updates the current work request, so the old setting does not dim it again.
- Fixed Wi-Fi and Bluetooth permission controls when access has already been granted or denied.

## 1.0.5 · Hotfix 4 — 2026-11-02

### Fixed

- Fixed brightness recovery with Esc or the brightness keys on some unlocked Macs.
- Fixed Input Monitoring permission checks and messages. Restoring the screen keeps the work session running.

## 1.0.5 · Hotfix 3 — 2026-10-31

### Added

- Add the default-on “Restore with Esc / brightness keys” option. During desktop work at minimum brightness, Esc or either display brightness key restores the previous brightness without ending work. Select minimum brightness again to reapply dimming.

### Improved

- Synchronize recovery state and Input Monitoring permission hints between the background service and interface, preserving existing wake recovery.

## 1.0.5 · Hotfix 2 — 2026-10-28

### Improved

- Keeping the Mac or display awake and preventing the screen saver do not require a password. Unlocked work reuses valid authorization and checks it again after the process changes.
- Authorization and session-start errors follow the selected language. Older English authorization notices can also be translated without changing their stored history.

### Fixed

- When the background service disconnects briefly, Orexin reconnects and restores active work using its existing approval. Stopped work stays stopped, and commands and plans are not run again.
- Closed-lid work resumes after a brief service interruption. Policy rejections and expired authorization still require attention, and a fresh start restores password protection.

## 1.0.5 · Hotfix 1 — 2026-10-28

### Improved

- Clarified desktop mode and authorization messages. Update checks now recognize stable hotfixes.

### Fixed

- Fixed an error that reported an approved helper as unauthorized. Failed connections can be retried.
- Idle display locking pauses while display sleep prevention is active. Saved idle rules remain unchanged.

## 1.0.5 — 2026-10-27

### Improved

- Closing the lid again or selecting minimum brightness reapplies dimming. Saved screen settings are kept.

### Fixed

- Fixed the screen becoming dark again after opening the lid, waking the display or unlocking during background work. The previous brightness returns while tasks continue.

## 1.0.4 — 2026-10-26

### Improved

- Accessibility authorization now reports its state and opens System Settings. Pointer movement explains why it is waiting or paused.
- Reorganized the trigger rule editor with labeled fields, collapsible advanced options, fixed Save and Cancel actions, and fewer nested borders and scroll areas.

### Fixed

- Fixed session effect switches being overridden by display policy. Screen saver prevention can be turned off independently; enabling it selects a compatible display policy.

## 1.0.3 — 2026-10-25

### Added

- Added Messages & alerts to retain update notices, service errors, expired requests, session-end warnings and thermal-protection messages.
- Added popups for important events and macOS notifications, avoiding duplicate reminders or delayed alerts for conditions that have already recovered.

### Improved

- Check for updates after launch and every 6 hours. Each version triggers only one reminder; downloading and installing updates remains manual.
- Updated the Chinese and English user documentation and screenshots.

## 1.0.2 — 2026-10-22

### Fixed

- Fixed the main window and quick panel failing to close, including the Close menu item and `⌘W`. The menu bar and background tasks continue running after a window closes.

## 1.0.1 — 2026-10-18

### Fixed

- Fixed the menu panel flickering every second, text ghosting and layout jitter while work is running.

## 1.0.0 · Initial Release — 2026-10-18

First stable release.

### Added

- Added a separate background task service so commands and execution plans continue after the interface quits.
- Added JSON execution plans with dependencies, sequential and parallel execution, concurrency limits, failure branches and per-task logs.
- Added cancellation of commands in a plan that have not yet started. Running commands continue; restarting the service does not replay tasks.

### Improved

- Standardized buttons, selectors and switches; fixed card, filter and log layouts; improved narrow-window layouts and keyboard operation.

### Fixed

- Fixed the bundled CLI failing to start the background service.

## 0.3.0 Preview 1 — 2026-10-18

The original ZIP filename contains `0.3.1`. The app inside is `0.3.0 Preview.1` (build 38).

### Added

- Added advanced rules with nested conditions, priorities, sustained matching, cooldowns and trial runs.
- Added power analysis to view system power assertions, identifiable source processes and an event timeline.
- Added work profiles and JSON import/export, with difference previews, merging and replacement. Imported rules and scripts must be enabled locally.
- Added CLI support for work profiles, rule trial runs, power queries and configuration import/export.

### Improved

- Corrected task-management alignment and narrow-window layouts, and fixed Xcode 26.3 compilation errors.

## 0.2.0 Preview — 2026-10-14

### Added

- Added concurrent task management with separate exit codes, logs and keep-awake status for each task.
- Added the bundled `orexin` CLI for running commands, registering external tasks, sending heartbeats and querying status.
- Finishing one task does not affect others. A 60-second sleep countdown can begin when all overlapping requests succeed and no other source still requires wakefulness.
- Added individual request release and a stop-all keep-awake action, without terminating running commands.

### Improved

- Adjusted the task-page layout and completed its text in all seven languages.

## 0.1.0 Preview — 2026-10-12

First public preview.

### Added

- Added background and desktop work modes, timed and conditional sessions, screen brightness controls and display sleep.
- Added automatic triggers, command tasks, thermal and low-battery protection, and local history.
- Added a menu-bar panel, three themes, seven languages and optional click sounds.
- Added update checks for preview releases.
- Released under GPL-3.0-only.

### Fixed

- Fixed repeated sleep requests after timed sessions ended and horizontal shifts when switching certain pages.
