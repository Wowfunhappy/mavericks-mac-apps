# Building a Mavericks app with only the command line tools

Contents
1. What you have and what you don't
2. Project layout
3. The bundle and Info.plist
4. Compiling
5. Running, inspecting, debugging
6. Writing UI in code: the rules that replace Interface Builder
7. APIs that do not exist on 10.9
8. Old names you must use
9. Troubleshooting

How to compile, assemble, run and debug an app with the command line tools, and how to build its interface in code. Run `scripts/check-toolchain.sh` once before the first build.

## 1. What you have and what you don't

**Available** (command line tools plus what ships with OS X):

| Tool | For |
|---|---|
| `clang`, `clang++` (Apple LLVM 6.0), `ld`, `make` (GNU Make 3.81), `git`, `lipo`, `otool`, `nm`, `strip`, `install_name_tool`, `dsymutil` | Compiling and inspecting binaries |
| `plutil`, `/usr/libexec/PlistBuddy`, `defaults` | Validating and editing property lists and preferences |
| `iconutil`, `sips` | Building `.icns` files; scaling and converting images |
| `hiutil` | Indexing a help book |
| `codesign` | Signing (ad hoc with `-s -`) |
| `open`, `osascript`, `screencapture`, `pgrep`, `pkill`, `syslog`, `sample` | Launching, scripting, capturing, stopping, reading the system log, seeing where a hung app is stuck |
| `hdiutil`, `pkgbuild`, `productbuild`, `ditto`, `zip` | Packaging |
| `lldb` (lldb-320), crash reports in `~/Library/Logs/DiagnosticReports/` | Debugging |

**Not available** (they are part of Xcode.app; `xcodebuild` and `ibtool` exist in `/usr/bin` only as stubs that print "requires Xcode", and the rest are not installed at all):

| Missing | Consequence |
|---|---|
| Xcode, `xcodebuild`, project templates | You write the build script and the bundle by hand |
| Interface Builder, `ibtool` | No `.xib`, `.nib` or storyboard files. All UI in code. No `NSMainNibFile`. |
| `actool` | No asset catalogs (`.xcassets`). Loose PNG/PDF files and an `.icns` made with `iconutil`. |
| `momc`, the data-model editor | No Core Data model files. Build an `NSManagedObjectModel` in code, or use plists, `NSKeyedArchiver` or SQLite. |
| Swift | Objective-C (and C, C++) only |
| Instruments, the Simulator, XCTest | Test by running the app; write a small command line test program if logic needs tests |
| A separate SDK folder | There is none: `xcrun --show-sdk-path` prints nothing. Compile against the system's own frameworks and headers, and don't pass `-isysroot`. |

The compiler is Apple LLVM 6.0 (`clang-600.0.57`, based on LLVM 3.5). It supports ARC, `weak` properties, `@autoreleasepool`, blocks, Objective-C literals (`@[]`, `@{}`, `@YES`, boxed numbers such as `@(1 + 2)`), subscripting, automatic property synthesis, `instancetype`, `NS_ENUM` and `NS_OPTIONS`. It rejects, as errors: nullability annotations (`nullable`, `_Nonnull`, `__nonnull`, `NS_ASSUME_NONNULL_BEGIN`), lightweight generics (`NSArray<NSString *> *`), `__kindof`, `@available` / `if (@available(...))`, class properties (`@property (class)`), boxed structs (`@(NSMakePoint(1, 2))`), `__auto_type`, and `@import` unless `-fmodules` is passed.

## 2. Project layout

```
MyApp/
  DESIGN.md
  build.sh
  Info.plist
  src/
    main.m  AppDelegate.h  AppDelegate.m  [Document.m]
    MVKMainMenu.h  MVKMainMenu.m  MVKControls.h  MVKControls.m
    [MVKDrawerController.h/.m]  [MVKPreferencesWindowController.h/.m]
    ...your classes
  Resources/
    AppIcon.iconset/           (written by the icon tools; build.sh turns it into AppIcon.icns)
    en.lproj/Localizable.strings   (optional)
    Credits.rtf                (optional; shown in the About window)
    MyApp Help/                (optional help book)
  tools/                       (the icon scene and its tools; see icons-and-images.md section 3)
  build/MyApp.app              (output)
```

Copy from `assets/templates/` into place and rename `MyApp` throughout, including `APP_NAME` in `build.sh`:

