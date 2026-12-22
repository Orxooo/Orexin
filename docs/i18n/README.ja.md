<p align="center">
  <img src="../../Assets/README/cover.png" width="100%" alt="Orexin：深い青の月食と琥珀色の光の弧。必要な間は起きて、時間になったら休む。">
</p>

# Orexin

[简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [English](../../README.md) · **日本語** · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md)

[![リリース](https://img.shields.io/github/v/release/Orxooo/Orexin?color=56d7df&label=release)](https://github.com/Orxooo/Orexin/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-8ba6b8)
[![CI](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml/badge.svg?branch=main)](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)
[![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-b7c8d6)](../../LICENSE)

**Claude Code や Codex の処理中は Mac のスリープを防ぎます。蓋を閉じたままでも作業を続けられます。**

Orexin は macOS のメニューバーに常駐します。AI の動作に合わせてスリープを制御したり、ビルドコマンドの終了やダウンロードの完了まで Mac を起動状態に保ったりできます。

[最新版をダウンロード](https://github.com/Orxooo/Orexin/releases/latest) · [変更履歴](../changelogs/ja.md) · [利用ガイド](https://github.com/Orxooo/Orexin/wiki)

![Orexin 1.3.0 · Liquid Glass](../../Assets/README/orexin-1.3.0-en.png)

## 1.3.0 · Liquid Glass

「テーマと外観」で **Liquid Glass** を選ぶと、Mac のライトモードとダークモードに連動します。macOS 26 以降ではネイティブの Liquid Glass、macOS 15 では半透明の素材を使います。

履歴の表示処理をバックグラウンドに移し、変更のない行を再利用します。通知はスクロールに合わせて読み込み、画面外や非アクティブ時はアニメーションを停止します。

## AI モード

1. 「作業モード」で **AI モード** を選ぶと、検出したエージェントと処理中のエージェントを確認できます。実行中の作業セッションは先に終了してください。
2. 独自のツールを追加するには、カード右下の **カスタマイズ** で `my-agent, worker.py` のようにパスを含めずにプロセス名やスクリプト名を入力します。登録したツールや、単発の実行と認識された `codex exec`、`claude -p` などは、プロセス終了までスリープを防ぎます。
3. 手動で制御するには「スリープ防止モード」、Orexin のスリープ防止を解除するには「通常モード」を選びます。画面を閉じてもバックグラウンドのコアが監視を続けます。

**標準対応**　Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp

Orexin は約 5 秒ごとにプロセスを確認し、起動引数、CPU の使用状況、子プロセス、セッションファイルの更新時刻から Mac 上で動作を推定します。対話型エージェントの動作が 2 分間途絶えると、そのエージェントのスリープ防止を解除し、再び動作を検出すると再開します。長い通信待ちはアイドル状態と判定されることがあるため、処理を中断したくない場合は「スリープ防止モード」を選んでください。

AI モードにも蓋とロックの設定が適用されます。「作業中はロックしない」を有効にしてパスワードを保存している場合、動作を検出すると作業中のスリープ解除時にパスワードを求めない設定に自動で切り替わることがあります。

## 機能

- **手動操作** スリープ防止モードでは Mac を動作させ、画面、蓋、スクリーンセーバー、ロックを必要に応じて設定できます。通常モードでは Orexin のスリープ防止を解除します。
- **画面の制御：** 最小または通常の明るさ、システム設定の消灯時間、即時消灯を選べます。最小の明るさを使った後、新たにスリープ防止を始めると通常の明るさに戻ります。
- **作業セッション：** 一定時間の経過、指定時刻、アプリやプロセスの終了、ダウンロードの完了などを条件に終了できます。
- **コマンドと実行プラン：** コマンドを並列実行し、終了コードやログを確認できます。JSON で依存関係、同時実行数の上限、失敗時の分岐を定義できます。
- **自動ルールとプロファイル：** 電源、ディスプレイ、デバイス、アプリ、ネットワーク、時刻を条件に作業を開始できます。条件の入れ子、試行実行、設定のインポートとエクスポートに対応します。
- **保護と通知：** バッテリー残量低下や熱負荷に対する保護を任意で有効にできます。サービスの異常、セッション終了の予告、アップデートの案内を、システム通知やアプリ内ポップアップで受け取れます。アップデートは手動でインストールします。

Liquid Glass、トロン、ジーマ・ブルー、ブレードランナー 2049 の 4 つのテーマを用意し、簡体字中国語、繁体字中国語、英語、日本語、フランス語、ドイツ語、スペイン語の 7 言語に対応しています。詳しくは[機能一覧](../FEATURES.md)をご覧ください。

## 使い始める

<a id="系统要求"></a>

**Apple Silicon 搭載 Mac と macOS 15 以降**が必要です。

1. [リリースページ](https://github.com/Orxooo/Orexin/releases/latest)から Apple Silicon 用パッケージ（ファイル名の末尾が `-arm64.zip`）をダウンロードして展開し、`Orexin.app` を「アプリケーション」に移動します。
2. 作業モードを選びます。蓋を閉じて使う場合は「環境設定」でヘルパーを承認して「閉じたまま動作」をオンにします。
3. システム通知を受け取る場合は、「メッセージと通知」で通知を許可し、テスト通知を送信します。

パッケージは **Apple Development 証明書で署名されていますが、Developer ID による公証は未完了**です。初回起動がブロックされた場合は、ダウンロード元を確認したうえで、macOS の「プライバシーとセキュリティ」の案内に従ってください。SIP や Gatekeeper をシステム全体で無効にする必要はありません。

ダウンロードしたファイルを検証するには、ZIP とリリースページの `SHA256SUMS.txt` を同じディレクトリに置いて実行します。

```sh
shasum -a 256 -c SHA256SUMS.txt
```

### アップグレード

コマンドと実行プランが完了するのを待ち、すべてのスリープ防止要求を終了してから、バックグラウンドタスクサービスを停止します。

```sh
/Applications/Orexin.app/Contents/Helpers/orexin service-stop
```

続いて Orexin を終了し、アプリを置き換えて再度開きます。旧バージョンに `service-stop` コマンドがない場合は、サービスの停止手順を省略してください。既存の設定、履歴、ログは保持され、古いタスクが再実行されることはありません。

### 使用上の注意

- 「作業中はロックしない」は任意の設定で、アカウント認証が必要です。作業中はスリープ解除時のパスワード要求を無効にし、終了後は即時パスワード保護に戻します。「設定 → コアと認証」の「アカウントのパスワードを保存して自動認証」は既定でオフです。有効にすると、認証と検証の成功後にのみパスワードをこの Mac のキーチェーンに保存します。iCloud では同期しません。オフにすると保存したパスワードを削除します。保存したパスワードがない場合は新しい作業ごとに入力を求めます。保存したパスワードが拒否された場合は削除し、手動で一度だけ再試行できます。ロック済みの Mac を解除することはできません。
- 明るさ 0% と画面の消灯は異なります。画面の状態に依存するスクリーンショットや UI 自動操作は、消灯によって影響を受ける場合があります。
- 「通常モード」に戻すと、Orexin のスリープ防止要求だけが解除されます。他のアプリが引き続きスリープを妨げる場合があります。
- 熱保護は macOS の熱負荷レベルに基づいて動作し、摂氏温度は表示しません。温度が下がっても、停止した作業は自動で再開しません。
- ヘルパーサービスの接続が切れて作業が終了した場合は、「通常モード」に切り替え、「設定 → コアと認証」でコアを再起動してから作業を再開してください。
- セッションやルールの通知設定を変更した後、または初めてシステム通知を許可した後は、コアを再起動して設定を反映してください。

## タスク管理と CLI

バックグラウンドコアが手動の作業モード、タイマー付きセッション、自動ルール、コマンド、実行プランを管理し、画面を終了しても実行を続けます。ホットキーと AppleScript のディスパッチには GUI プロセスが必要です。コアの再起動後に以前の作業は再実行しません。未完了のタスクは接続喪失として記録します。

CLI はアプリに同梱されており、別途インストールする必要はありません。

```sh
orexin=/Applications/Orexin.app/Contents/Helpers/orexin
"$orexin" service-start
"$orexin" run --title Build -- make
"$orexin" list --json
```

既定では、コマンドの終了後にそのタスクのスリープ防止要求を解除します。`--after sleep` を付けると、成功後にスリープまでの 60 秒間のカウントダウンを開始できます。同時期に重なる要求がすべて成功し、他のセッションやルールがスリープを防止していないことが条件です。スリープ防止要求を解除しても、コマンドは終了しません。

「作業中はロックしない」の認証は、あらかじめアプリの画面で済ませる必要があります。CLI ではパスワード入力画面を表示しません。オプション、外部タスクとの連携、プランの形式については、[CLI ガイド](../CLI.md)と[実行プランガイド](../EXECUTION-PLANS.md)をご覧ください。

## ソースからビルドする

**Xcode 26+ と Swift 6** が必要です。

```sh
git clone https://github.com/Orxooo/Orexin.git
cd Orexin
swift test --arch arm64 --scratch-path /tmp/orexin-test-build
./scripts/build-app.sh
```

ローカルビルドは既定で Dev チャンネルを使用します。安定版のビルドには `OREXIN_BUILD_CHANNEL=stable` を設定し、公開バージョンを `OREXIN_VERSION` で指定します。

出力先は `/tmp/orexin-dist/Orexin.app` で、既定ではアドホック署名を使用します。蓋を閉じた状態で動作させるには、アプリ本体とヘルパーサービスを同じ Apple 開発者証明書で署名する必要があります。

```sh
OREXIN_SIGN_IDENTITY='Certificate name or SHA-1' ./scripts/build-app.sh
```

`OREXIN_BUILD_DIR` と `OREXIN_OUTPUT_DIR` で、ビルド先と出力先のディレクトリを指定できます。CI は Xcode 26.3、macOS 15 / 26 を対象に設定されています。実行結果は [Actions](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml) で確認できます。

## ドキュメントとフィードバック

- [作業プロファイル](../WORK-CONFIGURATION.md) · [AppleScript 辞書](../../Resources/Orexin.sdef) · [セキュリティについて](../../SECURITY.md)
- [問題を報告](https://github.com/Orxooo/Orexin/issues/new/choose) · [ディスカッション](https://github.com/Orxooo/Orexin/discussions) · [脆弱性を非公開で報告](https://github.com/Orxooo/Orexin/security/advisories/new)
- [貢献ガイド](../../.github/CONTRIBUTING.md) · [行動規範](../../.github/CODE_OF_CONDUCT.md)

ローカルの履歴とログは `~/Library/Application Support/Orexin/` に保存されます。旧 WakeMac のデータは、自動で移行・削除されません。ログを共有する前に、個人情報が含まれていないか確認してください。

## ライセンス

[GPL-3.0-only](../../LICENSE) · © 2026 Orxooo。サードパーティ製リソースのライセンスは [NOTICE](../../NOTICE) に記載しています。
