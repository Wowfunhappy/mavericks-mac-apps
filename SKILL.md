---
name: mavericks-mac-apps
description: Design and build native Mac apps for OS X 10.9 Mavericks that look and behave like Apple's own Mavericks apps, using only the Xcode command line tools (no Xcode, no Interface Builder). Also covers background software built as a preference pane with a background agent. Use this whenever you create, extend, restyle or review an app, window, menu bar, dialog, preferences window, preference pane, toolbar, drawer or icon that will run on OS X 10.9 - including when a request on this machine just says "make an app" or "add a window" - and read it before deciding whether an app is document-based or laying out its menus.
---

# Building Mac apps for OS X 10.9 Mavericks

You are building for a Mac running OS X 10.9. People using it expect apps that look and behave like the ones Apple shipped in late-2013 / early-2014: TextEdit, Preview, Mail, Finder, Safari, Calendar. Most of what you know about Mac apps comes from later systems, iOS and the web, so your defaults are often wrong here. This skill replaces those defaults.

The environment has the Xcode **command line tools** only. There is no Xcode, no Interface Builder, no `xcodebuild`, no nib compiler. Every window and every menu is built in Objective-C code and the `.app` bundle is assembled by hand. That is why menus go wrong so often: nothing gives you a correct menu bar for free. The templates in `assets/templates/` do.

## When a request conflicts with these rules

The rules in this skill are how an app on this Mac is expected to look and behave. Where they are silent, either use one of Apple's own Mavericks apps as a reference (TextEdit, Mail, Finder, Preview, etc) or make a judgement call based on design principles (see "When no rule covers it"). Never settle it by what later versions of macOS, iOS or the web would do.

If the person asks for something that breaks a rule (a Settings button in the toolbar, a hamburger menu, etc), raise the issue with them.

1. **What conflicts**: the specific thing they asked for and the rule it breaks.
2. **Why the rule exists**: what a Mac user would expect instead and what goes wrong for them otherwise, in a sentence or two.
3. **The options**: the conforming way to get what they are after (name the standard element and how it would work for their case), any middle path, and building it exactly as asked.

Recommend one, then do what they choose. If you cannot ask (you are working unattended), build the conforming option that best serves what they wanted, and say so prominently in your summary with the same three points, so they can have it changed.

## Workflow

Work in this order. The first three steps are design decisions; write them into a short `DESIGN.md` in the project before writing UI code, because agents that skip this step get the app type and the menus wrong.

1. **Classify it**: an app or background software, and if an app, document-based or not. See the next section; details in `references/app-structure.md` and `references/background-software.md`.
2. **Choose a container for each piece of UI** (window, toolbar, source list, drawer, popover, panel, sheet). See the table below; details in `references/windows.md`.
3. **Write out the whole menu bar** as an indented list with shortcuts. See "Menus" below; the full specification is `references/menus.md`. Read it every time.
4. **Build** from the templates, with the rules in `references/building-without-xcode.md`. Run `scripts/check-toolchain.sh` once at the start.
5. **Verify**: build with no warnings, launch the app, run the menu self-check (`MVK_DUMP_MENUS=1`), and go through the checklist at the end of this file.

`DESIGN.md` needs only: app type and the one-sentence reason, the list of windows with their containers (naming each drawer), the menu bar tree, any departures from the rules that the person chose, and any decision made from principles because no rule applied.

## Step 1: Is it an app at all, and is it document-based?

**First check that it is an app.** An app has a window the user works in. If the thing only runs in the background and the user's whole interaction is choosing its settings (remapping keys, syncing a folder, downloading on a schedule), don't build an app: build a background agent and a preference pane for System Preferences. It gets no Dock icon, no menu bar and no window of its own. The pane holds settings only, with no switch for the product and no status of the agent; the agent runs whenever the settings give it something to do. Follow `references/background-software.md` and the templates in `assets/templates/prefpane/` instead of Steps 2 to 4; Step 5's rules for controls, text and layout still apply to the pane.

