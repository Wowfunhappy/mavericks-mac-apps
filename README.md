# mavericks-mac-apps

A skill that teaches a coding agent to design and build native Mac apps for OS X 10.9 Mavericks: apps that look and behave like the ones Apple shipped with the system, built with the Xcode command line tools alone (no Xcode, no Interface Builder).

A skill is a folder of instructions and files that an agent such as Claude Code loads when a task calls for it. This repository is that folder.

## Install

Clone it into your skills folder:

```
git clone https://github.com/Wowfunhappy/mavericks-mac-apps ~/.claude/skills/mavericks-mac-apps
```

To use it in one project only, clone it into that project's `.claude/skills/` instead.

## What it covers

- Choosing the kind of app (document-based, single-window, or a preference pane with a background agent) and the right container for each piece of interface
- Menus, windows, toolbars, source lists, drawers, dialogs, controls, text and keyboard shortcuts
- Building an `.app` or `.prefPane` bundle with `clang` and a shell script
- Making an app icon by modeling the object in 3D and rendering it

## What is inside

| Path | Contents |
|---|---|
| `SKILL.md` | The entry point: the workflow, the main rules, and a checklist |
| `references/` | The detailed rules, one file per subject |
| `assets/templates/` | Objective-C source, `Info.plist` files and build scripts to copy into a new project |
| `assets/glyphs/` | Black template images for toolbar buttons |
| `scripts/` | A check of the build tools on the Mac |
| `blender279-cli/` | How to install and build the optional Blender renderer (not used by the agent) |

## Requirements

- A Mac running OS X 10.9.5 with the Xcode command line tools
- For icons, one of the following. The build script uses the first one it finds.
  - `blender279-cli`: Blender 2.79b packaged as one command-line file. Download it from the [releases](https://github.com/Wowfunhappy/mavericks-mac-apps/releases); see [`blender279-cli/`](blender279-cli/README.md) for installing and building it.
  - A system WebKit with `WKWebView` and WebGL, which renders the bundled three.js scenes
  - Neither: the icon is drawn with 2D code

## License

The skill is dedicated to the public domain under [CC0 1.0](LICENSE).

Some bundled files come from other projects and keep their own licenses:

- `assets/glyphs/transmission/` and `assets/glyphs/coteditor/`: images from Transmission and CotEditor, under the GNU General Public License. See `assets/glyphs/CREDITS.txt` and `assets/glyphs/GPL-2.0.txt`. An app that includes any of these images must itself be distributed under the GPL.
- The `blender279-cli` download is Blender, under the GNU General Public License. See [`blender279-cli/`](blender279-cli/README.md).
- `assets/templates/icon3d/three.min.js`: three.js, under the MIT License. See `assets/templates/icon3d/three-LICENSE.txt`.
