# Icons and images

Contents
1. App icon: design
2. App icon: files and packaging
3. Making the icon
4. Document icons
5. Toolbar icons
6. Sidebar icons
7. System-provided images
8. Bundled glyphs (GPL-licensed)

## 1. App icon: design

The 10.9 icon style is a realistic, dimensional object with its own silhouette. It is not a glyph on a rounded square; that shape says "iOS" and is wrong on the Mac.

- **Shape**: the outline of the object depicted, cutouts included. A circle may enclose a set of images if one is needed. No rounded-square tile.
- **One idea**: a single, universally recognized object that says what the app is for. For an app about media, show the media; add a tool only if it tells the story (Preview's loupe over photos).
- **Genre**:
  - *User apps*: colorful and inviting, drawn as an object resting on a desk in front of you, seen slightly from above.
  - *Utilities*: more serious, mostly gray with color only where it carries meaning, seen straight on as if on a shelf.
  - An icon that depicts the app's own UI, or a flat symbol-like object, uses the straight-on view.
- **Light and shadow**: one light source, directly above. A drop shadow in pure black (gray tones read as a glow on dark backgrounds). Dark glass or metal objects get a faint inner glow at the edge so they don't vanish on black.
- **Materials**: objects look like what they are made of: paper, glass, metal, fabric, with believable weight. Transparency only where the real thing is transparent.
- **Detail scales with size**: rich texture at 512 and 1024, simplified at 32, a bare essential shape at 16. Each size is drawn for that size, not just shrunk.
- **Color** to tell the story, not to be bright. Smooth gradients over hard color edges.
- **Text**: avoid words. If text appears as part of the object, use real text made too small to read, or neutral squiggles, never a mix.
- Don't use photos or screenshots as they are; draw an idealized version.
- Don't include Aqua interface elements, Apple hardware, or reused system icons.
- Don't reuse an iOS icon; rework its central image as a free-standing object.
- An app may form a family with its document and plug-in icons by repeating an element.

## 2. App icon: files and packaging

Draw the icon once. That one drawing is saved as two PNG files with transparency in `Resources/AppIcon.iconset`:

| File | Pixels |
|---|---|
| `icon_512x512.png` | 512 × 512 |
| `icon_512x512@2x.png` | 1024 × 1024 |

The system scales the icon to every smaller size it needs (Dock, Finder lists, title bars), so don't produce the smaller files. Both files are required: the Finder and the Dock show the generic app icon for a set that has only the 1024-pixel image. The methods in section 3 write both.

`build.sh` converts the folder with `iconutil` and puts `AppIcon.icns` in `Contents/Resources`; `CFBundleIconFile` is `AppIcon`. An `.icns` file is for app and document icons only, never for toolbar or other interface images.

Because the small sizes are scaled-down copies, design for them: a bold silhouette, a few large parts, strong contrast between them. Fine detail is welcome at full size but must not be what makes the object recognizable. Check the 32- and 16-point previews every time.

## 3. Making the icon

Every app needs its own icon; the generic one looks unfinished. Model the app's object in 3D and render it. Lighting, perspective, materials and shadows then come from the renderer, which is what the dimensional 10.9 style needs.

There are two renderers. `scripts/check-toolchain.sh` says which the machine has. The finished app contains only the PNG files either way.

| | Blender (`blender279-cli`) | three.js |
|---|---|---|
| Use when | `blender279-cli` is installed. Always for glass, liquid, polished metal, varnished wood or cloth. | `blender279-cli` is not installed. Also fine for flat, matte objects (paper, card, plastic). |
| Strengths | Soft path-traced light and shadows, real refraction, procedural materials, bevels and smoothing as one-line modifiers | A render takes two seconds |
| A render takes | 6 to 12 seconds for a draft, 3 to 4 minutes for the final | 2 seconds |
| Scene file | `tools/icon-scene.py` (Python, Blender 2.79) | `tools/icon-scene.html` (JavaScript) |
| Copy into `tools/` | `assets/templates/icon-blender/*` and `assets/templates/icon-sheet.m` | `assets/templates/icon3d/*` and `assets/templates/icon-sheet.m` |

Put only one scene file in `tools/`. `build.sh` renders it into `Resources/AppIcon.iconset` whenever it has changed and writes the preview sheet, `build/icon-sheet.png`.

**Working loop, Blender.** Draft small and fast, look, revise; render the final only when the draft is right, then look at the final's sheet too.

```sh
clang -fobjc-arc -framework Cocoa tools/icon-sheet.m -o build/icon-sheet            # once
blender279-cli --python tools/icon-scene.py -- "$PWD/build/draft.png" 400 48           # draft: 400 pixels, 48 samples
build/icon-sheet build/draft.png build/icon-sheet.png                               # then look at the sheet
./build.sh                                                                          # final: 1024 pixels, 300 samples
```

**Working loop, three.js.**

```sh
clang -fobjc-arc -framework Cocoa tools/icon-sheet.m -o build/icon-sheet            # once
clang -fobjc-arc -framework Cocoa -framework WebKit tools/render-scene.m -o build/render-scene
build/render-scene tools/icon-scene.html Resources/AppIcon.iconset
build/icon-sheet "Resources/AppIcon.iconset/icon_512x512@2x.png" build/icon-sheet.png
```

Always judge the sheet, never the transparent PNG on its own: a viewer shows transparency as black or white and hides the shadow.

**Method.**

1. Choose one object that says what the app is for and that is made of simple solid forms: stationery, a book, a box, a bottle, a tool, a disc, a device. Lathed and extruded shapes with painted surfaces work well.
2. Open the example scene you copied and read it and its helper library first; both are short. Keep the structure and replace the model.
   - Blender: `icon-scene.py` is an ink bottle with a quill, built on `iconkit.py`: `begin()`, build the objects standing on z = 0, `stage(…)` for light, shadow and camera, `render(out)`.
   - three.js: `icon-scene.html` is a legal pad with a pencil, built on `iconkit.js`: `build(renderer)` returns a scene and a camera, and `IK.renderIcon(build)` renders and saves.
3. Render, **look at `build/icon-sheet.png`** and read what the sheet tool prints, revise. The tool measures the icon and prints a warning when the object sits high or small in its frame, or when anything is cut off at the frame edge; keep revising until it prints no warning. Expect five to seven rounds. The sheet shows the icon on a light and a dark background at 512, 128, 32 and 16 points, and the two smallest magnified. From left to right under the large picture: 128, 32 and 16 points at true size, then 32 and 16 points magnified four times. Judge the shadow and the silhouette on both backgrounds. At 16 points it is enough that the silhouette and two or three masses of color survive; don't keep iterating for more than that.
4. Say plainly in your summary that the icon is rendered placeholder-quality art that a designer could replace.

**What `iconkit.py` provides (Blender)**

| Helper | For |
|---|---|
| `begin()` | Empties the scene, sets up Cycles for a transparent picture, returns `(out, size, samples)` from the command line |
| `stage(elev, azim, lens, …)` | Everything around the object: the top light, a shadowless fill from the camera side (`front_fill`), dim ambient light (`fill`), the shadow catcher, and a camera that fits the object to the frame the way system icons sit: resting on the bottom margin, nearly filling the frame (`bottom`, `top`, `side`; leave the defaults) |
| `reflector(location, size, strength)` | A glowing card only reflections can see: gives glass and polish their highlights without lighting anything |
| `principled(name, color, Roughness=…)`, `noisy(…)`, `wood(…)`, `glass(…)` | Materials: general, mottled (paper, leather, card), plank wood with grain, refractive glass |
| `hexc("#rrggbb")` | A color from a hex value, converted for the renderer |
| `node`, `link`, `coords`, `ramp`, `math_node`, `mix`, `bump` | Building procedural textures: ruled lines, borders, checks, grain |
| `box`, `lathe`, `grid`, `add_mesh` | Geometry at real size: bevelled box, turned shape from a profile, a surface from a function (with UVs), any mesh |
| `bevel`, `subsurf`, `solidify` | Rounded edges, smoothing, thickness |
| `scribble_line`, `strokes` | Unreadable handwriting as raised ink strokes on any plane |
| `render(out)` | Renders, saves, and trims the shadow to a tight contact shadow that hugs the object and ends before the frame edge |

**Rules for Blender scenes**

- Blender here is version 2.79: Python 3.5 (no f-strings; use `%` or `.format`) and the 2.7x names. Use the helpers where they exist. When calling Blender directly, the 2.79 forms are: `scene.objects.link(ob)` (not collections), `bpy.data.lamps` and `lamp_add` (not lights), `primitive_plane_add(radius=…)` and `primitive_uv_sphere_add(size=…)`, `matrix * vector` (not `@`), `mesh.uv_textures.new()`, `ob.to_mesh(scene, True, 'PREVIEW')`, `ob.select = True`, `scene.update()`, `scene.cycles.film_transparent`, a material's default node named `"Diffuse BSDF"`. There is no EEVEE. If unsure of a name, run a three-line script that prints `dir()` of the object.
- `blender279-cli` is a trimmed, background-only Blender: CPU rendering with Cycles, the Default, Filmic and Raw view transforms, the built-in font, and no add-ons beyond the standard importers and exporters, no presets, no window. Everything `iconkit.py` uses is there. The first run after installing takes a few seconds longer while it unpacks itself.
- Light: keep the ambient `fill` at 0.1 or less and light the faces toward the viewer with `front_fill`; a bright uniform world washes out the shadow. Start the top light near the defaults and raise `light_height` for tall objects.
- Shadow: `render()` shapes it for you. Don't try to make room for a wide soft shadow; if a tall or overhanging part darkens the desk oddly, move the top light a little with `light_offset`.
- Glass and metal need something to reflect: add one or two `reflector` cards. Let a liquid overlap slightly into its container's inner wall, or a silvery gap shows. An empty clear-glass object cannot be rendered on a transparent background with this Blender; give the glass contents or pick another object.
- Build boxes at their real size with `box()` (object scale stays 1), so procedural textures have the same scale on every part.
- Judge textures at 96 samples or more; at draft quality the denoiser smears fine grain.
- Camera: `elev` 50 to 60 for an object lying flat, 20 to 30 for one standing, with `azim` 20 to 25 so two sides show.

**What `iconkit.js` provides (three.js)** (read the file; it is short)

| Helper | For |
|---|---|
| `IK.color(0xrrggbb)` | Every material color. The renderer works in linear light; a plain hex color comes out washed and pastel. |
| `IK.texture(w, h, draw)`, `IK.noiseTexture(…)` | Surfaces painted on a 2D canvas: ruled paper, labels, grain. There are no image files to load. |
| `IK.random(seed)` | Repeatable squiggles and variation |
| `IK.environment(renderer)` | A studio environment for reflections on metal, glass and gloss; assign it to `scene.environment` |
| `IK.addLights(scene, extent, options)` | The key light from above, plus fill; casts shadows of one part on another. `extent` is half the width the shadows must cover. Options: `x`, `z` (where the light stands, in scene units, at height 10), `key` and `fill` (strengths). |
| `IK.groundShadow(extent, distance, layers)`, `IK.rectDistance(…)` | The soft black drop shadow on the desk, built from the object's footprint. `extent` is half the side of the shadow's square, about one and a half times the object's half-width. `distance(x, z)` returns how far a point on the desk is from the footprint; for a box, `IK.rectDistance(x, z, centerX, centerZ, halfWidth, halfDepth, turn)` where `turn` is the same angle as the object's `rotation.y`. |
| `IK.camera(elevation, distance, target, fov)` | A camera looking down at the object from an angle in degrees |
| `IK.frame(camera, objects)` | Fits the object to the frame the way system icons sit: resting on the bottom margin, nearly filling the frame. Changing the camera needs no re-tuning. |
| `IK.renderIcon(build)` | Renders, trims the shadow to a tight contact shadow that ends before the frame edge, and saves both icon files |

**Rules for three.js scenes**

- **An object lying flat** (a pad, a card, a disc): camera elevation 50 to 60 degrees, the default lights, the object turned about 10 degrees. The example scene is this case.
- **An object standing up** (a box, a bottle, a book on end): camera elevation 20 to 30 degrees, the object turned 20 to 25 degrees so two sides show, and the key light moved in front of it so the faces toward the viewer are lit: `IK.addLights(scene, extent, { x: -1.5, z: 3.5, key: 0.9, fill: 0.8 })`. With the default lights those faces come out gray.
- A utility's object is seen straight on instead: elevation near 0, no turn.
- Make the drop shadow with `IK.groundShadow`, not with the renderer's shadow maps, which are too hard-edged.
- For glass use `MeshPhysicalMaterial` with `transmission`; plain `opacity` gives a foggy shell.
- An extruded shape's texture coordinates are the shape's own coordinates in scene units, taken before any `translate`. To paint a texture across a shape that is `w` by `h` units, set the texture to `THREE.RepeatWrapping` with `repeat.set(1 / w, 1 / h)` and draw the shape starting at the origin; otherwise the texture smears or lands in the wrong place. The side walls are mapped separately (distance around the outline, then depth).
- Write the scene in ES5 (`var`, `function`), as the example is. JavaScript errors are printed by `render-scene`.

**Rules for both**

- Give the object at least one feature that no box, cylinder or sphere has: a curled corner, a bend, a taper, a bevel, a hand-shaped outline. Without one it looks like a pile of primitives.
- Give surfaces something: ruled lines, a label with squiggles (never readable text), grain or mottling for paper, wood or leather. Bare flat colors look like plastic.
- Keep the object's parts large and its colors distinct. Thin, wiry things (a paperclip, headphones, a pair of glasses) disappear at 16 points, and a dark object needs a light part to stay visible on a dark background.
- The object nearly fills the frame and rests on its bottom margin (about 4 percent clear below, 2 to 3 percent above), as the system's icons do; an icon with more space beneath it floats above its neighbors in the Dock. The shadow is a tight, dark contact shadow that ends before the frame edge. Both kits do this for you: don't override the framing to make room for a shadow, and fix whatever the sheet tool warns about.

**What neither method can do well.** Animals, faces, hands and other sculpted forms; anything that needs a photographic texture; anything that depends on readable lettering or a logo. If the app's natural symbol is one of these, pick a different, simpler object that tells the same story, and say so.

**If the person supplies artwork**, use it instead: scale a 1024 × 1024 master with `sips -z 512 512 master.png --out icon_512x512.png` and copy the master as `icon_512x512@2x.png`.

**2D fallback.** Where the build machine has neither renderer, copy `assets/templates/make-icon.m` and `icon-sheet.m` to `tools/` instead and replace the body of `DrawIcon()` with the app's object, drawn with `NSBezierPath`, `NSGradient` and `NSShadow` on a 512-point canvas. `build.sh` runs it the same way. The result is flatter; keep the shapes bold.

**Other pictures.** An app's windows show the user's content and standard controls. Most apps need no picture beyond their icon, and none is added for decoration: no illustration in an empty area, no welcome art, no picture beside a setting.

Render another picture only in these cases, unless the person asks for more:

- the document icon of the app's own file type (section 4), which carries the app icon's object;
- freestanding full-color icons where the rules already call for them, such as the panes of a preferences window with several panes (section 5), and no system image has the meaning.

Before rendering, look for a system image (section 7), then a bundled glyph (section 8). A toolbar of bezeled black glyphs stays that way; don't turn it into a row of color pictures because rendering them is possible.

When one of the cases applies, write one more scene file beside the icon's and render it by hand; `build.sh` renders only the app icon. Save the result in `Resources`.

```sh
# Blender: render a few times larger than needed, then scale down
blender279-cli --python tools/general-scene.py -- "$PWD/build/General.png" 256 200
sips -z 64 64 build/General.png --out Resources/General@2x.png
sips -z 32 32 build/General.png --out Resources/General.png
```

```js
// three.js: end the scene file with this in place of IK.renderIcon, and run build/render-scene tools/general-scene.html Resources
IK.renderImage(build, { "General.png": 32, "General@2x.png": 64 });
```

Follow the rules for that kind of picture: a freestanding icon is seen straight on, not from the app icon's raised viewpoint, and a set shares one scale, viewpoint and light. Look at each result at its real size before using it; a scene that reads at 512 points is often mush at 32, and needs fewer, larger parts.

## 4. Document icons

For document-based apps with their own file type.

- A sheet of paper with the top right corner folded down, shown as if floating just above the desktop with a soft shadow.
- Carries the app icon (or its key element) on the page, so the document is visibly related to the app. Shift the image down-left as needed so the folded corner doesn't hide it.
- A format badge (for example "TXT"), if wanted, is part of the page, not hanging off its edge: Lucida Grande Bold, black at 66 percent opacity. Sizes: 144 pt on the 1024-pixel image, 72 on 512, 36 on 256, 18 on 128, 9 on 64, 6.5 on 32; illegible squiggle at 16. Truncate a long badge at small sizes without an ellipsis.
- The same two files as the app icon (section 2), in its own `.iconset` folder in `Resources`, which `build.sh` converts to `.icns`; name it in the document type's `CFBundleTypeIconFile`.

For standard file types that the app merely opens (plain text, PNG), you need no document icon.

## 5. Toolbar icons

Two kinds; a toolbar uses one kind throughout.

**Template images inside toolbar controls** (the usual kind for main and document windows)
- Black shapes on transparency. The system ignores the color and uses only the alpha channel, drawing the image engraved, dimmed or inverted as the control's state requires.
- At most 19 × 19 points. Straight-on view. Solid shapes with sharp outlines and very little interior detail; mostly opaque (a mostly translucent image looks disabled). Anti-aliased. Visually centered.
- PDF is the recommended format because it scales to Retina by itself. PNG needs a 1x and an @2x file.
- In code: `[image setTemplate:YES]`. An image whose file name ends in "Template" is treated as a template automatically.
- To make one without a graphics app, draw it with `MVKTemplateImage()` from `MVKControls`: black `NSBezierPath` shapes or a character, inside a 16-point square. It is resolution-independent.

```objc
// The "i" of an Info or Details button.
NSImage *info = MVKTemplateImage(NSMakeSize(16, 16), ^(NSRect bounds) {
    NSDictionary *attributes = @{ NSFontAttributeName: [NSFont fontWithName:@"Georgia-BoldItalic" size:15] };
    NSSize size = [@"i" sizeWithAttributes:attributes];
    [@"i" drawAtPoint:NSMakePoint(NSMidX(bounds) - size.width / 2, NSMidY(bounds) - size.height / 2 + 1)
       withAttributes:attributes];
});

// A drawer or sidebar glyph: a window outline with its right third filled.
NSImage *panel = MVKTemplateImage(NSMakeSize(18, 14), ^(NSRect bounds) {
    NSRect frame = NSInsetRect(bounds, 1, 1);
    NSBezierPath *outline = [NSBezierPath bezierPathWithRoundedRect:frame xRadius:2 yRadius:2];
    [outline setLineWidth:1.5];
    [outline stroke];
    NSRectFill(NSMakeRect(NSMaxX(frame) - 6, NSMinY(frame), 6, NSHeight(frame)));
});
```
- Prefer the system-provided template images (section 7) whenever one has the meaning you need.

**Freestanding icons** (the usual kind for preferences windows; occasional elsewhere)
- Small full-color pictures with a clear outline, straight-on view, a little shadow beneath, restrained color.
- 32 × 32 points: PNG at 32 × 32 and 64 × 64 (@2x).
- If the icon is a well-known one from elsewhere in the system, don't redraw it in a different perspective.

All of an app's toolbar icons should be easy to tell apart, yet match one another in weight, size and perspective. Base them on objects or symbols people already associate with the action.

## 6. Sidebar icons

For rows in a source list.

- Template images: black plus transparency. More interior detail than a toolbar glyph (think of an X-ray of the object), still a sharp outline and straight-on view.
- Sizes 16 × 16, 18 × 18 and 32 × 32 points (for the small, medium and large sidebar settings). PDF recommended; PNG needs each size at 1x and @2x.
- The system inverts the image for a selected row. Check that it still reads when inverted; supply a separate selected version if it doesn't.
- No color.

## 7. System-provided images

Get one with `[NSImage imageNamed:NSImageNameAddTemplate]`. Each has one meaning. Use it only for that meaning; if nothing fits, draw your own rather than bending one.

**Template images for use inside controls** (toolbar controls, gradient buttons, scope buttons, segmented controls)

| Constant | Meaning |
|---|---|
| `NSImageNameAddTemplate` | Add an item |
| `NSImageNameRemoveTemplate` | Remove an item |
| `NSImageNameActionTemplate` | Action menu (the gear). Never "settings", "build" or "advanced". |
| `NSImageNameShareTemplate` | Share menu |
| `NSImageNameQuickLookTemplate` | Preview with Quick Look. Never "zoom" or "search". |
| `NSImageNameGoLeftTemplate`, `NSImageNameGoRightTemplate` | Back, forward |
| `NSImageNameIconViewTemplate`, `NSImageNameListViewTemplate`, `NSImageNameColumnViewTemplate`, `NSImageNameFlowViewTemplate` | View as icons, list, columns, Cover Flow |
| `NSImageNamePathTemplate` | Show the item's path |
| `NSImageNameRefreshTemplate` | Refresh or reload |
| `NSImageNameStopProgressTemplate` | Stop the current process |
| `NSImageNameLockLockedTemplate`, `NSImageNameLockUnlockedTemplate` | The item is locked (click to unlock); unlocked (click to lock) |
| `NSImageNameSmartBadgeTemplate` | Create a smart item |
| `NSImageNameSlideshowTemplate` | View as a slide show |
| `NSImageNameBluetoothTemplate` | Connect by Bluetooth |

`NSImageNameEnterFullScreenTemplate` and `NSImageNameExitFullScreenTemplate` are deprecated; the title-bar button is the full-screen control.

**Freestanding images for the window body** (borderless buttons, no control around them)

| Constant | Meaning |
|---|---|
| `NSImageNameStopProgressFreestandingTemplate` | Stop this process (beside a progress indicator in a list) |
| `NSImageNameRefreshFreestandingTemplate` | Refresh or retry |
| `NSImageNameRevealFreestandingTemplate` | Reveal the contents of, or details about, the item |
| `NSImageNameFollowLinkFreestandingTemplate` | Open the link in a new window |
| `NSImageNameInvalidDataFreestandingTemplate` | The value beside it is not valid |

**Full-color images for freestanding toolbar items**

| Constant | Use |
|---|---|
| `NSImageNamePreferencesGeneral` | General pane of a preferences window |
| `NSImageNameAdvanced` | Advanced pane |
| `NSImageNameUserAccounts` | Accounts pane |
| `NSImageNameInfo` | Show or hide an Info or inspector window |
| `NSImageNameFontPanel` | Show or hide the Fonts window |
| `NSImageNameColorPanel` | Show or hide the Colors window |
| `NSImageNameNetwork`, `NSImageNameBonjour`, `NSImageNameComputer`, `NSImageNameFolderSmart`, `NSImageNameFolderBurnable` | The system entities they depict |

These color images are not templates and cannot go inside toolbar controls.

**Permissions**: `NSImageNameUser`, `NSImageNameUserGroup`, `NSImageNameEveryone`, to show who has access instead of Unix permission strings.

**Dragging**: `NSImageNameMultipleDocuments` as a fallback image for a multi-item drag.

File and folder icons come from `[[NSWorkspace sharedWorkspace] iconForFile:]` and `iconForFileType:`; the caution icon from `NSImageNameCaution` (alerts add it themselves).

## 8. Bundled glyphs (GPL-licensed)

`assets/glyphs/` holds ready-made images for commands that have no system image. Look here after section 7 and before drawing one yourself.

**These images carry a licence condition.** They come from Transmission 3.00 and CotEditor 1.5.4 and are licensed under the GNU General Public License. An app that includes any of them must itself be distributed under the GPL, version 2:

1. Before using one, tell the person: "These glyphs are GPL-licensed. Using them means the app must be released under the GPL, with its source code available to anyone who receives it." Use them only if they agree. Otherwise use a system image or draw the glyph with `MVKTemplateImage()`.
2. Copy `assets/glyphs/GPL-2.0.txt` and `assets/glyphs/CREDITS.txt` into the project's `Resources` folder so they ship inside the app.
3. Add the text of `CREDITS.txt` to `Resources/Credits.rtf`, which the About window shows.
4. Note it in `DESIGN.md` and in your summary.

To use an image, copy its file (and the `@2x` file beside it, where there is one) into `Resources` and load it by name: `[NSImage imageNamed:@"ToolbarInfoTemplate"]`. A name ending in "Template" is treated as a template image automatically.

**Template glyphs for toolbar controls and gradient buttons** (`assets/glyphs/transmission/`, PNG at 1x and 2x; use at their own size, don't scale up)

| File | Shows | Use for |
|---|---|---|
| `ToolbarCreateTemplate` | Page with a plus | New item, new document |
| `ToolbarOpenTemplate` | Open folder | Open |
| `ToolbarRemoveTemplate` | Circle with a slash | Remove, delete |
| `ToolbarInfoTemplate` | Italic "i" | Show info, inspector, details |
| `ToolbarFilterTemplate` | Magnifying glass | Find, filter |
| `ToolbarOpenWebTemplate` | Globe | Open a web address, go online |
| `ToolbarPauseAllTemplate`, `ToolbarPauseSelectedTemplate` | Pause in a circle; pause bars | Pause all; pause the selection |
| `ToolbarResumeAllTemplate`, `ToolbarResumeSelectedTemplate` | Circular arrow in a circle; circular arrow | Resume or refresh all; the selection |
| `CleanupTemplate` | Recycling arrows | Clean up, clear finished items |
| `PinTemplate` | Pushpin | Pin, keep in place |
| `TurtleTemplate` | Turtle | A slow or limited mode |
| `UpArrowTemplate`, `DownArrowTemplate` | Small arrows | Upload and download, or up and down, in a status line |
| `PriorityHighTemplate`, `PriorityNormalTemplate`, `PriorityLowTemplate` | Chevron up, dot, chevron down | Priority, in a list row or segmented control |

**Template glyphs, vector** (`assets/glyphs/coteditor/`, PDF)

| File | Shows | Use for |
|---|---|---|
| `editTemplate` | Pencil | Edit |
| `clearTemplate` | X in a filled circle | Clear a field or a list |
| `lockedTemplate` | Crossed-out pencil | Read-only, not editable |
| `leftAlignTemplate`, `centerAlignTemplate`, `rightAlignTemplate` | Arrow against a bar | Shift or align left, center, right |
| `swapArrowTemplate` | Double-headed arrow | Swap two values |
