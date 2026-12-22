<p align="center">
  <img src="../../Assets/README/cover.png" width="100%" alt="Orexin：深蓝月蚀与琥珀色光弧，Stay awake. Rest on time.">
</p>

# Orexin

**简体中文** · [繁體中文](README.zh-Hant.md) · [English](../../README.md) · [日本語](README.ja.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md)

[![Release](https://img.shields.io/github/v/release/Orxooo/Orexin?color=56d7df&label=release)](https://github.com/Orxooo/Orexin/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-8ba6b8)
[![CI](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml/badge.svg?branch=main)](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)
[![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-b7c8d6)](../../LICENSE)

**Claude Code 或 Codex 还在工作时，Orexin 会让 Mac 保持唤醒，合盖也能继续运行。**

Orexin 常驻 macOS 菜单栏。除了自动识别 AI 任务，你还可以让 Mac 保持唤醒，直到编译命令执行完毕或文件下载完成。

[下载最新版](https://github.com/Orxooo/Orexin/releases/latest) · [更新记录](../changelogs/zh-Hans.md) · [使用手册](https://github.com/Orxooo/Orexin/wiki)

![Orexin 1.3.0 · Liquid Glass](../../Assets/README/orexin-1.3.0-zh.png)

## 1.3.0 · Liquid Glass

在「主题外观」选择 **Liquid Glass**，界面会跟随系统切换浅色和深色。macOS 26 及以上使用原生液态玻璃，macOS 15 使用半透明材质。

运行记录在后台准备显示内容，新增记录时复用未变化的行。消息列表按需加载，插图滚出可视区域或应用失去焦点后暂停动画。

## AI 模式

1. 打开「工作模式」，点击 **AI 模式**。Orexin 会列出识别到的程序，并标出正在工作的 Agent。如果已有工作会话，请先结束会话。
2. 使用自己的工具时，点击卡片右下角的 **自定义 AI**，填写进程名或脚本名，例如 `my-agent, worker.py`，无需填写路径。自定义程序以及识别到的 `codex exec`、`claude -p` 等单次任务会持续保活，直到进程退出。
3. 需要手动控制时，切换到「唤醒模式」。选择「正常模式」可结束 Orexin 的保活。关闭界面后，后台核心仍会继续监测。

**内置支持**　Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp

Orexin 约每 5 秒检查一次进程，结合启动参数、CPU 活动、子进程和会话文件的修改时间，在本机判断任务状态。交互式 Agent 连续 2 分钟没有活动时，Orexin 会释放该任务的保活请求，检测到新活动后再次保活。长时间等待网络响应可能被判为空闲，需要持续运行时可以选择「唤醒模式」。

AI 模式沿用合盖与锁屏设置。如果已经启用「工作时保持未锁定」并保存账户密码，检测到活动后，Orexin 可能在工作期间自动关闭唤醒密码要求。

## 功能

- **手动控制**　唤醒模式保持系统运行，按需设置屏幕亮度或熄屏、防屏保、临时保持未锁定、合盖运行与磁盘访问。正常模式释放 Orexin 的保活设置。
- **屏幕控制**：亮度降至 0%、正常亮度、按系统时间熄屏，或立即熄屏。重新进入唤醒模式时会恢复正常亮度，工作期间可随时调整。
- **工作会话**：按时长、指定时间、应用或进程退出、下载完成等条件结束。
- **命令与执行计划**：并行运行命令，查看退出码和日志；用 JSON 编排依赖、并发数量和失败分支。
- **自动规则与配置**：按电源、显示器、设备、应用、网络或时间触发；支持嵌套条件、试运行和配置导入导出。
- **保护与提醒**：可启用低电量和高温保护，查看服务异常、会话结束预告和更新提醒；支持系统通知与应用内弹窗，更新由用户手动安装。

提供 Liquid Glass、创、齐马蓝和银翼杀手 2049 四套主题，支持中简、中繁、英、日、法、德、西七种语言。详细说明见 [功能清单](../FEATURES.md)。

## 开始使用

<a id="系统要求"></a>

需要 **Apple Silicon Mac、macOS 15 或更新版本**。

1. 从 [发布页](https://github.com/Orxooo/Orexin/releases/latest) 下载 Apple Silicon 安装包（文件名以 `-arm64.zip` 结尾），解压并将 `Orexin.app` 放入「应用程序」。
2. 选择工作模式。如需合盖运行，请在「偏好设置」中批准辅助服务，然后开启「合盖继续运行」。
3. 如需系统通知，在「消息提醒」中允许通知并发送测试提醒。

安装包使用 **Apple Development 签名，尚未完成 Developer ID 公证**。首次打开被拦截时，核对下载来源后按 macOS「隐私与安全性」提示操作，无需关闭 SIP 或全局 Gatekeeper。

将 ZIP 和发布页的 `SHA256SUMS.txt` 放在同一目录，可校验下载：

```sh
shasum -a 256 -c SHA256SUMS.txt
```

### 升级

本地开发更新从 V1.1.2 Dev 起使用 `scripts/install-local.sh /absolute/path/Orexin.app`。脚本在替换应用前结束后台核心并卸载系统辅助服务，保留旧应用备份。新版首次使用辅助服务时检查连接与协议，遇到失效旧服务会在没有本进程工作租约时重新加载一次。

手动升级时，等待命令和执行计划完成，结束保活，然后退出后台任务服务：

```sh
/Applications/Orexin.app/Contents/Helpers/orexin service-stop
```

再退出 Orexin，替换应用并重新打开。旧版没有 `service-stop` 命令时，可以跳过停止服务的步骤。现有偏好、记录和日志会保留，旧任务不会重放。

### 使用注意

- “工作时保持未锁定”是可选设置，需要账户认证。它会在本次工作期间关闭唤醒密码要求，结束后恢复即时密码保护。在“偏好设置 → 核心与授权”中，“记住账户密码，自动授权”默认关闭。启用后，Orexin 仅在认证成功并完成核验后，将密码保存在本机 macOS 钥匙串，不通过 iCloud 同步；关闭后删除保存的密码。没有保存密码时，每次新工作需要输入密码；保存的密码未通过认证时会删除，并允许一次手动重试。Orexin 不会解锁已锁定的 Mac。
- 亮度 0% 与熄屏不同。依赖显示器的截图或界面自动化可能在熄屏后受影响。
- 恢复正常模式只释放 Orexin 的保活，其他应用仍可能阻止休眠。
- 高温保护依据 macOS 的温度压力等级，不提供摄氏温度；降温后不会自动重启已停止的工作。
- 辅助服务断线导致工作结束时，可以先切换到「正常模式」，然后在「偏好设置 → 核心与授权」中重启核心，最后重新开始工作。
- 修改会话或规则通知设置、首次允许系统通知后，需要重启核心才能应用这些设置。

## 任务管理与 CLI

后台核心管理手动工作模式、定时会话、自动规则、命令和执行计划，退出界面后继续运行。快捷键和 AppleScript 分发仍由界面提供，需要界面进程运行。核心重启后不会重放之前的工作；未完成任务记为失联。

内置 CLI 位于应用包中，无需另行安装：

```sh
orexin=/Applications/Orexin.app/Contents/Helpers/orexin
"$orexin" service-start
"$orexin" run --title Build -- make
"$orexin" list --json
```

默认在命令结束后释放该任务的保活。加上 `--after sleep`，可在成功后进入 60 秒休眠倒计时；需要所有重叠请求成功，且没有其他会话或规则仍在保活。释放保活不会终止命令。

“工作时保持未锁定”的授权需先在界面完成，CLI 不会弹出密码窗口。参数、外部任务接入和计划格式见 [CLI 指南](../CLI.md) 与 [执行计划指南](../EXECUTION-PLANS.md)。

## 从源码构建

需要 **Xcode 26+、Swift 6**。

```sh
git clone https://github.com/Orxooo/Orexin.git
cd Orexin
swift test --arch arm64 --scratch-path /tmp/orexin-test-build
./scripts/build-app.sh
```

输出为 `/tmp/orexin-dist/Orexin.app`，本地默认构建 Dev 渠道，默认使用 ad hoc 签名。GitHub 公开稳定版使用 `OREXIN_BUILD_CHANNEL=stable`；可用 `OREXIN_VERSION` 指定版本号。合盖服务要求主程序和辅助服务使用同一 Apple 开发者证书：

```sh
OREXIN_SIGN_IDENTITY='证书名称或 SHA-1' ./scripts/build-app.sh
```

可用 `OREXIN_BUILD_DIR`、`OREXIN_OUTPUT_DIR` 指定构建与输出目录。CI 配置为 Xcode 26.3、macOS 15 / 26，运行结果见 [Actions](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)。

## 文档与反馈

- [工作配置](../WORK-CONFIGURATION.md) · [AppleScript 词典](../../Resources/Orexin.sdef) · [安全说明](../../SECURITY.md)
- [报告问题](https://github.com/Orxooo/Orexin/issues/new/choose) · [讨论](https://github.com/Orxooo/Orexin/discussions) · [私密漏洞报告](https://github.com/Orxooo/Orexin/security/advisories/new)
- [贡献指南](../../.github/CONTRIBUTING.md) · [行为准则](../../.github/CODE_OF_CONDUCT.md)

本地记录与日志位于 `~/Library/Application Support/Orexin/`。旧 WakeMac 数据不会自动迁移或删除，分享日志前请检查私人信息。

## 许可

[GPL-3.0-only](../../LICENSE) · © 2026 Orxooo。第三方资源许可见 [NOTICE](../../NOTICE)。