| App type | Into `src/` | `Info.plist` from |
|---|---|---|
| Not document-based | `main.m`, `AppDelegate.h`, `AppDelegate.m`, `MVKMainMenu.*`, `MVKControls.*` | `Info-app.plist` |
| Document-based | `main.m`, `AppDelegate.h`, `AppDelegate-document.m` renamed to `AppDelegate.m`, `Document.h`, `Document.m`, `MVKMainMenu.*`, `MVKControls.*` | `Info-document.plist` |

Add one copy of `MVKDrawerController.*` if the app has any drawers and of `MVKPreferencesWindowController.*` for a preferences window. `build.sh` goes in the project root and the icon files in `tools/` (see `icons-and-images.md` section 3). `build.sh` keeps its executable bit when the skill archive is unpacked; if a copy has lost it, run `chmod +x build.sh`. The `MVK` prefix on the helper files is just a namespace; keep it.

One command does the renaming: `sed -i '' 's/MyApp/Notes/g' Info.plist build.sh`. In `Info-document.plist` the custom-type example also contains `com.example.myapp` and the extension `myappdoc` in lowercase; change those by hand if you use it.

## 3. The bundle and Info.plist

```
MyApp.app/
  Contents/
    Info.plist
    PkgInfo                (the eight characters APPL????)
    MacOS/MyApp            (the executable; name must equal CFBundleExecutable)
    Resources/             (AppIcon.icns, en.lproj/, images, help book ...)
```

Keys that matter (templates: `Info-app.plist`, `Info-document.plist`):

| Key | Value and why |
|---|---|
| `CFBundleExecutable` | The executable's file name |
| `CFBundleIdentifier` | Reverse-DNS id, for example `com.example.MyApp`. Preferences, saved window state and notifications are keyed to it. |
| `CFBundleName` | Short name, 16 characters or fewer. Appears as the app menu title and in About, Hide and Quit. |
| `CFBundleDisplayName` | Full name if it differs |
| `CFBundlePackageType` | `APPL` |
| `CFBundleShortVersionString`, `CFBundleVersion` | Version shown in About and the Finder, and the build number. `build.sh` fills both in from the build date (`2014.03.21` and `20140321`), which suits a small app; to number versions another way, set `VERSION` and `BUILD_NUMBER` in `build.sh`. |
| `CFBundleIconFile` | `AppIcon` |
| `CFBundleDevelopmentRegion` | `en` |
| `CFBundleInfoDictionaryVersion` | `6.0` |
| `LSMinimumSystemVersion` | `10.9` |
| `NSPrincipalClass` | `NSApplication` |
| `NSHighResolutionCapable` | `true`. Without it the app is drawn at half resolution and looks blurry on a Retina display. |
| `NSHumanReadableCopyright` | Copyright line for the About window |
| `LSApplicationCategoryType` | `public.app-category.` followed by one of: `business`, `developer-tools`, `education`, `entertainment`, `finance`, `games`, `graphics-design`, `healthcare-fitness`, `lifestyle`, `medical`, `music`, `news`, `photography`, `productivity`, `reference`, `social-networking`, `sports`, `travel`, `utilities`, `video`, `weather` |
| `CFBundleDocumentTypes`, `UTExportedTypeDeclarations` | Document-based apps only; see the document template |
| `NSSupportsAutomaticTermination`, `NSSupportsSuddenTermination` | Document-based apps; see `app-structure.md` |
| `CFBundleHelpBookFolder`, `CFBundleHelpBookName` | If there is a help book |

Do **not** include `NSMainNibFile` or `NSMainStoryboardFile`. Do not add `LSUIElement` (it removes the app from the Dock and takes away its menu bar) unless the person asked for a background agent.

Always run `plutil -lint Info.plist`.

## 4. Compiling

`build.sh` does all of this. The compile line it uses:

```sh
clang -fobjc-arc -mmacosx-version-min=10.9 \
      -Wall -Wextra -Wno-unused-parameter -Os -g \
      -framework Cocoa \
      -o build/MyApp.app/Contents/MacOS/MyApp src/*.m
```

