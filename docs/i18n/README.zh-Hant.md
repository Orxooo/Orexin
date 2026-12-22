<p align="center">
  <img src="../../Assets/README/cover.png" width="100%" alt="Orexin：深藍月蝕與琥珀色光弧。工作時保持喚醒，完成後適時休息。">
</p>

# Orexin

[简体中文](README.zh-Hans.md) · **繁體中文** · [English](../../README.md) · [日本語](README.ja.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md)

[![Release](https://img.shields.io/github/v/release/Orxooo/Orexin?color=56d7df&label=release)](https://github.com/Orxooo/Orexin/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-8ba6b8)
[![CI](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml/badge.svg?branch=main)](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)
[![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-b7c8d6)](../../LICENSE)

**Claude Code 或 Codex 還在工作時，Orexin 會讓 Mac 保持喚醒，闔蓋也能繼續執行。**

Orexin 常駐 macOS 選單列。除了自動辨識 AI 任務，你還可以讓 Mac 保持喚醒，直到編譯指令執行完畢或檔案下載完成。

[下載最新版](https://github.com/Orxooo/Orexin/releases/latest) · [更新記錄](../changelogs/zh-Hant.md) · [使用手冊](https://github.com/Orxooo/Orexin/wiki)

![Orexin 1.3.0 · Liquid Glass](../../Assets/README/orexin-1.3.0-zh.png)

## 1.3.0 · Liquid Glass

在「主題外觀」選擇 **Liquid Glass**，介面會跟隨系統切換淺色與深色。macOS 26 以上使用原生液態玻璃，macOS 15 使用半透明材質。

執行記錄在背景處理，只更新有變動的項目。訊息會隨捲動載入。插圖離開可視區域或切換到其他應用程式時，動畫會暫停。

## AI 模式

1. 開啟「工作模式」，點選 **AI 模式**。Orexin 會列出偵測到的程式，並標示正在工作的 Agent。如有進行中的工作階段，請先結束。
2. 使用自己的工具時，點選卡片右下角的 **自訂 AI**，輸入程序名稱或指令碼名稱，例如 `my-agent, worker.py`，無需輸入路徑。自訂程式以及辨識到的 `codex exec`、`claude -p` 等單次任務會讓 Mac 保持喚醒，直到程序結束。
3. 如需手動控制，請切換至「喚醒模式」。選擇「正常模式」可解除 Orexin 的防睡眠設定。關閉介面後，背景核心仍會繼續監測。

**內建支援**　Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp

Orexin 約每 5 秒檢查一次程序，依據啟動參數、CPU 活動、子程序和工作階段檔案的修改時間，在本機判斷任務狀態。互動式 Agent 連續 2 分鐘沒有活動時，Orexin 會解除該任務的防睡眠要求，偵測到新活動後再次保持喚醒。長時間等待網路回應可能被判定為閒置，需要持續執行時可以選擇「喚醒模式」。

AI 模式沿用闔蓋與鎖定設定。若已啟用「工作時保持未鎖定」並儲存帳號密碼，偵測到活動後，Orexin 可能在工作期間自動關閉喚醒時的密碼要求。

## 功能

- **手動控制**　喚醒模式讓系統保持執行，可按需設定螢幕、闔蓋、防止螢幕保護程式和保持未鎖定；正常模式會解除 Orexin 的防休眠設定。
- **螢幕控制**：可使用最暗亮度、正常亮度、系統的熄屏時間或立即熄屏。上次使用最暗亮度後，新工作會恢復正常亮度。
- **工作階段**：依持續時間、指定時間、應用程式或程序結束、下載完成等條件結束。
- **命令與執行計畫**：並行執行命令，查看結束代碼和日誌；用 JSON 編排相依關係、並行數量和失敗分支。
- **自動規則與設定**：依電源、顯示器、裝置、應用程式、網路或時間觸發；支援巢狀條件、試執行及設定匯入匯出。
- **保護與提醒**：可啟用低電量和高溫保護，查看服務異常、工作階段結束預告和更新提醒；支援系統通知與應用程式內彈出提示，更新由使用者手動安裝。

提供 Liquid Glass、創、齊馬藍和銀翼殺手 2049 四套主題，支援簡體中文、繁體中文、英文、日文、法文、德文和西班牙文七種語言。詳細說明見[功能清單](../FEATURES.md)。

## 開始使用

需要 **Apple Silicon Mac、macOS 15 或更新版本**。

1. 從[發布頁](https://github.com/Orxooo/Orexin/releases/latest)下載 Apple Silicon 安裝套件（檔名以 `-arm64.zip` 結尾），解壓縮並將 `Orexin.app` 放入「應用程式」。
2. 選擇工作模式。如需闔蓋執行，請在「偏好設定」中核准輔助服務，再開啟「闔上螢幕後繼續執行」。
3. 如需系統通知，請在「訊息提醒」中允許通知並傳送測試提醒。

安裝套件使用 **Apple Development 簽署，尚未完成 Developer ID 公證**。首次開啟遭阻擋時，請核對下載來源，再依 macOS「隱私權與安全性」提示操作，無需關閉 SIP 或全域 Gatekeeper。

將 ZIP 和發布頁的 `SHA256SUMS.txt` 放在同一目錄，即可驗證下載：

```sh
shasum -a 256 -c SHA256SUMS.txt
```

### 升級

等待命令和執行計畫完成，結束所有保持喚醒的請求，然後停止背景任務服務：

```sh
/Applications/Orexin.app/Contents/Helpers/orexin service-stop
```

再結束 Orexin，替換應用程式並重新開啟。若舊版沒有 `service-stop` 命令，可略過停止服務這一步。現有偏好設定、記錄和日誌會保留，舊任務不會重新執行。

### 使用注意事項

- 「工作時保持未鎖定」為選用設定，需要帳號認證。它會在本次工作期間關閉喚醒密碼要求，結束後恢復即時密碼保護。在「偏好設定 → 核心與授權」中，「記住帳號密碼，自動授權」預設關閉。啟用後，Orexin 僅在認證成功並完成驗證後，將密碼儲存在本機 macOS 鑰匙圈，不透過 iCloud 同步；關閉後刪除儲存的密碼。未儲存密碼時，每次新工作需要輸入密碼；儲存的密碼未通過認證時會刪除，並允許一次手動重試。Orexin 不會解鎖已鎖定的 Mac。
- 亮度 0% 與關閉顯示器不同。依賴顯示器的螢幕截圖或介面自動化可能在顯示器關閉後受到影響。
- 切換至「正常模式」只會釋放 Orexin 的保持喚醒請求，其他應用程式仍可能阻止睡眠。
- 高溫保護依據 macOS 的溫度壓力等級，不提供攝氏溫度；降溫後不會自動重新啟動已停止的工作。
- 輔助服務斷線導致工作結束時，可先切換至「正常模式」，再於「偏好設定 → 核心與授權」重新啟動核心，然後再次開始工作。
- 修改工作階段或規則通知設定、首次允許系統通知後，需要重新啟動核心才能套用這些設定。

## 任務管理與 CLI

背景核心管理手動工作模式、定時工作階段、自動規則、命令和執行計畫，結束介面後繼續執行。快速鍵和 AppleScript 分派仍由介面提供，需要介面程序執行。核心重新啟動後不會重播先前的工作；未完成任務會標記為失聯。

內建 CLI 位於應用程式套件中，無需另外安裝：

```sh
orexin=/Applications/Orexin.app/Contents/Helpers/orexin
"$orexin" service-start
"$orexin" run --title Build -- make
"$orexin" list --json
```

預設在命令結束後釋放該任務的保持喚醒請求。加上 `--after sleep`，可在成功後進入 60 秒睡眠倒數；所有時間重疊的請求都必須成功，且沒有其他工作階段或規則仍需要保持喚醒。釋放保持喚醒請求不會終止命令。

「工作時保持未鎖定」的授權需先在介面完成，CLI 不會顯示密碼視窗。參數、外部任務整合及計畫格式見 [CLI 指南](../CLI.md)與[執行計畫指南](../EXECUTION-PLANS.md)。

## 從原始碼建置

需要 **Xcode 26+、Swift 6**。

```sh
git clone https://github.com/Orxooo/Orexin.git
cd Orexin
swift test --arch arm64 --scratch-path /tmp/orexin-test-build
./scripts/build-app.sh
```

本機建置預設使用 Dev 渠道；公開穩定版使用 `OREXIN_BUILD_CHANNEL=stable`，並以 `OREXIN_VERSION` 指定公開版本號。

輸出為 `/tmp/orexin-dist/Orexin.app`，預設使用 ad hoc 簽署。闔蓋服務要求主程式和輔助服務使用相同的 Apple 開發者憑證：

```sh
OREXIN_SIGN_IDENTITY='憑證名稱或 SHA-1' ./scripts/build-app.sh
```

可用 `OREXIN_BUILD_DIR`、`OREXIN_OUTPUT_DIR` 指定建置與輸出目錄。CI 設定為 Xcode 26.3、macOS 15 / 26，執行結果見 [Actions](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)。

## 文件與意見回饋

- [工作設定](../WORK-CONFIGURATION.md) · [AppleScript 詞典](../../Resources/Orexin.sdef) · [安全說明](../../SECURITY.md)
- [回報問題](https://github.com/Orxooo/Orexin/issues/new/choose) · [討論](https://github.com/Orxooo/Orexin/discussions) · [私密漏洞回報](https://github.com/Orxooo/Orexin/security/advisories/new)
- [貢獻指南](../../.github/CONTRIBUTING.md) · [行為準則](../../.github/CODE_OF_CONDUCT.md)

本機記錄與日誌位於 `~/Library/Application Support/Orexin/`。舊 WakeMac 資料不會自動遷移或刪除，分享日誌前請檢查私人資訊。

## 授權

[GPL-3.0-only](../../LICENSE) · © 2026 Orxooo。第三方資源授權見 [NOTICE](../../NOTICE)。
