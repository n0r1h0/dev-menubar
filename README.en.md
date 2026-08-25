# dev-menubar

*[日本語](README.md)*

A menu bar app that watches Homebrew (core / formula / cask) and npm (core /
global packages) updates behind a single icon, with one-click upgrades. This
merges [homebrew-menubar](https://github.com/n0r1h0/homebrew-menubar) and
[npm-menubar](https://github.com/n0r1h0/npm-menubar) into one app.

It's a standalone macOS app built with SwiftUI's `MenuBarExtra`
(`DevMenuBar.app`) — no external menu bar runner (e.g. SwiftBar) is required.

## Download

If you'd rather not build it yourself, grab the latest
`DevMenuBar-*.zip` from the
[Releases](https://github.com/n0r1h0/dev-menubar/releases) page,
extract it, and move `DevMenuBar.app` to `/Applications`.

The build isn't notarized, so Gatekeeper may say "cannot be opened because
the developer cannot be verified" on first launch. Right-click the app in
Finder and choose "Open", or strip the quarantine attribute first:

```sh
xattr -cr /Applications/DevMenuBar.app
```

## Layout

Swift Package Manager project. No Xcode project — `Scripts/build-app.sh`
packages the `swift build` output into a `.app` bundle.

```
Package.swift
Sources/DevMenuBar/
  DevMenuBarApp.swift        # @main, MenuBarExtra + Settings scene
  BrewMonitor.swift          # Runs brew/git to check and upgrade Homebrew
  NpmMonitor.swift           # Runs npm (or via Volta/nvm/fnm) to check and upgrade
  BrewCategory.swift         # core/formula/cask enum
  NpmCategory.swift          # npmCore/packages enum
  BrewSettingsStore.swift    # UserDefaults read/write for the Homebrew side
  NpmSettingsStore.swift     # UserDefaults read/write for the npm side
  LoginItemManager.swift     # Login item registration (SMAppService)
  MenuBarLabelView.swift     # Status bar label (icon + count)
  MenuBarContentView.swift   # Dropdown menu content (Homebrew section + npm section)
  SettingsView.swift         # Preferences window (General / Homebrew sub-tabs / npm sub-tabs)
  Localization.swift         # Japanese/English string table and current language
Scripts/build-app.sh         # Build + .app bundling + ad-hoc signing
```

## How it works

- Homebrew and npm are monitored by two independent pieces of logic
  (`BrewMonitor` / `NpmMonitor`). Check interval and auto/manual upgrade can
  be configured independently for each of Homebrew's 3 categories
  (core/formula/cask) and npm's 2 categories (core/global packages).
- The status bar shows a single 🔧 icon.
  - Normal: 🔧
  - Homebrew core or npm core has an update: 🔧!
  - Formula/cask/global packages have updates: 🔧 3 (total count)
  - While checking: the icon fades in and out smoothly
- The dropdown menu is split into a "Homebrew" section and an "npm" section,
  each supporting the same operations as the original apps (per-package
  upgrade, upgrade all). Excluded packages (pinned out of "Upgrade All")
  stay in the list marked with 📌 instead of moving to a separate section —
  the same pattern for both Homebrew and npm.
- The Preferences window has 3 tabs: General / Homebrew / npm. The Homebrew
  tab has a Core/Formula/Cask segmented picker, and the npm tab has a
  Core/Global Packages segmented picker, each with independent check
  interval and auto-upgrade settings. Excluded packages are listed inline
  within each category's tab.

## Build & Run

Prerequisite: Xcode command line tools (`swift` command) available. Homebrew
installed at `/opt/homebrew/bin/brew` or `/usr/local/bin/brew`, and npm
resolvable on your login shell's PATH.

```sh
cd dev-menubar
./Scripts/build-app.sh
open DevMenuBar.app
```

Moving `DevMenuBar.app` to `/Applications` is recommended for regular use.
The app doesn't show in the Dock (`LSUIElement`) — it lives in the menu bar
only.

## About the original standalone apps

`homebrew-menubar` and `npm-menubar` are this app's predecessors and remain
available as separate repositories if you'd rather use them individually.

## Uninstall

```sh
osascript -e 'tell application "System Events" to delete login item "DevMenuBar"' 2>/dev/null
rm -rf "/Applications/DevMenuBar.app"   # if placed in /Applications
defaults delete com.local.devmenubar 2>/dev/null
```
