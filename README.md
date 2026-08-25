# dev-menubar

*[English](README.en.md)*

Homebrew(本体 / formula / cask)と npm(本体 / グローバルパッケージ)の更新を
1つのアイコンでまとめて監視し、ワンクリックでupgradeできる常駐アプリ。
[homebrew-menubar](https://github.com/n0r1h0/homebrew-menubar) と
[npm-menubar](https://github.com/n0r1h0/npm-menubar) を1つのアプリに統合したもの。

外部の常駐ツール(SwiftBar等)には依存せず、SwiftUIの`MenuBarExtra`で作った単体の
macOSアプリ(`DevMenuBar.app`)として動作する。

## ダウンロード

ビルドせずに使いたい場合は、[Releases](https://github.com/n0r1h0/dev-menubar/releases)
から最新版の `DevMenuBar-*.zip` をダウンロードして展開し、
`DevMenuBar.app` を `/Applications` に移動するだけで使える。

配布物はApple公証を受けていないため、初回起動時にGatekeeperが
「開発元を確認できないため開けません」と表示することがある。その場合は
Finderでアプリを右クリックして「開く」を選ぶか、以下のコマンドで
隔離属性を外してから起動する。

```sh
xattr -cr /Applications/DevMenuBar.app
```

## 構成

Swift Package Manager製。Xcodeプロジェクトは使わず、`swift build` の成果物を
スクリプトで `.app` バンドルに詰めている。

```
Package.swift
Sources/DevMenuBar/
  DevMenuBarApp.swift        # @main、MenuBarExtra + Settingsシーン
  BrewMonitor.swift          # brew/gitを実行してチェック・アップグレードする本体ロジック
  NpmMonitor.swift           # npm(またはVolta/nvm/fnm経由)をチェック・アップグレードする本体ロジック
  BrewCategory.swift         # core/formula/caskの列挙型
  NpmCategory.swift          # npmCore/packagesの列挙型
  BrewSettingsStore.swift    # Homebrew側のUserDefaults read/write
  NpmSettingsStore.swift     # npm側のUserDefaults read/write
  LoginItemManager.swift     # ログイン項目登録(SMAppService)
  MenuBarLabelView.swift     # ステータスバーに出すラベル(アイコン+件数)
  MenuBarContentView.swift   # ドロップダウンメニューの中身(Homebrewセクション+npmセクション)
  SettingsView.swift         # 環境設定ウィンドウ(全般 / Homebrewサブタブ / npmサブタブ)
  Localization.swift         # 日本語/English の文字列テーブルと現在言語の管理
Scripts/build-app.sh         # ビルド + .appバンドル化 + ad-hoc署名
```

## 仕組み

- Homebrewとnpmはそれぞれ独立したロジック(`BrewMonitor` / `NpmMonitor`)で
  バックグラウンドチェックを行う。チェック頻度・auto/manual設定も
  Homebrew側3種別(本体/Formula/Cask)・npm側2種別(本体/グローバルパッケージ)で
  それぞれ独立して設定できる。
- ステータスバーには🔧アイコン1つだけを表示する。
  - 平常時: 🔧
  - Homebrew本体またはnpm本体に更新がある: 🔧!
  - Formula/Cask/グローバルパッケージに更新がある: 🔧 3 のように合計件数を表示
  - チェック実行中: アイコンがグラデーションで滑らかに明滅する
- ドロップダウンメニューは「Homebrew」セクションと「npm」セクションに分かれ、
  各セクション内は元のアプリと同じ操作(個別upgrade・すべて更新)ができる。除外
  (「すべて更新」の対象外にする)中のパッケージは一覧から消さず、📌マーク付きで
  残す方式に統一している(Homebrew・npm共通)。
- 環境設定ウィンドウは「全般」「Homebrew」「npm」の3タブ構成。Homebrewタブの中に
  「本体/Formula/Cask」、npmタブの中に「本体/グローバルパッケージ」の
  セグメントピッカーがあり、それぞれ独立してチェック頻度・自動upgradeを設定できる。
  除外中のパッケージは各カテゴリのタブ内にインラインで一覧表示される。

## ビルドと起動

前提: Xcodeコマンドラインツール(`swift`コマンド)が使えること。Homebrewは
`/opt/homebrew/bin/brew` または `/usr/local/bin/brew` に、npmはログインシェルの
PATH上に、それぞれインストール済みであること。

```sh
cd dev-menubar
./Scripts/build-app.sh
open DevMenuBar.app
```

常用する場合は `DevMenuBar.app` を `/Applications` に移動することを推奨する。
アプリはDockに表示されず(`LSUIElement`)、メニューバーにのみ常駐する。

## 統合前の個別アプリについて

`homebrew-menubar` と `npm-menubar` は本アプリの前身であり、リポジトリとしては
引き続き残っている。個別に使いたい場合はそちらを参照。

## アンインストール

```sh
osascript -e 'tell application "System Events" to delete login item "DevMenuBar"' 2>/dev/null
rm -rf "/Applications/DevMenuBar.app"   # /Applicationsに置いた場合
defaults delete com.local.devmenubar 2>/dev/null
```