An app that stays open all day (a mail client, a music player) is still an app.

**If it is an app, decide whether it is document-based.**

Decide by what the user's content is, not by what the app does to it.

**Document-based** means each piece of the user's work is a separate file that the user names, keeps in the Finder, opens several of side by side, and hands to other people. Text, drawings, spreadsheets, images, presentations, diagrams, any "editor" or "viewer" of files. Models: TextEdit, Preview, Pages, Keynote.

**Not document-based** covers everything else:

- **Library apps**: one collection that the app looks after, with no files for the user to manage. Notes, to-dos, contacts, music, photos, mail, bookmarks, recipes, budgets, journals, feeds. Models: iTunes, iPhoto, Mail, Contacts, Calendar, Reminders, Notes.
- **Utilities**: one window that performs a task or shows live state. Calculators, converters, monitors, timers, system tools, games. Models: Calculator, Activity Monitor, System Preferences.

Three questions settle most cases. If all are yes, it is document-based; if any is no, it is not.

1. Would the user want two of these open in separate windows at once?
2. Would the user email one of them to someone, or back one up on its own?
3. Does the user think of each one as having a name and a place in their folders?

The two classic mistakes: making a library app document-based (a to-do list that asks you to save a file), and writing an editor as a single window with its own Open and Save buttons instead of real documents.

What follows from the answer:

| | Document-based | Not document-based |
|---|---|---|
| Foundation | `NSDocument` subclass, always. Never hand-roll documents. | App delegate owns one main window |
| Launch and Dock click with no windows | New untitled window (`NSDocument` names it) | The main window |
| Window title | Document's display name | The app's name |
| Saving | Auto Save and Versions on (`+autosavesInPlace` returns `YES`). No "unsaved changes" prompts on quit. | Save each change as it is made. No File > Save, no prompts. |
| File menu | New, Open…, Open Recent, Close, Save, Duplicate, Rename…, Move To…, Revert To, Page Setup…, Print… | "New *Thing*" commands first, then Import…/Export…, Close, Print…. Rename the menu if another word fits (Terminal calls it Shell). No Open/Save for files that don't exist. |
| Closing the last window | App keeps running | Quit, unless the app is still doing something (playing, downloading, monitoring) |
| Extra structure | Usually a toolbar; drawers for per-document extras | Often a source list on the left; drawers for per-window extras |
| Info.plist | `CFBundleDocumentTypes` with `NSDocumentClass` | No document types |

An app can import or export files without being document-based (iTunes imports music). Put those commands in the File menu as "Import…" and "Export…".

## Step 2: Choose the right container

| You need to show | Use | Not |
|---|---|---|
| The user's content | The window body | |
| The handful of commands used most | Toolbar, with every item also in a menu | A row of push buttons across the window top |
| Primary navigation, or the list of collections | Source list (sidebar) at the left, at most two levels deep | A drawer, tabs, a pop-up menu |
| Search and filter controls for what's in the window | Search field in the toolbar; scope bar under it | |
| Secondary controls or information for **this window**, wanted often but not always | **Drawer** | A panel, a popover, a collapsible pane |
| A few controls needed for a moment, tied to one button or spot | Popover | A modal dialog |
| Tools or attributes that serve **every** document and should float | Panel or inspector | A drawer on each window |
| A question that must be answered before this window's work continues | Sheet on that window | A free-floating modal dialog |
| A problem or risk of data loss the user must act on | Alert (as a sheet if it concerns one window) | A popover, a banner, a custom window |
| Settings changed rarely | Preferences window, opened with ⌘, | A toolbar button, a Settings tab |
| Two to six peer groups of controls in one spot | Tab view | A pop-up menu that switches panes |
| Something happened while the app is in the background | Notification Center; Dock badge for a count | A custom floating notice |