- Add `-framework` flags for anything beyond Cocoa (`QuartzCore`, `WebKit`, `AVFoundation`, `Quartz`, `Security`, `EventKit`, `AddressBook`, `ScriptingBridge`).
- Treat warnings as defects and fix them. "may not respond to selector" and "undeclared selector" usually mean a method that does not exist on 10.9.
- `#import <Cocoa/Cocoa.h>` in every file. Avoid `@import`.
- C++ in `.mm` files: compile with `clang++` and add `-lc++`.
- Ad hoc signing is optional for local use: `codesign --force --sign - build/MyApp.app`.
- After rebuilding, `touch build/MyApp.app` so the Finder and Dock notice a changed icon.

## 5. Running, inspecting, debugging

A GUI app needs a logged-in desktop session. If launching fails with an error about the window server, you are in a session without one (for example plain SSH); say so to the person instead of skipping verification.

| Do this | With |
|---|---|
| Launch as the user would | `open build/MyApp.app` |
| Launch and see `NSLog` output and exceptions in the terminal | `build/MyApp.app/Contents/MacOS/MyApp > run.log 2>&1 &`. An app started this way opens behind the terminal; bring it forward with `osascript -e 'tell application "MyApp" to activate'`. |
| Check it is still running after a few seconds | `pgrep -x MyApp` |
| Quit politely | `osascript -e 'tell application "MyApp" to quit'` (works for any Cocoa app; it waits while a sheet is open) |
| Stop it | `pkill -x MyApp` |
| Print the whole menu bar and lint it | `MVK_DUMP_MENUS=1 build/MyApp.app/Contents/MacOS/MyApp` (prints, then exits) |
| Capture the screen to check the look | `screencapture -x /tmp/shot.png` for the whole screen, or `screencapture -x -R600,144,720,531 /tmp/shot.png` for a region (x,y,width,height from the top left, written directly after `-R` with no space). Get a window's rectangle with `osascript -e 'tell application "System Events" to tell process "MyApp" to get {position, size} of window 1'`. Then view the image at full size. |
| Read the live menus, including what AppKit added and what is dimmed | `osascript -e 'tell application "System Events" to tell process "MyApp" to get name of every menu item of menu 1 of menu bar item "File" of menu bar 1'` (needs assistive access for the terminal; `enabled of` gives the dimmed state) |
| Find where a hung app is stuck | `sample MyApp 1` |
| Read the app's saved preferences | `defaults read com.example.MyApp` |
| Start clean (forget window positions, preferences and restored documents) | `defaults delete com.example.MyApp`; also remove `~/Library/Saved Application State/com.example.MyApp.savedState` and, for a document-based app, `~/Library/Autosave Information/Unsaved MyApp Document*` and `~/Library/Autosave Information/com.example.MyApp.plist` |
| See why it crashed | newest file in `~/Library/Logs/DiagnosticReports/` |
| Break on exceptions | `lldb build/MyApp.app/Contents/MacOS/MyApp`, then `breakpoint set -E objc`, `run` (this `lldb` has no batch flag; pipe commands to its standard input to script it) |

Always run the executable from **inside the bundle**. A bare executable copied out of its `.app` has no `Info.plist`: it runs as a background process with no Dock icon, its window opens but the app can never become active, and its menu bar is never shown.

`./build.sh check` (or `MVK_DUMP_MENUS=1`) is a real launch of the app: its start-up code runs (so it may create its data files), it comes to the front for a moment, taking focus, so that the report shows which items are dimmed with the app active, and then it exits by itself. Quit a running copy first. A document-based app restores whatever was open at the last quit, so the dimmed states in the report depend on that: with no document window restored, every document command is reported dimmed. The report marks dimmed items, alternates and checkmarks. Menu titles that change only during validation (a "Show X" / "Hide X" toggle) are current in the report and whenever the user opens the menu.

Verification routine for every build: no compiler warnings; launch; still alive after three seconds with nothing alarming on stderr; menu dump reads correctly and reports no warnings; a screenshot shows the window where and how you intended; quit and relaunch to confirm the window comes back in the same place.

## 6. Writing UI in code

**Startup.** `main.m` creates the application, sets the delegate and calls `[NSApp run]`. The delegate builds the menu bar in `applicationWillFinishLaunching:` and, for an app that is not document-based, its window in `applicationDidFinishLaunching:`.

