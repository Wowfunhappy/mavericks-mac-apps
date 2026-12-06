#!/bin/bash
#
# check-toolchain.sh - report what this Mac can build with. Run once before the
# first build. It changes nothing in the project.
#
echo "== System =="
sw_vers 2>/dev/null || echo "sw_vers not found (is this OS X?)"
echo

echo "== Compiler =="
if command -v clang >/dev/null 2>&1; then
    clang --version 2>&1 | head -2
else
    echo "clang NOT FOUND - install the command line tools: xcode-select --install"
fi
echo "Developer directory: $(xcode-select -p 2>/dev/null || echo unknown)"
echo

echo "== SDK =="
SDK=$(xcrun --show-sdk-path 2>/dev/null || true)
if [ -n "$SDK" ] && [ -d "$SDK" ]; then
    echo "SDK folder: $SDK (you may pass -isysroot, but it is not required)"
else
    echo "No separate SDK folder. Compile against the system frameworks; do not pass -isysroot."
fi
if [ -f /System/Library/Frameworks/AppKit.framework/Headers/AppKit.h ]; then
    echo "AppKit headers: /System/Library/Frameworks/AppKit.framework/Headers (use these to check an API exists)"
else
    echo "AppKit headers not found in /System/Library/Frameworks - look under the SDK folder above."
fi
echo

echo "== Tools used by build.sh and for testing =="
for tool in plutil iconutil sips codesign hiutil open osascript screencapture lldb; do
    if command -v "$tool" >/dev/null 2>&1; then echo "ok       $tool"; else echo "MISSING  $tool"; fi
done
[ -x /usr/libexec/PlistBuddy ] && echo "ok       PlistBuddy" || echo "MISSING  /usr/libexec/PlistBuddy"
echo

echo "== Not expected to work without Xcode (do not rely on these) =="
for tool in xcodebuild ibtool actool momc swiftc; do
    if "$tool" -version >/dev/null 2>&1 || "$tool" --version >/dev/null 2>&1; then
        echo "present  $tool (unexpected; still build UI in code as the skill describes)"
    else
        echo "absent   $tool"
    fi
done
echo

echo "== Compile test =="
TMP=$(mktemp -d /tmp/mvkcheck.XXXXXX)
cat > "$TMP/t.m" <<'SRC'
#import <Cocoa/Cocoa.h>
int main(void) { @autoreleasepool { NSLog(@"AppKit %.1f", NSAppKitVersionNumber); } return 0; }
SRC
if clang -fobjc-arc -mmacosx-version-min=10.9 -framework Cocoa "$TMP/t.m" -o "$TMP/t" 2>"$TMP/err"; then
    "$TMP/t" 2>&1 | sed 's/^.*AppKit/Cocoa program compiled and ran: AppKit/'
else
    echo "Compiling a Cocoa program FAILED:"; cat "$TMP/err"
fi
rm -rf "$TMP"
echo

echo "== Icon rendering =="
if command -v blender279-cli >/dev/null 2>&1; then
    echo "blender279-cli found ($(blender279-cli --version 2>/dev/null | head -1)): render the icon with Blender (assets/templates/icon-blender)."
elif [ -f /System/Library/Frameworks/WebKit.framework/Headers/WKWebView.h ]; then
    echo "No blender279-cli. WKWebView found: render the icon with three.js (assets/templates/icon3d)."
else
    echo "No blender279-cli and no WKWebView: draw the icon with the 2D fallback (assets/templates/make-icon.m)."
fi
echo

echo "== GUI session =="
if [ -n "${SSH_CONNECTION:-}" ]; then
    echo "This shell came in over SSH. Apps can only show windows if this user is also logged in at the desktop."
fi
if pgrep -x Dock >/dev/null 2>&1; then
    echo "A desktop session is running (Dock found); GUI apps can be launched."
else
    echo "No Dock process found: GUI apps probably cannot be launched from here. Tell the person."
fi