If what you need to show fits none of these rows, don't invent a container from another platform; work it out from "When no rule covers it".

## Step 3: Menus

Every app shows its commands in the one menu bar at the top of the screen. The full specification, with every standard item, its shortcut and its action selector, is in `references/menus.md`. These are the rules agents break most:

- **Order**: *AppName*, File, Edit, Format, View, your own menus, Window, Help. The app menu and the Window menu are always present. Include Edit in any app that has a text field, because text fields in dialogs need Undo, Cut, Copy and Paste. Include View if any window has a toolbar or can go full screen. Your own menus go between View and Window.
- **App menu holds app-wide items only**: About *AppName*, Preferences… (⌘,), Services, Hide *AppName* (⌘H), Hide Others (⌥⌘H), Show All, Quit *AppName* (⌘Q). Preferences and Quit never go in File. Help items never go in the app menu.
- **Every command in the app is in a menu.** Toolbar buttons, contextual menus, Dock menus, drawers and keyboard shortcuts are second routes to commands that are already in the menu bar, never the only route.
- **Dim, don't hide.** A command that can't be used right now stays visible and dimmed. Menu titles are never dimmed.
- **Names**: title-style capitalization, verbs for actions ("Add Account"), adjectives for attributes ("Bold"), no articles, one word for menu titles.
- **Ellipsis (…)** when the command needs more input from the user before it can act (Open…, Print…, Preferences…, Find…, Export…). None when it acts at once (New, Duplicate, Close) or just opens a panel or window to look at (Show Fonts, Show Inspector, Get Info, About). Use the single character `…` (Option-;), never three periods.
- **Toggles**: for something shown or hidden, one item whose title flips ("Show Toolbar" / "Hide Toolbar"). For an attribute that is on or off, a checkmark ("Bold"). Never a checkmark next to "Show …".
- **Shortcuts**: only for frequent commands. Never reuse a reserved or standard shortcut for something else; check `references/keyboard-shortcuts.md` before inventing one. List modifiers in the order Control, Option, Shift, Command.
- **Contextual menus**: a short subset of menu-bar commands for the thing clicked, no shortcuts shown, no default item.
- **No menu bar inside a window, no hamburger or "more" menus, no icon-only menu titles.**

Start from `assets/templates/MVKMainMenu.m`. It builds a correct menu bar in code for either app type and lets AppKit supply what it supplies automatically (window list, Services, Open Recent, the Revert To submenu, Help search field, Undo titles, Start Dictation and Special Characters…). Add your own menus and items with its helper methods; don't rewrite the standard ones. AppKit silently strips a shortcut that duplicates a standard command's, so run the self-check after adding any.

## Drawers

**Use a side drawer wherever one makes sense, and prefer it to a panel, a popover or a collapsible in-window pane when it does.**

A drawer makes sense when all of these hold:

