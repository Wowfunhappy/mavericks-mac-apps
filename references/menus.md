# Menus

Contents
1. Rules for every menu
2. The menu bar: which menus, in what order
3. App menu
4. File menu
5. Edit menu
6. Format menu
7. View menu
8. Your own menus
9. Window menu
10. Help menu
11. Naming, ellipses, grouping, toggles, symbols, submenus
12. Contextual menus, Dock menus, Action menus, menu bar extras
13. What AppKit does for you (and what it doesn't) when there is no nib
14. Mistakes to check for

In the tables, **Expected** means every app provides the item unless it truly cannot support it. Other items are optional, but if you offer the function, use this name, position and shortcut.

Symbols: ⌘ Command, ⇧ Shift, ⌥ Option, ⌃ Control.

## 1. Rules for every menu

- An app has exactly one menu bar, at the top of the screen. Never put a bar of menus inside a window.
- The menu bar is the complete catalog of what the app can do. Every command offered in a toolbar, contextual menu, Dock menu, Action menu, drawer or by a keyboard shortcut is also a menu bar item. The reverse is not required: most menu commands have no toolbar button.
- Hiding a command behind a modifier key (a "dynamic" item) or in a contextual menu is acceptable only as a shortcut to something reachable another way. Don't use dynamic items just to shorten a menu.
- A command that does not apply right now is dimmed, not removed. Menu titles, and the titles of items that open submenus, are never dimmed, so people can always look inside.
- Opening a menu does nothing by itself. An action happens only when an item is chosen.
- Menus are fixed lists that people learn. Don't reorder or rewrite them as the app's state changes, apart from the documented toggles and the lists that grow by nature (Open Recent, the window list, History).

## 2. The menu bar

Left to right:

| Menu | Include |
|---|---|
| (Apple) | Supplied by the system. You cannot change it. |
| *AppName* | Always |
| File | In document-based apps always. In other apps it holds the New commands, Import/Export, Close and Print; rename it if another word fits better (Terminal: Shell), or leave it out if nothing belongs in it. |
| Edit | In any app that has a text field anywhere, including in its dialogs and sheets, because text fields need Undo, Cut, Copy and Paste. |
| Format | Only if the app formats text. May instead be a submenu of Edit. |
| View | If any window has a toolbar or can go full screen, or the app has other ways to change how content is shown. |
| *your menus* | As needed, between View and Window |
| Window | Always, even in a one-window app, so Minimize and Zoom are reachable from the keyboard |
| Help | If the app has onscreen help. Always the last of the app's menus. |

If the bar is too crowded, the system drops menus from the right, so keep titles short.

## 3. App menu

Items that concern the app as a whole, in this order:

| Item | Shortcut | Expected | Action | Notes |
|---|---|---|---|---|
| About *AppName* | | Yes | `orderFrontStandardAboutPanel:` | |
| — | | | | Always a separator here |
| Preferences… | ⌘, | Yes | your `showPreferences:` | Omit only if the app has no preferences at all |
| *app-specific items* | | | | After Preferences, optionally after a separator (for example "Provide *AppName* Feedback") |
| — | | | | |
| Services ▸ | | Yes | submenu passed to `setServicesMenu:` | The system fills it |
| — | | | | |
| Hide *AppName* | ⌘H | Yes | `hide:` | |
| Hide Others | ⌥⌘H | Yes | `hideOtherApplications:` | |
| Show All | | Yes | `unhideAllApplications:` | |
| — | | | | |
| Quit *AppName* | ⌘Q | Yes | `terminate:` | Last, alone in its group |

- The menu's title is the app's name, shown in bold by the system. Use one word if possible. If the name is long, supply a short name of 16 characters or fewer (`CFBundleName`) and use that same short name in About, Hide and Quit.
- No version number in the name.
- No Help items here, and no document-specific settings. Document-specific settings go in File under a specific name such as "Page Setup…", never "Preferences".

## 4. File menu

Each command acts on one file, usually a document.

**Document-based app**

| Item | Shortcut | Expected | Action | Notes |
|---|---|---|---|---|
| New | ⌘N | Yes | `newDocument:` | No ellipsis |
| Open… | ⌘O | Yes | `openDocument:` | |
| Open Recent ▸ | | No, but include it whenever there is Open… | automatic | **Added by `NSDocumentController`** directly below the item whose action is `openDocument:`. Do not create it. Names only, newest first; same-named files are told apart by their folder; files that no longer exist drop out; ends with a separator and "Clear Menu". |
| — | | | | |
| Close | ⌘W | Yes | `performClose:` | While Option is held it becomes **Close All** (⌥⌘W) |
| Close File | ⇧⌘W | No | | Only if one file can have several windows |
| Save | ⌘S | No | `saveDocument:` | Its job is to give a document a name and a place, not to protect work. Create it as "Save…" (an untitled document gets a dialog); AppKit shows it as "Save" while the front document has a name. |
| Duplicate | ⇧⌘S | Yes | `duplicateDocument:` | Replaces Save As. The next item, "Save As…" (⌥⇧⌘S, `saveDocumentAs:`), is its Option-key alternate. |
| Rename… | | Yes | `renameDocument:` | Renames the document in place |
| Move To… | | Yes | `moveDocument:` | Moves the document to another folder |
| Export As… | | No | yours | Only for formats the app cannot open. The original stays open; the exported file is not opened. |
| Save All | | No | | Rarely needed with Auto Save |
| Revert to Saved | | Yes | `revertDocumentToSaved:` | Create one item with this action. With Auto Save on, AppKit turns it into a **Revert To ▸** submenu (Last Opened, Last Saved, Browse All Versions…) and asks for confirmation in a sheet before reverting. |
| — | | | | |
| Page Setup… | ⇧⌘P | No | `runPageLayout:` | Paper size, orientation, scaling; saved with the document |
| Print… | ⌘P | Yes | `printDocument:` | |

- "Save As…" (⇧⌘S in older apps) is a legacy command. Don't show it as a regular item. It may exist as the Option-key alternate of Duplicate (⌥⇧⌘S), as Mavericks' own apps do.
- With no document open, AppKit dims Close, Save, Duplicate, Rename…, Move To…, Page Setup… and Print…; New, Open… and Open Recent stay available. This matches TextEdit and needs no code.
- No "Save a Copy", "Save To", or one command per export format.
- Document-specific settings sit above the printing commands, under a specific name; Page Setup… comes directly above Print….
- If the app shares content, add a **Share ▸** submenu here with the same entries, in the same words, as the toolbar's Share button.
- Find… may live here instead of in Edit if what the app searches for is files.

**App that is not document-based**

This menu creates things and deals with files. In order: the New commands, most used first ("New Note" ⌘N, then "New Folder"), Import…, Export…, Close (⌘W), Page Setup…, Print… (⌘P). Notes, Contacts, Reminders and Calendar all do this. Commands that act on an existing item (Delete Note, Move to Folder) go in that object's own menu between View and Window, not here. Call the menu File unless another word describes its contents better: Terminal names it Shell and starts it with New Window. Remove it only when nothing but Close would remain, and then put Close in the Window menu. Never show Open…, Save or Revert for files the user cannot see.

## 5. Edit menu

| Item | Shortcut | Expected | Action | Notes |
|---|---|---|---|---|
| Undo | ⌘Z | Yes | `undo:` | Reads "Undo *Action*" (for example Undo Typing). When nothing can be undone it reads "Can't Undo" and is dimmed. |
| Redo | ⇧⌘Z | Yes | `redo:` | Reads "Redo *Action*" |
| — | | | | |
| Cut | ⌘X | Yes | `cut:` | |
| Copy | ⌘C | Yes | `copy:` | |
| Paste | ⌘V | Yes | `paste:` | |
| Paste and Match Style | ⌥⇧⌘V | No | `pasteAsPlainText:` | Styled-text apps only |
| Delete | | Yes | `delete:` | Always "Delete". Never "Clear", "Erase" or "Remove". |
| Select All | ⌘A | Yes | `selectAll:` | |
| — | | | | |
| Find | ⌘F | Yes | see below | Either a single "Find…" item, or a "Find" submenu |
| Find Next | ⌘G | No | | Directly below Find, wherever Find is |
| Spelling… | ⌘: | No | `showGuessPanel:` | Or a "Spelling and Grammar" submenu |
| Speech ▸ | | No | | Start Speaking (`startSpeaking:`), Stop Speaking (`stopSpeaking:`) |
| Start Dictation, Special Characters… | fn fn, ⌃⌘Space | Yes | | **Added automatically**, after a separator, at the bottom of a menu titled "Edit". Do not add them yourself. |

- Support Undo for anything that changes the user's content, anything laborious to redo, most menu commands and most typing. Selecting, scrolling and moving or resizing windows need not be undoable. If something destructive cannot be undone, warn before doing it.
- **Find submenu** (when finding matters in the app): Find… (⌘F), Find Next (⌘G), Find Previous (⇧⌘G), Use Selection for Find (⌘E), Jump to Selection (⌘J). The parent item "Find" then has no ellipsis. Add "Find and Replace…" (⌥⌘F, directly below Find…, as in TextEdit) where replacing makes sense; the template's `MVKMenuReplace` option does. With `NSTextView`, these send `performFindPanelAction:` with tags 1, 2, 3 and 7 (12 for Find and Replace…), and `centerSelectionInVisibleArea:`. They stay dimmed until the text view has `setUsesFindBar:YES` or `setUsesFindPanel:YES`.
- **Spelling submenu**: Show Spelling and Grammar (⌘:), Check Document Now (⌘;) (`checkSpelling:`), Check Spelling While Typing (`toggleContinuousSpellChecking:`). The parent item then has no ellipsis.
- Edit commands work wherever text can be typed, including sheets and dialogs. Because they are sent to the first responder, they do so with no extra code as long as the menu exists: in a text field on a sheet, Cut, Copy, Paste, Select All and Undo Typing all work.

## 6. Format menu

Only in apps that style text. A top-level menu, or a submenu of Edit. Long versions group items into Font and Text submenus.

| Item | Shortcut | Expected | Action (target) |
|---|---|---|---|
| Show Fonts | ⌘T | Yes, and first | `orderFrontFontPanel:` (`NSFontManager`) |
| Show Colors | ⇧⌘C | Yes | `orderFrontColorPanel:` |
| Bold | ⌘B | No | `addFontTrait:` tag 2 (`NSFontManager`) |
| Italic | ⌘I | No | `addFontTrait:` tag 1 (`NSFontManager`) |
| Underline | ⌘U | No | `underline:` |
| Bigger | ⇧⌘= (shown as ⌘+) | No | `modifyFont:` tag 3 (`NSFontManager`) |
| Smaller | ⌘- | No | `modifyFont:` tag 4 (`NSFontManager`) |
| Copy Style | ⌥⌘C | No | `copyFont:` |
| Paste Style | ⌥⌘V | No | `pasteFont:` |
| Align Left | ⌘{ | No | `alignLeft:` |
| Center | ⌘\| | No | `alignCenter:` |
| Justify | | No | `alignJustified:` |
| Align Right | ⌘} | No | `alignRight:` |
| Show Ruler / Hide Ruler | ⌘R | No | `toggleRuler:` (see below) |
| Copy Ruler | ⌃⌘C | No | `copyRuler:` |
| Paste Ruler | ⌃⌘V | No | `pasteRuler:` |

`NSFontManager` and `NSTextView` put the checkmarks on Bold, Italic and Underline and make each of them a toggle. `NSTextView`'s own validation of `toggleRuler:` puts a checkmark on "Show Ruler" instead of changing its title, which breaks the toggle rule in section 11; the template routes the item through a small action of its own so that the title flips between "Show Ruler" and "Hide Ruler".

Use the system's Fonts and Colors windows; never build your own pickers. If several styles can be applied, a "Plain" item that removes them all is a convenience. Only a Style menu may draw its items in the styles they apply.

## 7. View menu

Commands that change how the window's content is shown. It does not pick or manage windows (that is the Window menu) and it does not open panels or tool palettes (also the Window menu).

| Item | Shortcut | Expected | Action | Notes |
|---|---|---|---|---|
| Show Toolbar / Hide Toolbar | ⌥⌘T | Yes, if there is a toolbar | `toggleToolbarShown:` | One item; AppKit flips the title |
| Customize Toolbar… | | Yes, if there is a toolbar | `runToolbarCustomizationPalette:` | |
| Enter Full Screen / Exit Full Screen | ⌃⌘F | If a window can go full screen | `toggleFullScreen:` | One item; AppKit flips the title |

- Create a View menu for these even if it holds nothing else.
- If there is no View menu, Enter Full Screen goes in the Window menu, after the app's own window commands and before Bring All to Front.
- App-specific view commands go above the toolbar group: view modes ("as Icons", "as List") with a checkmark on the current one, "Show Sidebar" / "Hide Sidebar", zoom commands (Actual Size, Zoom In, Zoom Out), sort orders.
- **Drawers** get a "Show *Name*" / "Hide *Name*" item here, since a drawer is part of its window.

## 8. Your own menus

- Between View and Window.
- One menu per major kind of object or activity in the app, ordered from the broadest on the left to the most specific on the right, matching how the user thinks of the objects containing one another (Project, Scene, Character).
- A title must predict its contents: a Font menu lists fonts, not editing commands. One word.
- If a term appears in more than two item names (Show Info, Show Colors, Show Layers…), give it its own menu or submenu.

## 9. Window menu

Commands for arranging and choosing windows. Apart from Minimize and Zoom it contains nothing that changes what a window displays.

Exact order:

| Item | Shortcut | Expected | Action | Notes |
|---|---|---|---|---|
| Minimize | ⌘M | Yes | `performMiniaturize:` | While Option is held: **Minimize All** (⌥⌘M, `miniaturizeAll:`) |
| Zoom | | Yes | `performZoom:` | Switches between the app-chosen standard size and the user's size. Never "make it fill the screen". |
| — | | | | |
| *app-specific window commands* | | | | For example "Show Inspector", "Show Activity", the item that reopens the main window |
| — | | | | |
| Bring All to Front | | No | `arrangeInFront:` | AppKit adds the Option-key alternate, Arrange in Front, itself |
| — | | | | |
| *list of open windows* | | | automatic | Order opened, including minimized ones; ✓ on the active one |

- Panels are not listed as windows. A command that shows or hides a panel may go in the app-specific group.
- Close is in the File menu, below Open, not here (unless the app has no File menu).

## 10. Help menu

- Rightmost of the app's menus.
- First item: the "Spotlight for Help" search field, which the system adds.
- Then ***AppName* Help**, which opens the help book's first page (`showHelp:`). It has no shortcut of its own: ⌘? belongs to the system, which opens the Help menu with the search field active.
- Preferably nothing else. Any further items go below it and must be distinct topics. Don't use the menu as a table of contents, and put website links, registration and release notes inside the help book instead.
- If the app ships no help content, either write a short help book (see `system-integration.md`) or leave the menu out; do not ship a Help item that reports that help isn't available.

## 11. Naming, ellipses, grouping, toggles, symbols, submenus

**Names**
- Title-style capitalization: capitalize every word except articles, coordinating conjunctions and prepositions of four letters or fewer; always capitalize the first and last word. "Save a Version", "Add Sender to Contacts", "Go to Page…", "Log Out".
- Actions are verbs or verb phrases (Print, Add Account). Attributes are adjectives (Bold, Italic), readable as "change the selection to …".
- No "a", "an" or "the" unless the name is awkward without it. "Hide Toolbar", not "Hide the Toolbar". Be consistent.
- Don't repeat the menu's context in the item: in Edit, "Copy", not "Copy Selection".
- No colons in menu titles or items.

**Ellipsis**. Add `…` when the command:
- needs specific input before it can act (Open…, Find…, Print…, Export…, Go to Page…), or
- is carried out by the user in a separate window or dialog (Preferences…, Customize Toolbar…), or
- always shows an alert offering a way out (Restart…, Log Out…).

No ellipsis when the command:
- needs nothing further (New, Duplicate, Save for a named document),
- is complete once a panel or window appears (Show Fonts, Show Inspector, Get Info, About *AppName*),
- only sometimes shows an alert (Close).

A dialog's title matches the command that opened it, minus the ellipsis. Type the real ellipsis character (Option-;), never three periods: screen readers and spacing depend on it. Use the same character in the middle of a name that is too long for the menu, keeping its beginning and end.

**Grouping**
- Separate groups with separators. Put the groups used most at the top, but keep related commands together even if one is rare (Find Next sits under Find).
- Don't mix actions and attributes in one group.
- Keep attributes that depend on each other together: mutually exclusive sets (sizes) and accumulating sets (Bold, Italic).
- Keep all commands for a "smart" container (creating, editing, deleting it) in one menu.
- Aim for a few groups of a few items. One long undivided list is as hard to scan as many groups of one.
- Never design a menu long enough to scroll.

**Toggled items**. Three forms; pick by meaning:
- Two items for two opposite actions, when there is room, the one that doesn't apply dimmed ("Take All Accounts Online", "Take All Accounts Offline"). Clearest.
- One item whose name changes, using two opposite verbs ("Show Ruler" / "Hide Ruler", "Turn Grid On" / "Turn Grid Off"). Avoid names like "Use Grid" whose opposite is unclear.
- One item with a checkmark, for an attribute currently in effect ("Bold", "as List").
- Never put a checkmark on an item that shows or hides a feature: nobody can tell whether the mark means "it is on" or "choose this to turn it on".

**Symbols**. Only these, each with one meaning:
- ✓ the active window (Window menu), or an attribute that applies to the whole selection
- – (dash) an attribute that applies to part of the selection
- • a window with unsaved changes (only when Auto Save is unavailable)
- ◆ a window minimized in the Dock
No custom symbols.

**Icons in menus**: rarely. Always with text. Only where the icon is something users already recognize from elsewhere in the app (Finder's Go menu, Safari's site icons). Never an icon on every item.

**Dynamic items** (revealed by a modifier): one modifier only (Option). Create the alternate as the next item, with the same key and different modifiers, and mark it with `setAlternate:YES`.

**Submenus**
- Use sparingly, for a set of closely related choices, preferably attributes rather than actions.
- One level deep. More than about five items suggests a menu of its own.
- Title describes the contents. Never fake hierarchy by indenting items.

## 12. Other menus

**Contextual menus** (Control-click or right-click)
- A short list of the most-used commands for the thing clicked, in the current context. For selected text: editing commands, not Save or Print.
- Every item is also in the menu bar.
- No keyboard shortcuts shown.
- No default item; opening and closing the menu does nothing.
- Submenus only with caution, one level.
- If help exists for the item, "Help" is the first entry.
- Implement with `-menuForEvent:` or the view's `menu` property; for table rows, the table's `menu` plus `clickedRow`.

**Dock menu** (`applicationDockMenu:` in the app delegate)
- Add only commands useful when the app is not frontmost or has no window open (New Window, New Message, play controls), or brief status text.
- Your items appear above the system's. Each one is also in the menu bar.

**Action menu** (the gear)
- A visible contextual menu for the selected item: a pop-up in the toolbar, or a gradient button under a list or source list. Nowhere else in the window body.
- Same rules as contextual menus. Always the system gear image (`NSImageNameActionTemplate`), never a custom gear, never used to mean "settings" or "advanced". No label, except the toolbar label.

**Share menu**: lists sharing services (system ones first), from a toolbar button with `NSImageNameShareTemplate`. Mirror it in File > Share. Sharing means sending to people or services, not exporting or converting.

**Pop-up menus and command pop-down menus** in windows are controls; see `controls.md`.

**Menu bar extras** (status items at the right of the menu bar): avoid. Users decide what goes there and the system may hide them when space is short. Prefer a Dock menu. If one is truly needed it opens a menu, never a popover, and nothing may depend on it being visible.

## 13. What AppKit does for you without a nib

`MVKMainMenu.m` sets all of this up. If you build menus yourself, these are the hooks:

| You do | AppKit then |
|---|---|
| Build the main menu in `applicationWillFinishLaunching:` and call `[NSApp setMainMenu:]` | Treats the first item's submenu as the app menu and titles it with the bundle's name in bold |
| The app menu's last item has the action `terminate:` | Adds the Option-key alternate "Quit and Close All Windows" (⌥⌘Q) |
| `[NSApp setServicesMenu:]` | Fills the Services submenu |
| `[NSApp setWindowsMenu:]` | Maintains the window list, the ✓ and ◆ marks, and the separator before the list; adds "Arrange in Front" as the Option-key alternate of Bring All to Front |
| `[NSApp setHelpMenu:]` | Adds the Spotlight for Help field |
| Title a menu "Edit" | Appends a separator, Start Dictation and Special Characters… |
| Have an item with the action `openDocument:` (document-based apps) | Inserts the Open Recent submenu below it and keeps it up to date |
| Leave an item's target `nil` | Sends the action to the first responder and enables or dims the item automatically according to whether anything in the responder chain implements it |
| Give Undo and Redo the actions `undo:` and `redo:` | Rewrites their titles from the undo manager's action names |
| Use `toggleToolbarShown:` and `toggleFullScreen:` | Flips "Show/Hide Toolbar" and "Enter/Exit Full Screen" |
| Use `NSDocument` actions in File | Enables and dims Save, Duplicate, Save As…, Rename…, Move To…, Page Setup… and Print… for the frontmost document; shows "Save…" as "Save" once the document is named; turns the `revertDocumentToSaved:` item into the Revert To submenu |
| Give two adjacent items the same key with different modifiers and mark the second `setAlternate:YES` | Shows the second in place of the first while its modifiers are held |
| Give an item a shortcut that a standard command already has | Removes the shortcut from your item, silently. The self-check reports it. |

What it does **not** do without a nib: create any menus at all; add Close All, Minimize All, Rename… or Move To… (the template does); dim your own commands (implement `validateMenuItem:` or `validateUserInterfaceItem:` where the action is implemented and return `NO` when it does not apply); flip the titles of your own toggles (do it in the same validation method with `[item setTitle:]`, or set a checkmark with `[item setState:NSOnState]`).

Leave "auto-enables items" on (the default). Don't call `setEnabled:` on menu items by hand; validation is the mechanism.

## 14. Mistakes to check for

- Preferences or Quit in the File menu; About in the Help menu; Help items in the app menu.
- "Settings…" instead of "Preferences…"; "Exit" instead of "Quit"; "Clear" or "Remove" instead of "Delete"; "Redo" on ⌘Y; "Options" or "Tools" menus carried over from Windows.
- Missing Edit menu, so ⌘C and ⌘V don't work in the app's own text fields.
- Missing Window menu in a single-window app.
- New, Open… and Save in an app that has no documents.
- "Save As…" as a regular item in a document-based app; a save prompt on quit.
- A command available only from a toolbar button, a contextual menu or a drawer.
- Items that disappear when unavailable instead of dimming.
- Three periods instead of `…`; ellipsis on About, Show Fonts or Close; no ellipsis on Preferences or Print.
- A checkmark on "Show Sidebar".
- Sentence-style capitalization ("Add account") or articles ("Hide the Toolbar").
- Shortcuts shown in a contextual menu; shortcuts invented for every command; a reserved or standard shortcut (⌘H, ⌘M, ⌘Q, ⌘W, ⌘`, ⌘Space, ⌘Tab, ⌘,) given another meaning.
- Help menu not last, or app-specific menus placed after Window.
- A menu bar, hamburger button or "…" overflow menu drawn inside the window.
