#!/bin/bash
#
# build.sh - compile and assemble a Mac app bundle with the Xcode command line
# tools only (no Xcode, no xcodebuild). Written for OS X 10.9 and its bash 3.2.
#
# Layout expected (see references/building-without-xcode.md):
#   Info.plist   src/*.m   Resources/   [Resources/AppIcon.iconset/]   [tools/: the icon scene and its tools]
#
# Usage:  ./build.sh            build into build/<AppName>.app
#         ./build.sh run        build, then launch with `open`
#         ./build.sh check      build, then print the menu bar and its lint warnings
#
set -eu

APP_NAME="MyApp"                  # must equal CFBundleExecutable in Info.plist
FRAMEWORKS="-framework Cocoa"     # add e.g. -framework QuartzCore -framework WebKit
SRC_DIR="src"
RES_DIR="Resources"
BUILD_DIR="build"
VERSION="$(date +%Y.%m.%d)"       # the build date; put a fixed string here to number versions another way
BUILD_NUMBER="$(date +%Y%m%d)"
DOCUMENT_ICON=""                  # for an app with a document type of its own: its CFBundleTypeIconFile, e.g. "MyAppDocument"
DOCUMENT_BADGE=""                 # optional short format name drawn on that icon, e.g. "NOTE"

APP="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP/Contents"

# --- Info.plist --------------------------------------------------------------
plutil -lint Info.plist
PLIST_EXEC=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' Info.plist)
if [ "$PLIST_EXEC" != "$APP_NAME" ]; then
    echo "error: CFBundleExecutable ($PLIST_EXEC) does not match APP_NAME ($APP_NAME)" >&2
    exit 1
fi
PLIST_NAME=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleName' Info.plist)
if [ ${#PLIST_NAME} -gt 16 ]; then
    echo "warning: CFBundleName \"$PLIST_NAME\" is longer than 16 characters; it titles the app menu" >&2
fi
if grep -q 'Your Name' Info.plist; then
    echo "warning: Info.plist still has the placeholder copyright (\"Your Name\"); it shows in the About window" >&2
fi

# --- Bundle skeleton -----------------------------------------------------------
rm -rf "$APP"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp Info.plist "$CONTENTS/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" -c "Set :CFBundleVersion $BUILD_NUMBER" "$CONTENTS/Info.plist"
printf 'APPL????' > "$CONTENTS/PkgInfo"

# --- Compile -------------------------------------------------------------------
SOURCES=()
while IFS= read -r f; do SOURCES+=("$f"); done < <(find "$SRC_DIR" -name '*.m' | sort)
if [ ${#SOURCES[@]} -eq 0 ]; then echo "error: no .m files in $SRC_DIR" >&2; exit 1; fi

clang -fobjc-arc -mmacosx-version-min=10.9 \
      -Wall -Wextra -Wno-unused-parameter -Os -g \
      -I "$SRC_DIR" $FRAMEWORKS \
      -o "$CONTENTS/MacOS/$APP_NAME" "${SOURCES[@]}"
# Keep the debug symbols beside the bundle, not inside it.
if [ -d "$CONTENTS/MacOS/$APP_NAME.dSYM" ]; then
    rm -rf "$BUILD_DIR/$APP_NAME.dSYM"
    mv "$CONTENTS/MacOS/$APP_NAME.dSYM" "$BUILD_DIR/"
fi

# --- Icon ------------------------------------------------------------------------
# The icon is one drawing, saved in Resources/AppIcon.iconset at 512 and 1024 pixels; the system
# scales it to every smaller size. It is rendered again only when its source has changed.
#   tools/icon-scene.py    a Blender scene, rendered by blender279-cli (preferred when blender279-cli is installed)
#   tools/icon-scene.html  a three.js scene, rendered by tools/render-scene.m
#   tools/make-icon.m      2D drawing code
ICONSET="$RES_DIR"/AppIcon.iconset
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
        clang -fobjc-arc -mmacosx-version-min=10.9 -Wall -Wextra -Wno-unused-parameter -framework Cocoa -framework WebKit tools/render-scene.m -o "$BUILD_DIR/render-scene"
        "$BUILD_DIR/render-scene" tools/icon-scene.html "$ICONSET"
        RENDERED=1
    fi
elif [ -f tools/make-icon.m ]; then
    if icon_is_stale tools/make-icon.m; then
        clang -fobjc-arc -mmacosx-version-min=10.9 -Wall -Wextra -Wno-unused-parameter -framework Cocoa tools/make-icon.m -o "$BUILD_DIR/make-icon"
        mkdir -p "$ICONSET"
        "$BUILD_DIR/make-icon" "$ICONSET"
        RENDERED=1
    fi
fi
# The preview sheet: how the icon looks on light and dark backgrounds and scaled down to 16 points.
if [ -n "$RENDERED" ] && [ -f tools/icon-sheet.m ]; then
    clang -fobjc-arc -mmacosx-version-min=10.9 -Wall -Wextra -Wno-unused-parameter -framework Cocoa tools/icon-sheet.m -o "$BUILD_DIR/icon-sheet"
    "$BUILD_DIR/icon-sheet" "$ICONSET/icon_512x512@2x.png" "$BUILD_DIR/icon-sheet.png"
fi

# The document icon: the system's blank document page carrying the app icon.
if [ -n "$DOCUMENT_ICON" ] && [ -f tools/make-document-icon.m ] && [ -f "$ICONSET/icon_512x512@2x.png" ]; then
    DOC_ICONSET="$RES_DIR/$DOCUMENT_ICON.iconset"
    if [ ! -f "$DOC_ICONSET/icon_512x512.png" ] || [ "$ICONSET/icon_512x512@2x.png" -nt "$DOC_ICONSET/icon_512x512.png" ] \
            || [ tools/make-document-icon.m -nt "$DOC_ICONSET/icon_512x512.png" ] || [ build.sh -nt "$DOC_ICONSET/icon_512x512.png" ]; then
        clang -fobjc-arc -mmacosx-version-min=10.9 -Wall -Wextra -Wno-unused-parameter -framework Cocoa tools/make-document-icon.m -o "$BUILD_DIR/make-document-icon"
        "$BUILD_DIR/make-document-icon" "$ICONSET/icon_512x512@2x.png" "$DOC_ICONSET" $DOCUMENT_BADGE
    fi
fi

# --- Resources -------------------------------------------------------------------
if [ -d "$RES_DIR" ]; then
    for item in "$RES_DIR"/*; do
        [ -e "$item" ] || continue
        case "$item" in
            *.iconset)
                # iconutil lists every size the set leaves to the system; that is expected.
                iconutil -c icns "$item" -o "$CONTENTS/Resources/$(basename "${item%.iconset}").icns" 2>&1 | grep -v "No image found" || true ;;
            *)
                cp -R "$item" "$CONTENTS/Resources/" ;;
        esac
    done
fi
if [ ! -f "$CONTENTS/Resources/AppIcon.icns" ]; then
    echo "warning: no AppIcon.icns; the app will show the generic icon" >&2
fi
find "$CONTENTS/Resources" -name '*.strings' -exec plutil -lint {} \;

# --- Finish ------------------------------------------------------------------------
# Ad hoc signature: optional for an app that stays on this Mac.
# codesign --force --sign - "$APP"
touch "$APP"
echo "Built $APP"

case "${1:-}" in
    run)   open "$APP" ;;
    check) MVK_DUMP_MENUS=1 "$CONTENTS/MacOS/$APP_NAME" ;;
esac