- The content belongs to **one window** (one document, or the app's main window), not to the app as a whole.
- It is **secondary**: details, options or supporting material, not the main content and not the main navigation.
- The user wants it **often but not constantly**, and wants to see the whole window while using it.

Typical good drawers: details or info about the selected item; notes or comments on a document; per-document options; attachments; history, activity or log output; search results; a palette of things to drag into the window; a shelf to drop things onto.

Use something else when: it is the primary way to navigate (source list); it must be answered before continuing (sheet); it is a quick one-off tied to a button (popover); it serves all documents at once (panel); it is a preference (preferences window).

A window with a drawer does not go full screen, because a full-screen window has no room for one. When a window would suit both, give it the drawer outside of full screen and a side panel within full screen, or reconsider whether your app needs full screen.

Build every drawer with `assets/templates/MVKDrawerController.{h,m}`, which implements the rules for how a drawer behaves; the full list is in `references/windows.md` section 7. In short: open on the left or right edge with room; stay smaller than the parent; remember size and open state; close when dragged too small; close on minimize and reopen after; open when something droppable is dragged near; controls stay active with the window; a "Show *Name*" / "Hide *Name*" item in the View menu and, usually, a toolbar button.

## What Mavericks looks like

Use the standard AppKit controls and let the system draw them. Do not restyle them, and do not bring in conventions from later systems or other platforms. On 10.9 there is:

- **Lucida Grande** as the system font (13 pt regular in menus, dialogs and full-size controls). Ask for `[NSFont systemFontOfSize:[NSFont systemFontSize]]` and never name a font for UI text.
- A light gray gradient title bar and toolbar, with the full-screen arrows at the right end of the title bar. The green button zooms; it does not go full screen.
- Push buttons with text only; the default button in a dialog is blue and pulses.
- Checkboxes, not switches. Sheets, popovers, drawers, source lists, scope bars.
- "Preferences…" in the app menu (never "Settings").
- Small black template images in toolbar controls (`NSImageNameActionTemplate` and friends), not colored glyphs.

There is no dark mode, no translucent sidebar, no toolbar merged into the title bar, no window tabs, no symbol font, no "sidebar toggle" in the title bar, no flat borderless buttons, no cards, no floating action buttons, no toasts, no onboarding carousels. Don't draw imitations of any of them. `references/building-without-xcode.md` lists the newer APIs and constant names that do not exist on 10.9.

Words matter as much as pixels: title-style capitalization for menus, buttons and tabs; sentence style for checkboxes, radio buttons and messages; a colon after a label that introduces a control; user terms, not developer terms. See `references/text-and-layout.md`. Use few of them: a control gets a label, and a sentence of explanation only when the user could not choose correctly without it. Never describe edge cases or how a feature works.

## When no rule covers it

The rules in this skill are Apple's design principles applied to standard situations. For anything they don't cover (a custom view, an unusual interaction, a choice between two allowed designs), first check that it isn't a standard element in disguise, then decide from the principles themselves:

- **Mental model.** Start from how the user already thinks about the task, in their words. Their objects and steps shape the windows, menus and toolbars. Keep the basic parts prominent, keep needed features within easy reach, and make clickable things look clickable.
- **Metaphors.** Build on familiar real-world ideas (folders, albums, playlists, a trash can) without inheriting their physical limits.
- **See and point.** The user sees an object, selects it, then chooses an action from visible choices: noun, then verb. Nothing has to be remembered or typed as a command.
- **Explicit and implied actions.** A menu command states its result; a drag implies it. Use an implied action only when the objects, the gesture and the consequence are all recognizable.
- **Direct manipulation.** Where people would expect to handle the thing itself, let them drag, resize or move it, and show the effect at once. Don't route it through a dialog of controls.
- **User control.** The user starts and directs actions. Don't withhold capabilities for their own good; warn before accidental data loss, then let them proceed.
- **Feedback and communication.** Acknowledge every action, show progress for long ones, and when something can't be done say why and what to do instead.
- **Consistency.** With OS X, within the app, with the app's earlier versions, and with what users expect.
- **WYSIWYG.** The screen matches the output, changes show immediately, and every feature can be found.
- **Forgiveness.** Make actions reversible so exploring is safe. Frequent alerts are a sign of a design flaw.
- **Perceived stability.** A fixed, finite set of objects and actions; unavailable things dim rather than vanish; what the user arranged stays arranged.
- **Aesthetic integrity.** Well organized and restrained; few graphics; every element behaves the way it looks.

When principles pull apart: protect the user's work first, then match their expectations, then favor the direct and visible, then the clean. Record each such call in `DESIGN.md` in one line that names the principle, so the person can see and overrule it. `references/principles.md` has the full text, examples, and a table of which rules come from which principle.

## Step 4: Build

Read `references/building-without-xcode.md` before the first build. The short version:

- Objective-C with ARC, AppKit, all UI in code. No Swift, no nibs, no storyboards, no asset catalogs.
- Copy from `assets/templates/` into the project: `main.m` and `AppDelegate.h`; `AppDelegate.m` (single-window app) or `AppDelegate-document.m` plus `Document.h` and `Document.m` (document-based app); `MVKMainMenu.{h,m}` (menu bar plus self-check); `MVKControls.{h,m}` (standard controls with the right styles and fonts); the matching `Info.plist`; `build.sh`; and the icon files (`icon-blender/` or `icon3d/`, plus `icon-sheet.m`).
- Add `MVKDrawerController.{h,m}` if the app has drawers (one controller object per drawer) and `MVKPreferencesWindowController.{h,m}` for the preferences window. Don't hand-roll either.
- Build the menu bar in `applicationWillFinishLaunching:`, before any window appears.
- Lay out with Auto Layout and the standard-spacing dashes of the visual format language (`|-[label]-[field]-|`), so AppKit applies the Aqua spacing that Interface Builder's guides would have given.
- `./build.sh` compiles with `clang`, assembles `build/AppName.app` and validates the plist. Launch with `open build/AppName.app`.
- `build.sh` sets the app's version to the build date (`2014.03.21`). Leave it that way unless there is a reason to number versions differently.

The templates compile with zero warnings as they are. A warning or a failed self-check after you have added code points at the code you added.

## Step 5: Verify before you call it done

Run the app; do not stop at "it compiled". Then check:

**Structure**
- [ ] App type matches Step 1, and the behavior table for that type holds (launch window, title, saving, last-window-closed, Dock click).
- [ ] Document-based apps use `NSDocument` with Auto Save; nothing asks the user to save on quit.
- [ ] Window size and position are remembered between launches; new windows are not under the Dock or straddling two screens.

**Menus** (run `./build.sh check`, which launches the app with `MVK_DUMP_MENUS=1`; read the printed menu tree and its warnings)
- [ ] Menu order is right; the app menu and Window menu are complete; Help is last.
- [ ] Every toolbar, contextual, Dock and drawer command also appears in the menu bar.
- [ ] No command is missing its ellipsis or has one it shouldn't; no three-period ellipses.
- [ ] No reserved or standard shortcut is reused; no two items share a shortcut.
- [ ] Unavailable commands dim rather than vanish.

**Windows and controls** (take a screenshot of every window and look at it)
- [ ] Nothing is clipped, truncated, overlapping or misaligned: every icon fits inside its button, every label and list row shows its whole text, baselines line up.
- [ ] Only standard controls, each used for its documented purpose, one control size per window.
- [ ] Each toolbar is one style throughout: bezeled controls holding black template images or words, or freestanding full-color icons with no bezel. Never a color image inside a bezeled button. The window body contains no toolbar-style controls.
- [ ] Dialogs: action button rightmost, Cancel to its left, Esc and ⌘. cancel, the default button is the safe choice, buttons are named with verbs rather than "OK" where there is an action to name.
- [ ] Alerts have both a message and informative text, and exist only for things the user must act on. An alert whose action destroys data is built with `MVKDestructiveAlert()`.
- [ ] Drawers are used wherever they fit (see "Drawers"), and follow the behavior rules.
- [ ] No window can be resized so small that content is cut off or overlaps: each window has a minimum size, and each drawer has its `minimumHeight` set.
- [ ] Preferences window: not resizable, no minimize or zoom, titled with the current pane, takes effect immediately, no OK or Apply.

**Judgment calls**
- [ ] Anything not covered by a rule was decided from the principles, uses no convention from a later system or another platform, and is noted in `DESIGN.md`.

**Text**
- [ ] Capitalization style is right for each element type; labels before controls end with a colon.
- [ ] No developer jargon, no file paths in titles or menus, no raw filename where a display name belongs.
- [ ] No text explains what the user does not need explained: every sentence of static text in a window changes what the user would do, and none describes edge cases or how a feature works (`references/text-and-layout.md` section 5).

**Bundle**
- [ ] `Info.plist` passes `plutil -lint`, `CFBundleName` is 16 characters or fewer, `LSMinimumSystemVersion` is 10.9, `NSHighResolutionCapable` is true.
- [ ] The app has an icon that depicts this app's own subject (not the example notepad), is not an iOS-style rounded square, still reads at 16 points on the preview sheet, and draws no warning from the sheet tool (it sits low and large in its frame like the system's icons, with nothing cut off at the edge).
- [ ] No placeholders remain in `Info.plist`: the copyright line, the category, and a bundle identifier other than `com.example.…` when the person has given one.

