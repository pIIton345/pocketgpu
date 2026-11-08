# PocketGPU

[English](README.md) | 日本語

README を読んでくれてありがとう。鶴田です。

この PocketGPU はスマホのスペックは高いけどグラボが乗っていない PC を使っている人向けで、ケーブルで PC とスマホを繋げたら GPU 処理をスマホが代わりに処理してくれるツールです。

Windows と Linux の Vulkan ドライバとして動作します。DirectX と OpenGL のアプリは DXVK・vkd3d・zink 経由で動きます。スマホは iPhone と Android に対応しています。

[Claude Code](https://claude.com/claude-code) で開発しました。コードの大部分は Claude と共同で書いています。

- テスター向けのセットアップ・修復スクリプト：[`setup`](setup)（[tsurutanmen/pocketgpu-setup](https://github.com/tsurutanmen/pocketgpu-setup) と同じ内容）
- Discord：https://discord.gg/F3Mk8DBxqQ
- ライセンス：Apache-2.0（`mc/pumpkin-ios` のみ GPL-3.0）

## スクリーンショット

iPhone が PC の Vulkan GPU の 1 つとして認識されます。

![vklist に PC の GPU と並んで iPhone 17 Pro の GPU が表示されている](docs/img/gpu_list.png)

| Unigine Heaven（DirectX 11・DXVK 経由） | 0 A.D.（Vulkan） |
| --- | --- |
| ![iPhone の GPU で描画した Unigine Heaven](docs/img/heaven.png) | ![iPhone の GPU で描画した 0 A.D.](docs/img/0ad.png) |

## 使い方

1. [Releases](https://github.com/tsurutanmen/pocketgpu/releases) から `PocketGPU-*-windows.zip` をダウンロードして展開します。
2. iPhone は `RpcServer-*.ipa` を自分の Apple ID でインストールします（AltStore・Impactor・iloader・xtool のいずれか）。Android は `android/pocketgpu.apk` をインストールします。
3. スマホを PC に接続して `Setup-PocketGPU.cmd` を実行します。あとはゲームの `.exe` を `Run-on-iPhone-GPU.cmd` にドラッグするだけです。

## 別途インストールが必要なもの

以下はこのリポジトリに含まれていません。Apple・LunarG・Microsoft などが配布しているものです。キットの `Setup-PocketGPU.cmd` がインストール済みかを確認し、winget でのインストールを提案します。

| 用途 | 必要なもの | 入手先 |
| --- | --- | --- |
| Windows で iPhone を使う | Apple の USB ドライバと Apple Mobile Device Service | Microsoft Store の [Apple Devices](https://apps.microsoft.com/detail/9np83lwlpz9k) または [iTunes](https://www.apple.com/itunes/) |
| Windows | Vulkan ローダー `vulkan-1.dll`（64 ビット・32 ビット） | LunarG の [Vulkan Runtime](https://vulkan.lunarg.com/sdk/home) |
| Windows | Visual C++ ランタイム | [vc_redist.x64.exe](https://aka.ms/vs/17/release/vc_redist.x64.exe) |
| iPhone | 自分の Apple ID でアプリをインストールするツール | [AltStore](https://altstore.io)・[Impactor](https://github.com/khcrysalis/Impactor/releases)・[iloader](https://github.com/nab138/iloader/releases)・[xtool](https://github.com/xtool-org/xtool) のいずれか |
| Android | adb | [Android platform-tools](https://developer.android.com/tools/releases/platform-tools) |
| Linux で iPhone を使う | usbmuxd | 各ディストリビューションのパッケージ |

## 構成

| フォルダ | 内容 |
| --- | --- |
| `vk/icd` | PC 用の Vulkan ドライバ（ICD）。Vulkan の命令をスマホへ送信する |
| `vk/remote` | スマホの GPU で命令を実行するサーバー（`server.c`。Android 用にもビルド可能） |
| `vk/tests` | Vulkan と DirectX 9〜12 の小さなテストプログラム |
| `vk/tools` | 計測・デバッグ用のツール |
| `vk/third_party` | bcdec・lz4・stb_image |
| `Sources` | iPhone アプリ（PocketGPU）とカメラ専用アプリ（PocketCam） |
| `android` | Android アプリ（Java）。`vk/remote` のサーバーを同梱する |
| `pc` | PC 用ツール：キットの作成・USB の中継・iPhone のログと状態の表示 |
| `pc/kit`, `pc/kit_linux` | Windows 版と Linux 版のキットに入るスクリプト |
| `pc/app` | Windows アプリ `PocketGPU.exe`（C#・WPF） |
| `pc/cam` | Windows 用のカメラ受信・仮想カメラ・インストーラー |
| `pc/audio` | Windows 用のマイク受信 |
| `pc/livecap` | リアルタイム字幕 |
| `pc/linux_media` | Linux 用のカメラ・マイク受信 |
| `pc/opengl` | OpenGL 追加パック。Mesa の zink で OpenGL アプリを動かす |
| `win` | ゲームやサンプルをスマホの GPU で動かすテスト用スクリプト |
| `mc` | iPhone アプリ内で Pumpkin（Minecraft サーバー）を動かすための部品（任意） |
| `patches` | llama.cpp と whisper.cpp 用のパッチ |
| `ci`, `.github/workflows`, `codemagic.yaml` | ビルド用スクリプト |
| `setup` | キットのセットアップ・修復スクリプトとそのテスト。tsurutanmen/pocketgpu-setup と同じ内容 |
| `server/kit-worker` | キットの配布・更新・テスターのログ受信を行う Cloudflare Worker |
| `server/discord` | Discord の bot と、キット配布・更新公開用のスクリプト |
| `docs` | 計画とテストのメモ（日本語） |
| `docs/kit` | テスター向けのインストール手順・FAQ・調査メモ（日本語と英語） |

## ビルド方法

| 対象 | コマンド | 必要なもの |
| --- | --- | --- |
| Windows 用ドライバとツール | `vk/build_win.sh <out>` | zig（`zig cc`）。Visual Studio は不要 |
| Linux 用ドライバ（WSL・Steam Deck を含む） | `vk/build_linux.sh <out>` | gcc と Vulkan のヘッダー |
| Android 用サーバー | `vk/build_android.sh <out>` | Android NDK。Android Studio は不要 |
| Android アプリ（`.apk`） | `android/build_apk.sh` | Android SDK の build-tools 35 と platform 34・JDK 17。Gradle は不要。`PGPU_SERVER_DIR` に上でビルドしたサーバーの場所を指定する |
| iPhone アプリ（未署名の `.ipa`） | `ci/build_ios.sh` | macOS と Xcode 26.3。Codemagic か `ios.yml` のワークフローで実行する |
| Windows アプリ | `pc/app/build.cmd` | Windows 標準の C# コンパイラ（.NET Framework 4.8） |
| Windows 用カメラ・マイク・字幕 | `pc/cam/build.sh`, `pc/audio/build.sh`, `pc/livecap/build.sh` | zig |
| iPhone アプリ用の Pumpkin | `ci/build_pumpkin_ios.sh` | Rust。`MINECRAFT=true` の場合のみ |
| テスター 1 人分の Windows 版キット | `python pc/make_kit.py <name>` | 上でビルドしたドライバとアプリ。`PGKIT_UPDATE_URL` に自分の更新サーバーを指定する |
| Linux 版キット | `python pc/make_linux_kit.py <name>` | zig。Linux 用のカメラ・マイク受信もビルドする |
| 更新サーバー | `server/kit-worker` で `npx wrangler deploy` | Cloudflare のアカウント。`wrangler.toml` の `YOUR-...` を自分の値に書き換える |

## テスター

- Toasty~ (`bl7ck_ic3`)
- BerBP (`berbp_but_now_its_benny`)
- Brewmasters (`brewmaegger_s2`)
- Josetruco1425 (`josetruco1425`)
- PabloC557 (`remythemice557`)
- ぴとん345 (`piton345`)
- Aurora (`tranzide`)
- 시유 (`seeu0001`)
- StarBite (`iwannabitestars`)
- Hi (`balzer0699`)

## ライセンス

| 対象 | ライセンス |
| --- | --- |
| 下記以外のすべて | Apache-2.0（`LICENSE`） |
| `setup` | MIT（`setup/LICENSE`） |
| `mc/pumpkin-ios` | GPL-3.0（`mc/pumpkin-ios/LICENSE`）。`MINECRAFT=true` でビルドした iPhone アプリは Pumpkin を含むため全体が GPL-3.0 になる |
| `vk/third_party/bcdec` | MIT または Unlicense |
| `vk/third_party/lz4` | BSD-2-Clause |
| `vk/third_party/stb` | MIT またはパブリックドメイン |

このリポジトリに含まれず、ビルド時に取得するもの：MoltenVK（Apache-2.0）・llama.cpp（MIT）・whisper.cpp（MIT）・DXVK（zlib。キットは dxvk-macOS の async 1.10.3 を使用）・vkd3d-proton 3.0.1（LGPL-2.1。DirectX 12 のテスト用）・mesa-dist-win の Mesa 26.2.4（MIT。`pc/opengl` 用）・Pumpkin（GPL-3.0）。
