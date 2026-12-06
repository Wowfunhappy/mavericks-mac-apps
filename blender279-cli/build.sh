#!/bin/bash
# build.sh - pack stage/ into payload.tar.xz and write the single-file blender279-cli (header.sh + payload).
set -e
cd "$(dirname "$0")"
VERSION=2.79b
if [ ! -f payload.tar.xz ] || [ "$1" = "--repack" ]; then
    COPYFILE_DISABLE=1 tar -c --options xz:compression-level=9 -Jf payload.tar.xz -C stage README.txt licenses engine
fi
ID=$(shasum payload.tar.xz | cut -c1-12)
render() { sed -e "s/@VERSION@/$VERSION/g" -e "s/@PAYLOAD_ID@/$ID/" -e "s/@PAYLOAD_OFFSET@/$(printf '%-12s' "$1")/" header.sh; }
SIZE=$(render 0 | wc -c | tr -d ' ')
render $((SIZE + 1)) > blender279-cli.new
[ "$(wc -c < blender279-cli.new | tr -d ' ')" = "$SIZE" ]
cat payload.tar.xz >> blender279-cli.new
chmod 755 blender279-cli.new
mv blender279-cli.new blender279-cli
ls -l blender279-cli payload.tar.xz