## Reference files

Read the one that matches what you are working on. `menus.md` and `app-structure.md` are worth reading on every new app.

| File | Read it when |
|---|---|
| `references/principles.md` | Designing anything the rules don't cover: custom views and controls, unusual interactions, choosing between allowed options |
| `references/app-structure.md` | Classifying the app; implementing `NSDocument` or a single-window app without nibs; launch, quit, Dock, Resume and saving behavior |
| `references/menus.md` | Designing or changing any menu: menu bar, contextual, Dock, pop-up |
| `references/keyboard-shortcuts.md` | Assigning any keyboard shortcut |
| `references/windows.md` | Designing any window, toolbar, source list, drawer, popover, panel, sheet, dialog, alert, preferences or About window |
| `references/controls.md` | Choosing or labeling a control; the 10.9 class and style constant for each |
| `references/text-and-layout.md` | Writing any user-visible text; fonts; spacing and alignment |
| `references/system-integration.md` | Dock, Finder, Notification Center, sharing, drag and drop, full screen, help, accessibility, localization, printing, preferences storage |
| `references/icons-and-images.md` | Making the app icon, document icons, toolbar or sidebar icons; using system-provided images |
| `references/building-without-xcode.md` | Before the first build; when something fails to compile, launch or look right |
| `references/background-software.md` | The thing runs in the background and has no window of its own: preference pane plus background agent |