**Object lifetime under ARC.** Nothing in a nib is keeping your objects alive, so you must:
- Keep a strong reference (an instance variable) to every window, window controller, drawer, popover, toolbar delegate, table data source and menu delegate. Delegates, data sources and targets are not retained by the objects that use them, and on 10.9 those references are not zeroing: when the object behind one is deallocated, the app crashes (segmentation fault in `objc_msgSend`) the next time the table draws or the button is clicked. A window with no strong reference is deallocated at once and simply never appears.
- Call `[window setReleasedWhenClosed:NO]` on every window you create. `isReleasedWhenClosed` is `YES` by default; closing such a window releases it behind ARC's back, and the app crashes the next time the window is used (for example when it is shown again).

**Windows.** `[[NSWindow alloc] initWithContentRect:styleMask:backing:NSBackingStoreBuffered defer:]`, then set title, minimum size, frame autosave name, content. See `windows.md` for style masks per window kind:
- Main or document window: `NSTitledWindowMask | NSClosableWindowMask | NSMiniaturizableWindowMask | NSResizableWindowMask`
- Preferences: `NSTitledWindowMask | NSClosableWindowMask`
- Panel: `NSPanel` with `NSTitledWindowMask | NSClosableWindowMask | NSUtilityWindowMask` (add `NSResizableWindowMask` if needed)
- Sheet or dialog window: `NSTitledWindowMask` (the title bar is not drawn on a sheet)

**Views and controllers.**
- On 10.9 an `NSViewController` made without a nib must create its own view: override `-loadView` and assign `self.view`. Without the override, asking for the view raises an exception ("could not load the (null) nib"). `viewDidLoad`, `viewWillAppear` and the other lifecycle methods do not exist on 10.9 and are never called; do setup in `loadView`.
- For an `NSWindowController` created with `initWithWindow:`, `windowDidLoad` is not called, and `setShouldCascadeWindows:YES` has no effect: position the window yourself (see `-placeNewWindow:` in `Document.m`). Do setup in your initializer.
- Scrollable content: put the table, outline or text view in an `NSScrollView` with `setDocumentView:`; call `setHasVerticalScroller:YES` and leave the scroller style alone so the system's overlay scrollers are used.
- Frames or constraints: a view that a container positions itself keeps `translatesAutoresizingMaskIntoConstraints` on and is given a frame or an autoresizing mask. That covers the panes of an `NSSplitView`, a scroll view's document view, a toolbar item's view, a drawer's content view, the panes of the preferences window, and a window's content view. Use constraints for the views inside those. `MVKScrollViewWrapping()` returns a bordered, constraint-positioned scroll view for use in a window body or dialog; for a split-view pane create the `NSScrollView` directly with `NSNoBorder`, as the source list code in `windows.md` does.
- Tables: use view-based tables (`tableView:viewForTableColumn:row:` returning an `NSTableCellView` you build and reuse with `makeViewWithIdentifier:owner:`). A column created in code is 100 points wide and does not follow the table: for a one-column list or source list call `[column setResizingMask:NSTableColumnAutoresizingMask]`, `[table setColumnAutoresizingStyle:NSTableViewLastColumnOnlyAutoresizingStyle]` and, once the table is in its scroll view, `[table sizeLastColumnToFit]`, or its text is cut off.
- Text view for editing: create the scroll view; create an `NSTextView` sized to `[scroll contentSize]`; call `setMinSize:NSMakeSize(0, 0)`, `setMaxSize:NSMakeSize(FLT_MAX, FLT_MAX)`, `setVerticallyResizable:YES`, `setHorizontallyResizable:NO` and `setAutoresizingMask:NSViewWidthSizable`; call `[[textView textContainer] setWidthTracksTextView:YES]`; then `[scroll setDocumentView:textView]`. (The convenience constructor `+scrollableTextView` came later.) A text view made in code has Find switched off, which leaves every item of Edit > Find dimmed: call `[textView setUsesFindBar:YES]` for the in-window find bar or `[textView setUsesFindPanel:YES]` for the Find window. Call `setAllowsUndo:YES` as well.

**Controls.** Use `MVKControls`. If you create one directly: `initWithFrame:NSZeroRect`, set the button type and bezel style, set the font for the control size, set target and action, and `setTranslatesAutoresizingMaskIntoConstraints:NO`. An `NSButton` straight from `alloc/init` has no bezel style (it draws as a square bevel button) and the system font at 12 points instead of 13. `NSTextField`, `NSSearchField` and `NSComboBox` also start at 12 points; `NSPopUpButton` and `NSSegmentedControl` start at the correct 13.

