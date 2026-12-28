<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/fork/alttab-header-dark.svg"><img src="docs/fork/alttab-header-light.svg" height="96" alt="AlfTab"></picture></p>

<p align="center"><b>A personal fork of <a href="https://github.com/lwouis/alt-tab-macos">AltTab</a>, the window switcher for macOS, with keyboard and highlight additions.</b></p>

AlfTab is [AltTab](https://alt-tab.app) by lwouis plus a few changes its author wanted
for daily use. Everything else is upstream's, and the fork follows each upstream release.

## What differs from AltTab

- **Move while searching:** ⌃H / ⌃J / ⌃K / ⌃L and ⌃N / ⌃P move the selection through the results without leaving
  the search field.
- **Smooth keyboard moves:** the selection glides to the next window, and the list scrolls with it; a longer move takes
  a little longer, so a wrap-around stays readable. Settings › Appearance › Animations sets both durations or turns it
  off.
- **A highlight you can tune:** Settings › Appearance › Highlight sets the colour (or the system accent), the border
  thickness, the fill, a glow, a glass look, and how much the other windows dim.
- **⌃ keeps the switcher open:** hold ⌃ when you release ⌥, and the switcher stays open so you can pick with the
  arrow keys or the mouse. A ⌃ chord (⌃J, ⌃W…) is not a hold.
- **⌘, opens Settings** while the switcher is open.
- **Settings › Permissions:** the permissions AltTab needs, split into required and nice to have, with their live
  status and a button to each one in System Settings. When one is turned off, a notification says so (this needs
  the Notifications permission, which the same page lists).
- **Next to the official app, not instead of it:** its own name, icon and bundle id
  (`com.lwouis.alt-tab-macos.fork`), so System Settings, permissions and login items keep the two apart. The menu bar
  icon is its own too, in three styles to pick from in Settings › General. The first install copies the official
  app's settings. It has no auto-updater, because upstream's would replace it with the official app.

<p align="center">
  <img src="docs/fork/highlight.png" width="360" alt="Settings › Appearance › Highlight: a live preview, the system accent or a colour, border thickness, fill, glow, glass and dimming">
  <img src="docs/fork/animations.png" width="360" alt="Settings › Appearance › Animations: smooth selection movement and the durations of a one-step and a full-screen move">
</p>
<p align="center">
  <img src="docs/fork/permissions.png" width="720" alt="Settings › Permissions: each permission with its status and a button to System Settings">
</p>

Pro features and their licence are upstream's: if you use them, [buy AltTab Pro](https://alt-tab.app) and support
lwouis.

## Install

There is no download: AlfTab is built and signed on your own Mac. You need macOS, Xcode,
[just](https://github.com/casey/just), and an **Apple Development** signing identity in your keychain (Xcode ›
Settings › Accounts creates one with a free Apple ID).

```bash
git clone https://github.com/colangelo/AlfTab.git
cd AlfTab
ALTTAB_FORK_TEAM=<your team ID> just install-fork
```

`install-fork` builds the Release app, names it AlfTab, signs it with your identity, checks that the signature
carries your team ID (the `OU` of your Apple Development certificate), installs it as `/Applications/AlfTab.app`
and starts it. Run it again after `git pull` to update. On the first launch, grant Accessibility and Screen Recording
as AltTab asks.

`just --list` shows the other recipes: `just test` runs the unit tests, `just build-unsigned` checks that it compiles
with no signing identity at all.

## Licence and credits

GNU GPL v3, like upstream ([LICENCE.md](LICENCE.md)). AltTab is by [lwouis](https://github.com/lwouis) and
[its contributors](docs/contributors.md); its acknowledgments are in [docs/acknowledgments.md](docs/acknowledgments.md).

---

**Upstream's README follows.**


<div align="center">

<a href="https://alt-tab.app/"><img src="docs/readme/main.svg" alt="AltTab — Find the right window. Keep your flow. See every window, even within the same app. Pick up where you left off. Download free for Mac." width="900"/></a>

<a href="https://jb.gg/OpenSource"><img src="docs/readme/sponsor.svg" alt="Supported by JetBrains" width="900"/></a>

</div>
