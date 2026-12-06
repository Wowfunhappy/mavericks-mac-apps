#!/bin/bash
#
# build.sh - compile and assemble a preference pane and its background agent
# with the Xcode command line tools only. Written for OS X 10.9 and its bash 3.2.
#
# Layout expected (see references/background-software.md):
#   Info.plist  Agent-Info.plist  src/*.m (the pane)  agent/*.m (the agent)
#   [Resources/]  [tools/: the icon scene and its tools]
#
# Usage:  ./build.sh             build into build/<Name>.prefPane
#         ./build.sh install     build, copy to ~/Library/PreferencePanes, open it in System Preferences
#         ./build.sh uninstall   stop the agent and remove the pane, its launchd job and its settings
#
set -eu

NAME="MyApp"                              # must equal CFBundleExecutable in Info.plist
AGENT_EXEC="MyAppAgent"                   # must equal CFBundleExecutable in Agent-Info.plist
AGENT_APP="MyApp Agent.app"
BUNDLE_ID="com.example.MyApp"             # the settings domain in MyAppShared.h
AGENT_LABEL="com.example.MyApp.agent"     # the launchd label in MyAppShared.h
FRAMEWORKS="-framework Cocoa"             # frameworks both parts need
BUILD_DIR="build"
VERSION="$(date +%Y.%m.%d)"       # the build date; put a fixed string here to number versions another way
BUILD_NUMBER="$(date +%Y%m%d)"

PANE="$BUILD_DIR/$NAME.prefPane"
CONTENTS="$PANE/Contents"
INSTALLED="$HOME/Library/PreferencePanes/$NAME.prefPane"
JOB="$HOME/Library/LaunchAgents/$AGENT_LABEL.plist"
WARN="-Wall -Wextra -Wno-unused-parameter"

if [ "${1:-}" = "uninstall" ]; then
    if [ -f "$JOB" ]; then launchctl unload "$JOB" 2>/dev/null || true; rm -f "$JOB"; fi
    rm -rf "$INSTALLED"
    defaults delete "$BUNDLE_ID" 2>/dev/null || true
    echo "Removed $NAME. Quit System Preferences if it is open."
    exit 0
fi

