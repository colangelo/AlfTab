# Fork-only file (not upstream's): house task entrypoint. `master` tracks lwouis/alt-tab-macos;
# this file is the one commit we carry on top of it, so `sync-upstream` rebases it.

default:
    @just --list

# Unit tests (Debug, the fast path; see AGENTS.md § Workflow)
test:
    bash ai/test.sh

# Signed Debug build; needs a "Local Self-Signed" code-signing identity in the keychain
build:
    bash ai/build.sh

# Compile the app target without code signing (proves src/ builds on a Mac with no identity)
build-unsigned:
    python3 scripts/assets/compile_illustrations.py --check
    xcodebuild -project alt-tab-macos.xcodeproj -scheme Debug -configuration Debug -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" -quiet

# AlfTab, a fork of AltTab: Release build of this checkout, signed with an Apple Development identity
# of team $ALTTAB_FORK_TEAM (default CW56R63WQF, the owner's) and installed as /Applications/AlfTab.app (an app with a menu bar
# item lives in /Applications: some menu bar managers lose the icon of an app started from ~/Applications).
# The app has no restricted entitlements, so it needs no provisioning profile: the finished bundle is signed directly,
# after its Info.plist is rewritten (a build-time bundle-id override broke Settings).
# ALTTAB_FORK: no Sparkle updater (it would install the official app), no feedback or update UI. Versioned
# <upstream>-<fork commits since that tag> (e.g. 11.11.0-17); own bundle id com.lwouis.alt-tab-macos.fork, so
# System Settings, permissions and login items never confuse it with the official app. The first install copies the
# official app's settings into that domain.
install-fork:
    #!/usr/bin/env bash
    set -euo pipefail
    team=${ALTTAB_FORK_TEAM:-CW56R63WQF}
    app=DerivedData/Build/Products/Release/AltTab.app
    upstream_id=com.lwouis.alt-tab-macos
    fork_id=com.lwouis.alt-tab-macos.fork
    tag=$(git describe --tags --abbrev=0 origin/master)
    version="${tag#v}-$(git rev-list --count "$tag"..HEAD)"
    identity=$(security find-identity -v -p codesigning | awk -F'"' '/"Apple Development: /{print $2; exit}')
    test -n "$identity" || { echo "error: no Apple Development identity in the keychain" >&2; exit 1; }
    xcodebuild -project alt-tab-macos.xcodeproj -scheme Release -configuration Release -derivedDataPath DerivedData \
      CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CURRENT_PROJECT_VERSION="$version" APPCENTER_SECRET="" \
      SWIFT_ACTIVE_COMPILATION_CONDITIONS='$(inherited) ALTTAB_FORK' -quiet
    plutil -replace CFBundleName -string AlfTab "$app/Contents/Info.plist"
    plutil -replace CFBundleDisplayName -string AlfTab "$app/Contents/Info.plist"
    # The fork id goes on the app's Info.plist only: a PRODUCT_BUNDLE_IDENTIFIER build override reaches every target,
    # gives the embedded ShortcutRecorder resource bundle the app's id, and CoreUI then cannot find its assets, so
    # opening Settings throws. The URL scheme must equal the id (App.swift).
    test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Contents/Info.plist")" = "$upstream_id"
    plutil -replace CFBundleIdentifier -string "$fork_id" "$app/Contents/Info.plist"
    plutil -replace CFBundleURLTypes.0.CFBundleURLSchemes.0 -string "$fork_id" "$app/Contents/Info.plist"
    for plist in "$app"/Contents/Resources/*.bundle/Contents/Info.plist; do
      if [ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$plist")" = "$fork_id" ]; then
        echo "error: $plist carries the app's bundle id" >&2; exit 1
      fi
    done
    for f in "$app"/Contents/Frameworks/*; do
      codesign --force --deep --options runtime --timestamp=none -s "$identity" "$f"
    done
    codesign --force --options runtime --timestamp=none -s "$identity" --entitlements alt_tab_macos.entitlements "$app"
    codesign --verify --deep --strict "$app"
    # Read first, then match: `codesign | grep -q` under pipefail fails whenever grep exits before codesign finishes.
    signature=$(codesign -dv "$app" 2>&1)
    grep -qx "TeamIdentifier=$team" <<<"$signature" || { echo "error: $app is not signed by team $team" >&2; exit 1; }
    just --justfile "{{justfile()}}" _place-fork "$app"
    echo "built $version from $(git rev-parse --short HEAD) on $(git branch --show-current)"

# Put a signed AlfTab bundle at /Applications/AlfTab.app on this Mac: quit the running copy (kill -TERM), replace
# the bundle, trash the old copies (AltTabALF, the earlier name, and ~/Applications), seed settings, relaunch it if it
# was running. The relaunch runs `open` inside a one-shot launchd job, so the app is not a child of the shell (or
# terminal multiplexer) that ran the recipe.
_place-fork src:
    #!/usr/bin/env bash
    set -euo pipefail
    src="$(cd "$(dirname "{{src}}")" && pwd)/$(basename "{{src}}")"
    dest=/Applications/AlfTab.app
    stage=$(mktemp -d)
    ditto "$src" "$stage/AlfTab.app"
    codesign --verify --deep --strict "$stage/AlfTab.app"
    # Match the app's own executable at the start of the command line, so a process that only mentions the path
    # in its arguments (tail, codesign, an editor) is never killed.
    running() { pgrep -f "^$1/Contents/MacOS/AltTab( |\$)"; }
    launch() {
      local label="dev.alt-tab-macos.launch-alftab.$$"
      launchctl submit -l "$label" -- /usr/bin/open -g "$1"
      for _ in $(seq 1 20); do running "$1" >/dev/null && break; sleep 0.5; done
      launchctl remove "$label"
      running "$1" >/dev/null
    }
    was_running=no
    for old in "$dest" /Applications/AltTabALF.app "$HOME/Applications/AltTabALF.app" "$HOME/Applications/AltTabF.app" "$HOME/Applications/AltTab Fork.app"; do
      pid=$(running "$old" || true)
      if [ -n "$pid" ]; then
        was_running=yes; kill -TERM $pid
        for _ in $(seq 1 20); do running "$old" >/dev/null || break; sleep 0.5; done
        if running "$old" >/dev/null; then echo "error: $old did not quit" >&2; exit 1; fi
      fi
    done
    # Keep the old bundle until the new one is in place: if the copy fails, put it back and restart it.
    restore() {
      if [ ! -e "$dest/Contents/MacOS/AltTab" ] && [ -e "$stage/old.app" ]; then
        if [ -e "$dest" ]; then trash "$dest"; fi
        mv "$stage/old.app" "$dest"
        echo "error: install failed, restored the previous $dest" >&2
        if [ "$was_running" = yes ]; then launch "$dest" || true; fi
      fi
    }
    trap restore EXIT
    if [ -e "$dest" ]; then mv "$dest" "$stage/old.app"; fi
    ditto "$stage/AlfTab.app" "$dest"
    trap - EXIT
    trash "$stage"
    for old in /Applications/AltTabALF.app "$HOME/Applications/AltTabALF.app" "$HOME/Applications/AltTabF.app" "$HOME/Applications/AltTab Fork.app"; do
      if [ -e "$old" ]; then trash "$old"; fi
    done
    just --justfile "{{justfile()}}" _fork-settings
    if [ "$was_running" = yes ]; then
      launch "$dest" || { echo "error: AlfTab did not relaunch" >&2; exit 1; }
    fi
    echo "installed on $(hostname -s): $dest $(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$dest/Contents/Info.plist") $(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$dest/Contents/Info.plist"), running: $was_running"

# Seed AlfTab's settings from the official app's once (the fork has its own bundle id)
_fork-settings:
    #!/usr/bin/env bash
    set -euo pipefail
    if defaults read com.lwouis.alt-tab-macos.fork >/dev/null 2>&1; then exit 0; fi
    if defaults read com.lwouis.alt-tab-macos >/dev/null 2>&1; then
      defaults export com.lwouis.alt-tab-macos - | defaults import com.lwouis.alt-tab-macos.fork -
      echo "copied the official app's settings into com.lwouis.alt-tab-macos.fork"
    fi

# Copy the installed AlfTab to another Mac over ssh and place it there with the same steps as here
# (_place-fork: /Applications, quit and relaunch if it was running, old copies trashed, settings seeded)
push-fork host:
    #!/usr/bin/env bash
    set -euo pipefail
    zip="${TMPDIR:-/tmp}/AlfTab-push.zip"
    ditto -c -k --keepParent /Applications/AlfTab.app "$zip"
    scp -q -o BatchMode=yes "$zip" "{{host}}:AlfTab-push.zip"
    scp -q -o BatchMode=yes Justfile "{{host}}:AlfTab-push.just"
    trash "$zip"
    ssh -o BatchMode=yes "{{host}}" 'export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin; set -euo pipefail
      s=$(mktemp -d); ditto -x -k ~/AlfTab-push.zip "$s"; trash ~/AlfTab-push.zip
      just --justfile ~/AlfTab-push.just --working-directory "$s" _place-fork "$s/AlfTab.app"
      trash ~/AlfTab-push.just "$s"'

# Fail if a tracked file carries a real home path (upstream-bound branches start from this tree)
lint-paths:
    #!/usr/bin/env bash
    set -euo pipefail
    if git grep -nI -F -e "$HOME" -e "/Users/$(id -un)" -- . ; then
      echo "error: tracked file contains a real home path; use a relative path or \$HOME" >&2
      exit 1
    fi

lint: lint-paths

check: lint test build-unsigned

# Where master stands against upstream (origin) and our Gitea home (internal)
status:
    #!/usr/bin/env bash
    set -euo pipefail
    git fetch -q origin master
    git fetch -q internal
    printf 'master vs origin/master   (behind ahead): %s\n' "$(git rev-list --left-right --count origin/master...master)"
    printf 'master vs internal/master (behind ahead): %s\n' "$(git rev-list --left-right --count internal/master...master)"
    git log --oneline origin/master..master

# Rebase our commits on master onto upstream's latest, then publish to internal
sync-upstream:
    #!/usr/bin/env bash
    set -euo pipefail
    test "$(git branch --show-current)" = master || { echo "error: run on master" >&2; exit 1; }
    git diff --quiet && git diff --cached --quiet || { echo "error: working tree not clean" >&2; exit 1; }
    git fetch -q origin master
    git rebase origin/master
    git push --force-with-lease internal master
