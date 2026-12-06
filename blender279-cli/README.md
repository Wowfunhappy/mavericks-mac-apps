# blender279-cli

Blender 2.79b packaged as one self-contained command-line file for OS X 10.9. It renders in the background only: it never opens a window or shows a Dock icon. The skill's build script uses it to render app icons when it is installed.

## Install

Download `blender279-cli` from this repository's [releases](https://github.com/Wowfunhappy/mavericks-mac-apps/releases), then:

```
chmod +x blender279-cli
mv blender279-cli /usr/local/bin/
blender279-cli --version
```

The first run unpacks the engine into `~/Library/Caches/blender279-cli/` (about 200 MB). Deleting that folder is always safe.

## Build it yourself

The file is `header.sh` followed by an xz-compressed tar archive. `build.sh` packs a folder named `stage/` and joins the two.

`stage/` holds the following, described in `payload-README.txt`:

- `engine/MacOS/blender`: the binary from the official Blender 2.79b download for macOS (`blender.app/Contents/MacOS/blender`), unmodified
- `engine/Resources/`: the parts of `blender.app/Contents/Resources` that background rendering needs
- `licenses/`: the licence texts that ship with Blender
- `README.txt`: a copy of `payload-README.txt`

With `stage/` in place, run `./build.sh --repack`.

## License

Blender is free software under the GNU General Public License; the licence texts are inside the file (`blender279-cli --licenses`). Source code for Blender 2.79b: https://download.blender.org/source/blender-2.79b.tar.gz

`header.sh` and `build.sh` are dedicated to the public domain under CC0 1.0, like the remainder of this repository.