# --- Property lists ------------------------------------------------------------
plutil -lint Info.plist
plutil -lint Agent-Info.plist
if [ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' Info.plist)" != "$NAME" ]; then
    echo "error: CFBundleExecutable in Info.plist does not match NAME ($NAME)" >&2; exit 1
fi
if [ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' Agent-Info.plist)" != "$AGENT_EXEC" ]; then
    echo "error: CFBundleExecutable in Agent-Info.plist does not match AGENT_EXEC ($AGENT_EXEC)" >&2; exit 1
fi
if grep -q 'Your Name' Info.plist; then
    echo "warning: Info.plist still has the placeholder copyright (\"Your Name\")" >&2
fi

# --- Bundle skeleton -------------------------------------------------------------
rm -rf "$PANE"
AGENT_CONTENTS="$CONTENTS/MacOS/$AGENT_APP/Contents"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources" "$AGENT_CONTENTS/MacOS"
cp Info.plist "$CONTENTS/Info.plist"
cp Agent-Info.plist "$AGENT_CONTENTS/Info.plist"
for plist in "$CONTENTS/Info.plist" "$AGENT_CONTENTS/Info.plist"; do
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" -c "Set :CFBundleVersion $BUILD_NUMBER" "$plist"
done
printf 'APPL????' > "$AGENT_CONTENTS/PkgInfo"

# --- Compile: the pane is a loadable bundle, the agent an ordinary executable ----
PANE_SOURCES=()
while IFS= read -r f; do PANE_SOURCES+=("$f"); done < <(find src -name '*.m' | sort)
AGENT_SOURCES=()
while IFS= read -r f; do AGENT_SOURCES+=("$f"); done < <(find agent -name '*.m' | sort)

clang -fobjc-arc -mmacosx-version-min=10.9 $WARN -Os -g -bundle \
      -I src $FRAMEWORKS -framework PreferencePanes \
      -o "$CONTENTS/MacOS/$NAME" "${PANE_SOURCES[@]}"

clang -fobjc-arc -mmacosx-version-min=10.9 $WARN -Os -g \
      -I src -I agent $FRAMEWORKS \
      -o "$AGENT_CONTENTS/MacOS/$AGENT_EXEC" "${AGENT_SOURCES[@]}"

# Keep the debug symbols beside the bundle, not inside it.
for symbols in "$CONTENTS/MacOS/$NAME.dSYM" "$AGENT_CONTENTS/MacOS/$AGENT_EXEC.dSYM"; do
    if [ -d "$symbols" ]; then
        rm -rf "$BUILD_DIR/$(basename "$symbols")"
        mv "$symbols" "$BUILD_DIR/"
    fi
done

# --- Icon: the pane shows a 32-point PNG ------------------------------------------
# The icon is one drawing, saved in Resources/AppIcon.iconset at 512 and 1024 pixels; the system
# scales it to every smaller size. It is rendered again only when its source has changed.
#   tools/icon-scene.py    a Blender scene, rendered by blender279-cli (preferred when blender279-cli is installed)
#   tools/icon-scene.html  a three.js scene, rendered by tools/render-scene.m
#   tools/make-icon.m      2D drawing code
ICONSET=Resources/AppIcon.iconset
ICON_PNG="$ICONSET/icon_512x512.png"
icon_is_stale() {   # true when the icon is missing or older than any of the files named
    [ -f "$ICON_PNG" ] || return 0
    for source in "$@"; do
        if [ -f "$source" ] && [ "$source" -nt "$ICON_PNG" ]; then return 0; fi
    done
    return 1
}
RENDERED=""
if [ -f tools/icon-scene.py ] && command -v blender279-cli >/dev/null 2>&1; then
    if icon_is_stale tools/icon-scene.py tools/iconkit.py; then
        mkdir -p "$ICONSET"
        blender279-cli --python tools/icon-scene.py -- "$PWD/$ICONSET/icon_512x512@2x.png" 1024 | grep -E "RENDER SECONDS|Error|Traceback" || true
        [ -f "$ICONSET/icon_512x512@2x.png" ] || { echo "error: blender279-cli did not produce the icon; run it by hand to see why" >&2; exit 1; }
        sips -z 512 512 "$ICONSET/icon_512x512@2x.png" --out "$ICON_PNG" >/dev/null
        RENDERED=1
    fi
elif [ -f tools/icon-scene.html ] && [ -f tools/render-scene.m ]; then
    if icon_is_stale tools/icon-scene.html tools/iconkit.js; then
        clang -fobjc-arc -mmacosx-version-min=10.9 $WARN -framework Cocoa -framework WebKit tools/render-scene.m -o "$BUILD_DIR/render-scene"
        "$BUILD_DIR/render-scene" tools/icon-scene.html "$ICONSET"
        RENDERED=1
    fi
elif [ -f tools/make-icon.m ]; then
    if icon_is_stale tools/make-icon.m; then
        clang -fobjc-arc -mmacosx-version-min=10.9 $WARN -framework Cocoa tools/make-icon.m -o "$BUILD_DIR/make-icon"
        mkdir -p "$ICONSET"
        "$BUILD_DIR/make-icon" "$ICONSET"
        RENDERED=1
    fi
fi
# The preview sheet: how the icon looks on light and dark backgrounds and scaled down to 16 points.
if [ -n "$RENDERED" ] && [ -f tools/icon-sheet.m ]; then
    clang -fobjc-arc -mmacosx-version-min=10.9 $WARN -framework Cocoa tools/icon-sheet.m -o "$BUILD_DIR/icon-sheet"
    "$BUILD_DIR/icon-sheet" "$ICONSET/icon_512x512@2x.png" "$BUILD_DIR/icon-sheet.png"
fi
ICON_NAME=$(/usr/libexec/PlistBuddy -c 'Print :NSPrefPaneIconFile' Info.plist)
MASTER="Resources/AppIcon.iconset/icon_512x512@2x.png"
if [ -f "$MASTER" ]; then
    sips -z 32 32 "$MASTER" --out "$CONTENTS/Resources/$ICON_NAME" >/dev/null
    sips -z 64 64 "$MASTER" --out "$CONTENTS/Resources/${ICON_NAME%.png}@2x.png" >/dev/null
fi
if [ ! -f "$CONTENTS/Resources/$ICON_NAME" ]; then
    echo "warning: no $ICON_NAME; the pane will show the generic icon" >&2
fi

# --- Other resources ----------------------------------------------------------------
if [ -d Resources ]; then
    for item in Resources/*; do
        [ -e "$item" ] || continue
        case "$item" in
            *.iconset) ;;
            *) cp -R "$item" "$CONTENTS/Resources/" ;;
        esac
    done
fi
find "$CONTENTS/Resources" -name '*.strings' -exec plutil -lint {} \;
echo "Built $PANE"

# --- Install -------------------------------------------------------------------------
if [ "${1:-}" = "install" ]; then
    # System Preferences cannot reload a pane it has already loaded, and a running agent
    # keeps executing the previous build: stop both first.
    osascript -e 'tell application "System Preferences" to quit' 2>/dev/null || true
    WAS_ON=""
    if [ -f "$JOB" ]; then WAS_ON=1; launchctl unload "$JOB" 2>/dev/null || true; fi
    mkdir -p "$HOME/Library/PreferencePanes"
    rm -rf "$INSTALLED"
    cp -R "$PANE" "$INSTALLED"
    if [ -n "$WAS_ON" ]; then launchctl load "$JOB"; fi
    open "$INSTALLED"
    echo "Installed $INSTALLED"
fi