Templates in `assets/templates/`:

| File | What it is |
|---|---|
| `main.m`, `AppDelegate.h` | Entry point and delegate header for both app types |
| `AppDelegate.m`, `Info-app.plist` | Single-window app: main window, quit and Dock-click behavior |
| `AppDelegate-document.m`, `Document.h/.m`, `Info-document.plist` | Document-based app: `NSDocument` subclass with Auto Save, window placement, printing |
| `MVKMainMenu.h/.m` | The standard menu bar for either type, helpers for adding to it, and the self-check |
| `MVKControls.h/.m` | Standard controls with the right bezel, size and font; toolbar buttons (icon or text), segments and items |
| `MVKDrawerController.h/.m` | A drawer that follows the drawer rules, with its View menu item |
| `MVKPreferencesWindowController.h/.m` | The standard preferences window with a pane toolbar |
| `icon-blender/` | The app icon rendered with `blender279-cli`: an example scene and its helper library (`icons-and-images.md` section 3). Preferred when `blender279-cli` is installed. |
| `make-document-icon.m` | The icon for the app's own document type, made from the app icon |
| `icon3d/` | The app icon rendered with three.js: an example scene, its helper library, three.js, and the render tool |
| `icon-sheet.m` | Makes the icon preview sheet for either method |
| `make-icon.m` | 2D fallback for the icon, for a build machine that cannot render the 3D scene |
| `build.sh` | `./build.sh`, `./build.sh run`, `./build.sh check` |
| `prefpane/` | Preference pane and background agent: `MyAppPane.h/.m`, `MyAppAgent.m`, `MyAppShared.h`, their two `Info.plist` files and their own `build.sh` (`./build.sh`, `./build.sh install`, `./build.sh uninstall`) |

Ready-made black template glyphs for toolbar controls are in `assets/glyphs/`. They are GPL-licensed: read `references/icons-and-images.md` section 8 and get the person's agreement before using any.