**Layout.** Auto Layout with the visual format language and standard spacing; see `text-and-layout.md` for the distances AppKit uses. Add constraints to the common ancestor of the views involved. `[window setContentMinSize:]` plus constraints with `>=` widths gives windows that resize properly. For a fixed-size dialog, let the constraints determine the size: `[window setContentSize:[contentView fittingSize]]`.

**Menu shortcuts.** AppKit silently removes the shortcut from a menu item whose shortcut duplicates a standard command's (a second ⌘H, a second ⇧⌘Z). The menu self-check reports this for items created with `+[MVKMainMenu addItemTo:title:action:key:modifiers:]`.

**Actions and validation.** Menu items and toolbar items with a `nil` target go to the first responder and up the responder chain (view, window, window delegate, document, app, app delegate). Implement the action in the object that owns the thing acted on, and implement `validateMenuItem:` (or `validateUserInterfaceItem:`) beside it to dim the command when it does not apply and to flip toggle titles. Toolbar items that hold a control, which is every item made with `MVKToolbarItem()`, are not validated by AppKit: call `setEnabled:` on the control yourself when the state behind it changes (for example in the selection-changed delegate method).

**Images.** Loose files in `Resources` load with `[NSImage imageNamed:@"name"]`; provide `name.png` and `name@2x.png`, or a PDF. Prefer system images (`icons-and-images.md`).

**Strings.** `NSLocalizedString(@"key", @"comment")` with `Resources/en.lproj/Localizable.strings`. Save the strings file as UTF-16 or UTF-8; check it with `plutil -lint`.

**Background work.** Never block the main thread: use `dispatch_async` to a global queue and return to `dispatch_get_main_queue()` for all UI updates.

## 7. APIs that do not exist on 10.9

Your memory of AppKit includes many later additions. These are the ones most often reached for by mistake. Using one compiles to a warning at best and crashes with "unrecognized selector" when the code runs.

| Don't use (introduced later) | On 10.9 use |
|---|---|
| `NSVisualEffectView`, vibrancy, `NSAppearanceNameVibrantDark/Light`, dark mode | Nothing. Standard opaque windows. (`NSAppearance`, `effectiveAppearance`, `NSAppearanceNameAqua` and `NSAppearanceNameLightContent` do exist on 10.9.) |
| `window.titleVisibility`, `titlebarAppearsTransparent`, `NSFullSizeContentViewWindowMask`, `NSTitlebarAccessoryViewController`, `toolbarStyle`, window tabs | The standard title bar and toolbar |
| `NSSplitViewController`, `NSTabViewController`, `NSStoryboard`, `presentViewControllerAsSheet:` and the other view-controller presentation methods | `NSSplitView`, `NSTabView`, your own controllers, `beginSheet:completionHandler:` |
| `viewDidLoad`, `viewWillAppear`, `viewDidAppear` on `NSViewController` | `loadView` |
| `NSLayoutAnchor` (`view.leadingAnchor…`), `NSLayoutGuide`, `NSStackView` distribution and `NSGridView` | `NSLayoutConstraint` class methods and the visual format language. (`NSStackView` itself exists on 10.9 with gravity areas only.) |
| `+[NSButton buttonWithTitle:target:action:]`, `+checkboxWithTitle:…`, `+radioButtonWithTitle:…`, `+[NSTextField labelWithString:]`, `+textFieldWithString:`, `+[NSSlider sliderWithValue:…]`, `+[NSSegmentedControl segmentedControlWithLabels:…]`, `+[NSImage imageWithSystemSymbolName:…]` | `alloc/initWithFrame:` and the setters, or `MVKControls` |
| `NSSwitch`, `NSTouchBar`, `NSScrubber` | A checkbox for on/off; nothing for the rest |
| `NSGestureRecognizer` and subclasses (click, pan, magnification) | `mouseDown:`/`mouseDragged:`/`mouseUp:`, `magnifyWithEvent:`, `rotateWithEvent:`, `swipeWithEvent:` |
| `NSStatusItem.button`, `NSStatusBarButton` | `setTitle:`, `setImage:`, `setMenu:` on the status item |
| `+[NSFont systemFontOfSize:weight:]`, `monospacedDigitSystemFontOfSize:`, San Francisco, font weights | `systemFontOfSize:`, `boldSystemFontOfSize:` |
| `NSColor labelColor`, `secondaryLabelColor`, `systemBlueColor` and the other `system…Color`s, `controlAccentColor`, named asset colors | `controlTextColor`, `disabledControlTextColor`, `textColor`, `selectedControlColor`, `windowBackgroundColor`, `alternateSelectedControlColor` and the other 10.9 system colors |
| `NSProcessInfo operatingSystemVersion`, `isOperatingSystemAtLeastVersion:` | Not needed: the target is exactly 10.9 |
| `NSURLSession` background sessions with app extensions, `NSUserActivity`, Handoff, extensions, Notification Center widgets | `NSURLSession` (basic use exists on 10.9) or `NSURLConnection` |
| `UNUserNotificationCenter` | `NSUserNotificationCenter` |
| `NSAlert` with `NSAlertStyleWarning` etc. | `NSWarningAlertStyle`, `NSInformationalAlertStyle`, `NSCriticalAlertStyle` |
| `NSDataAsset`, asset catalog image names, SF Symbols | Loose image files; `NSImageName…` system images |
| `NSCollectionView` flow layouts and data sources | The 10.9 `NSCollectionView` (item prototype and `content` array) or a table |
| `NSTableView` row actions, `NSTableViewDiffableDataSource`, `usesAutomaticRowHeights` | Delegate and data source methods; `tableView:heightOfRow:` |

