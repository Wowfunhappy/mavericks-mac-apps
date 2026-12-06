#!/bin/bash
#
# blender279-cli - Blender @VERSION@ as a single-file, command-line-only renderer for OS X.
#
#   blender279-cli --version
#   blender279-cli --python scene.py                 run a script (which builds and renders the scene)
#   blender279-cli --python scene.py -- arg1 arg2    pass arguments to the script (sys.argv after "--")
#   blender279-cli --licenses                        show where the licence texts are
#
# This file is a shell script followed by an xz-compressed tar archive of the engine. The
# first run unpacks the archive into a cache directory; every run then executes the engine
# from there with --background --factory-startup, so it never opens a window or a Dock icon.
# The exit status is the engine's. Blender is GPL software; the licence texts are in the
# archive and are unpacked next to the engine.
#
# Cache: ${BLENDER279_CLI_CACHE:-~/Library/Caches/blender279-cli}/@VERSION@-<payload id>/
#   engine/MacOS/blender, engine/Resources/, licenses/, README.txt, .complete
# Deleting the cache is always safe; the next run unpacks it again.

VERSION=@VERSION@
PAYLOAD_ID=@PAYLOAD_ID@
PAYLOAD_OFFSET=@PAYLOAD_OFFSET@

SELF="${BASH_SOURCE[0]}"
BASE="${BLENDER279_CLI_CACHE:-$HOME/Library/Caches/blender279-cli}"
DIR="$BASE/$VERSION-$PAYLOAD_ID"
ENGINE="$DIR/engine/MacOS/blender"

unpack() {
    local tmp stale
    echo "blender279-cli: first run, unpacking the engine to $DIR ..." >&2
    mkdir -p "$BASE" || { echo "blender279-cli: cannot create $BASE" >&2; exit 126; }
    # Leftovers of interrupted unpacks that are more than a day old.
    find "$BASE" -maxdepth 1 \( -name '.unpack.*' -o -name '.stale.*' \) -mtime +1 -exec rm -rf {} + 2>/dev/null
    tmp="$(mktemp -d "$BASE/.unpack.XXXXXXXX")" || { echo "blender279-cli: cannot create a directory in $BASE" >&2; exit 126; }
    trap 'rm -rf "$tmp"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    if ! tail -c "+$PAYLOAD_OFFSET" "$SELF" | COPYFILE_DISABLE=1 tar -xJf - -C "$tmp" \
            || [ ! -x "$tmp/engine/MacOS/blender" ]; then
        echo "blender279-cli: unpacking failed (damaged file or full disk?)" >&2
        exit 126
    fi
    echo "$VERSION-$PAYLOAD_ID" > "$tmp/.complete"
    # A directory without the marker is an incomplete cache: set it aside.
    if [ -e "$DIR" ] && [ ! -f "$DIR/.complete" ]; then
        stale="$BASE/.stale.$$.$RANDOM"
        mv "$DIR" "$stale" 2>/dev/null && rm -rf "$stale"
    fi
    # rename(2) is atomic and refuses to replace a non-empty directory, so when two first
    # runs race, exactly one of them installs its copy and the other one uses it.
    if ! /usr/bin/perl -e 'exit(rename($ARGV[0], $ARGV[1]) ? 0 : 1)' "$tmp" "$DIR" 2>/dev/null; then
        if [ ! -f "$DIR/.complete" ]; then
            echo "blender279-cli: cannot install the engine at $DIR" >&2
            exit 126
        fi
    fi
    rm -rf "$tmp"
    trap - EXIT INT TERM HUP
}

if [ ! -f "$DIR/.complete" ] || [ ! -x "$ENGINE" ]; then
    if [ -f "$DIR/.complete" ]; then rm -f "$DIR/.complete"; fi
    unpack
fi

if [ "$1" = "--licenses" ]; then
    echo "Blender $VERSION is free software under the GNU General Public License."
    echo "Licence texts for Blender and its bundled libraries:"
    for f in "$DIR"/licenses/*; do echo "  $f"; done
    echo "Contents of this build: $DIR/README.txt"
    exit 0
fi

exec "$ENGINE" --background --factory-startup "$@"
exit 127
# The engine archive (tar.xz) starts on the next line.