Present on 10.9 and safe to use: Auto Layout (constraint API), `NSPopover`, `NSDrawer`, view-based table and outline views, `NSSharingServicePicker`, `NSUserNotification`, full-screen windows, `NSStackView` (basic), `-[NSWindow beginSheet:completionHandler:]`, `-[NSAlert beginSheetModalForWindow:completionHandler:]`, `NSAppearanceNameLightContent`, blocks and GCD, `NSURLSession`, `NSXPCConnection`, AVFoundation, WebKit's `WebView` (not `WKWebView`), Core Animation layers.

## 8. Old names you must use

Later SDKs renamed many constants. Only the old names exist on 10.9.

| Later name (don't) | 10.9 name |
|---|---|
| `NSWindowStyleMaskTitled`, `…Closable`, `…Miniaturizable`, `…Resizable`, `…UtilityWindow`, `…Borderless` | `NSTitledWindowMask`, `NSClosableWindowMask`, `NSMiniaturizableWindowMask`, `NSResizableWindowMask`, `NSUtilityWindowMask`, `NSBorderlessWindowMask` |
| `NSEventModifierFlagCommand`, `…Option`, `…Shift`, `…Control` | `NSCommandKeyMask`, `NSAlternateKeyMask`, `NSShiftKeyMask`, `NSControlKeyMask` |
| `NSEventTypeLeftMouseDown`, `NSEventMaskLeftMouseDown` … | `NSLeftMouseDown`, `NSLeftMouseDownMask` … |
| `NSControlStateValueOn`, `…Off`, `…Mixed` | `NSOnState`, `NSOffState`, `NSMixedState` |
| `NSButtonTypeMomentaryPushIn`, `NSButtonTypeSwitch`, `NSButtonTypeRadio`, `NSButtonTypePushOnPushOff`, `NSButtonTypeToggle` | `NSMomentaryPushInButton`, `NSSwitchButton`, `NSRadioButton`, `NSPushOnPushOffButton`, `NSToggleButton` |
| `NSBezelStyleRounded`, `NSBezelStyleTexturedRounded`, `NSBezelStyleSmallSquare`, `NSBezelStyleHelpButton`, `NSBezelStyleRecessed`, `NSBezelStyleRoundRect`, `NSBezelStyleDisclosure`, `NSBezelStyleRoundedDisclosure`, `NSBezelStyleShadowlessSquare` | `NSRoundedBezelStyle`, `NSTexturedRoundedBezelStyle`, `NSSmallSquareBezelStyle`, `NSHelpButtonBezelStyle`, `NSRecessedBezelStyle`, `NSRoundRectBezelStyle`, `NSDisclosureBezelStyle`, `NSRoundedDisclosureBezelStyle`, `NSShadowlessSquareBezelStyle` |
| `NSControlSizeRegular`, `…Small`, `…Mini` | `NSRegularControlSize`, `NSSmallControlSize`, `NSMiniControlSize` |
| `NSTextAlignmentLeft`, `…Right`, `…Center` | `NSLeftTextAlignment`, `NSRightTextAlignment`, `NSCenterTextAlignment` |
| `NSAlertStyleWarning`, `…Informational`, `…Critical` | `NSWarningAlertStyle`, `NSInformationalAlertStyle`, `NSCriticalAlertStyle` |
| `NSModalResponseOK` / `Cancel` | These exist on 10.9. `NSOKButton` / `NSCancelButton` also work. |
| `NSCompositingOperationSourceOver` … | `NSCompositeSourceOver` … |
| `NSBitmapImageFileTypePNG` | `NSPNGFileType` |
| `NSProgressIndicatorStyleBar`, `…Spinning` | `NSProgressIndicatorBarStyle`, `NSProgressIndicatorSpinningStyle` |
| `NSLevelIndicatorStyleContinuousCapacity` … | `NSContinuousCapacityLevelIndicatorStyle` … |
| `NSPasteboardTypeFileURL`, `NSPasteboardTypeURL` | `NSFilenamesPboardType`, `NSURLPboardType`, or `(NSString *)kUTTypeFileURL`; `NSPasteboardTypeString` exists |
| `NSFileHandlingPanelOKButton` → `NSModalResponseOK` | Either works on 10.9 |
| `NSAppKitVersionNumber10_9` and later | Not defined (the highest constant is `NSAppKitVersionNumber10_8`; the running value is 1265) |
| `NS_SWIFT_NAME`, `API_AVAILABLE(...)` | Not defined by AppKit or Foundation |

When unsure whether a name exists, search the headers on this machine:

```sh
grep -rn "NSTexturedRoundedBezelStyle" /System/Library/Frameworks/AppKit.framework/Headers/
```

The headers under `/System/Library/Frameworks/*.framework/Headers/` are the authoritative list of what 10.9 provides. An `NS_AVAILABLE_MAC(10_9)` or lower next to a declaration means it is usable.

## 9. Troubleshooting

| Symptom | Likely cause |
|---|---|
| No Dock icon, the window opens but can't be made active, the menu bar still shows the previous app | The executable was launched from outside its bundle, or `LSUIElement` is set |
| App is active but has no menus | Main menu not installed in `applicationWillFinishLaunching:` |
| A window never appears | Nothing holds a strong reference to it |
| Crash when a closed window is shown or used again | `setReleasedWhenClosed:NO` missing |
| Crash (segmentation fault in `objc_msgSend`) when a table draws or a button is clicked | Its data source, delegate or target was deallocated (keep a strong reference) |
| Exception "could not load the (null) nib" | An `NSViewController` without a `loadView` override |
| A menu item's shortcut is missing from the menu | It duplicates a standard command's shortcut and AppKit removed it; choose another |
| Every item in Edit > Find is dimmed | The text view needs `setUsesFindBar:YES` or `setUsesFindPanel:YES` |
| Text in a source list or one-column table is cut off | The column was never sized (section 6, Tables) |
| Each new document window opens exactly on top of the last | Windows made in code are not cascaded; use `-placeNewWindow:` from `Document.m` |
| The app can't be quit with `osascript` or ⌘Q during testing | A sheet is open, or the app is inside a mouse-tracking loop; `sample MyApp 1` shows which |
| Menu item always dimmed | Nothing in the responder chain implements its action, or the action's signature isn't `-(void)name:(id)sender`, or `validateMenuItem:` returns `NO` |
| ⌘C / ⌘V / ⌘Z don't work in text fields | No Edit menu with the standard actions |
| Views don't appear or have zero size | `setTranslatesAutoresizingMaskIntoConstraints:NO` without enough constraints; or constraints added to the wrong view |
| "Unable to simultaneously satisfy constraints" in the log | A leftover autoresizing mask (forgot to turn translation off) or over-constrained fixed sizes |
| Everything looks blurry on a Retina display | `NSHighResolutionCapable` missing |
| "unrecognized selector sent to instance" | An API newer than 10.9 (section 7) |
| Text looks slightly too small or too large | Control font not set for its control size |
| Icon doesn't change after a rebuild | `touch` the app; the Finder caches icons |
| Old window positions or preferences interfere with testing | Delete the defaults domain and the saved application state (section 5) |
| `open` says the app is damaged or can't be opened | `CFBundleExecutable` doesn't match the file in `MacOS/`, or the file isn't executable |
