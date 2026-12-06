# App structure: document-based or not, and what follows

Contents
1. The decision
2. Behavior both kinds share
3. Document-based apps (rules, then code without nibs)
4. Apps that are not document-based (rules, then code)
5. Launch, Dock click, closing, quitting
6. Resume and remembered state

## 1. The decision

This file is about apps. Software that only runs in the background, with settings as its whole interface, is not an app: see `background-software.md`.

A **document window** holds file-based user data; an **app window** is the main window of an app that is not document-based. Everything about an app's File menu, window titles, saving and launch behavior depends on which one it has.

Document-based: each unit of the user's work is a file with a name and a location that the user chose. The user can have several open at once, each in its own window, and can move, copy, email or delete each one in the Finder.

Not document-based: the app owns the storage. The user works with songs, notes, contacts, tasks or settings, and never thinks about files. A source list suits this kind of app because it shields people from file management and lets them work with the app's own containers (libraries, playlists, mailboxes, lists).

Quick classification of common requests:

| Request | Type |
|---|---|
| Text, Markdown, code, rich text editor | Document-based |
| Drawing, diagram, image editor or viewer, PDF viewer | Document-based |
| Spreadsheet, outline, presentation, form or invoice designer | Document-based |
| Notes, to-do list, journal, recipe box, bookmark or snippet manager | Not (library with source list) |
| Music, photo, video or book library | Not (library with source list) |
| Mail, chat, feed reader, contacts, calendar | Not (library with source list) |
| Budget or time tracker with one ongoing data set | Not (library) |
| Calculator, unit converter, timer, color picker, dictionary | Not (utility) |
| System monitor, network tool, disk tool, log viewer of live data | Not (utility) |
| Game | Not |
| Batch converter that turns files into other files | Not (utility with a drop target and an Open… or Add Files… command) |
| Viewer for files the user double-clicks in the Finder (logs, CSV, fonts) | Document-based, viewer role |

When torn, ask whether a user who had made two of the things would expect to see two files in the Finder. If yes, document-based.

Do not mix the models. A document-based app has no library window that secretly stores the documents. A library app has no Save command.

## 2. Behavior both kinds share

- Clicking the Dock icon always produces a window (section 5).
- The app reopens the way the user left it: window sizes, positions and, where it makes sense, selection and scroll position (section 6).
- The user's work is saved without being asked. The user should never lose work by quitting, logging out or closing a window.
- Preferences live in the user defaults system (`NSUserDefaults`), are few, and take effect immediately.
- The app is ready to use the moment it opens: no setup wizard, no restart, sensible defaults.
- File formats stay out of sight. Use standard formats where one exists (plain text, RTF, PNG, JPEG, TIFF, PDF, XML), always write a filename extension, and show names the way the user's Finder preference says (display names, with or without extension).

## 3. Document-based apps

### Rules

- **Use `NSDocument`.** It supplies the untitled-window naming, the proxy icon and title-bar menu (rename, move, tag, lock), Auto Save, Versions, the Save and close-confirmation dialogs, Open Recent bookkeeping, Duplicate, Revert, and correct quit behavior. Reimplementing any of that by hand produces an app that feels wrong.
- **Turn on Auto Save and Versions**: `+autosavesInPlace` returns `YES`. Users should not have to choose Save to keep their work; Save exists to give a document a name and a place.
- **Never prompt to save on quit, logout or restart.** The only time a Save dialog appears unasked is when the user closes a window whose document has never been named. `NSDocument` does this for you.
- **No dot in the close button, no dot beside the name in the Window menu** in normal use. Those mark unsaved changes, which Auto Save makes meaningless. They appear only if Auto Save cannot work (disk full).
- **Duplicate replaces Save As and Export As.** Offer "Export As…" only for saving a copy in a format the app cannot itself open. Don't offer Save a Copy, Save To, or a list of Save As *Format* commands; use the Format pop-up menu in the Save dialog.
- **Window title** is the document's display name. A new one is "Untitled", then "Untitled 2", with no "1" on the first. `NSDocument` supplies these names; don't set them yourself. No path in the title.
- **New document windows** open horizontally centered with the top just under the menu bar, showing as much of the document as is sensible; each further one 20 points right and 20 down. Never overlapping the Dock, never across two screens.
- **Document-modal dialogs are sheets** on the document's window. If the app can show two windows on the same document, use an app-modal dialog instead for changes that affect the whole document.
- **Printing**: most documents should be printable. Use the standard Print and Page Setup dialogs; save Page Setup choices with the document.
- **Declare the document types** in `Info.plist` so the Finder opens them in the app, and supply a document icon (see `icons-and-images.md`). For a custom format, export the type (UTI) and consider a Quick Look generator; without one the Finder shows only the icon.
- **File menu**: New, Open…, Open Recent, Close (with Close All on Option), Save, Duplicate (with Save As… on Option), Rename…, Move To…, Revert To, then Page Setup… and Print…. See `menus.md`.

### Code without nibs

`Info.plist` (see `assets/templates/Info-document.plist`): `CFBundleDocumentTypes` names the `NSDocumentClass`. `NSDocumentController` then handles New, Open…, Open Recent, launch-time untitled windows and Finder opens with no further code. Start from `assets/templates/Document.h` and `Document.m`, which are the complete version of this outline:

```objc
@interface Document : NSDocument
@end

@implementation Document {
    NSTextView *_textView;          // whatever the document shows
    NSString   *_text;              // the model
}

+ (BOOL)autosavesInPlace { return YES; }          // Auto Save + Versions

- (void)makeWindowControllers {                   // replaces windowNibName
    NSWindow *window = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(0, 0, 620, 700)
                  styleMask:NSTitledWindowMask | NSClosableWindowMask |
                            NSMiniaturizableWindowMask | NSResizableWindowMask
                    backing:NSBackingStoreBuffered defer:YES];
    [window setReleasedWhenClosed:NO];
    [self placeNewWindow:window];                 // top center, or offset from the front document (in the template)
    NSWindowController *wc = [[NSWindowController alloc] initWithWindow:window];
    [wc setShouldCascadeWindows:NO];              // cascading only works for windows loaded from a nib
    [self addWindowController:wc];
    // Build the content view here. windowDidLoad is NOT called for a window made in code.
    [self showModelInWindow];
}

- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)outError {
    return [_text dataUsingEncoding:NSUTF8StringEncoding];
}

- (BOOL)readFromData:(NSData *)data ofType:(NSString *)typeName error:(NSError **)outError {
    _text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!_text) {
        if (outError) *outError = [NSError errorWithDomain:NSCocoaErrorDomain
                                                      code:NSFileReadCorruptFileError userInfo:nil];
        return NO;
    }
    [self showModelInWindow];   // also runs on Revert, when the window already exists
    return YES;
}
@end
```

Points that go wrong without a nib:

- `readFromData:` runs **before** `makeWindowControllers` when opening, and **again later** when the user reverts or browses versions. Keep the model separate from the views and make `showModelInWindow` safe to call with or without a window.
- Tell the document about every change, or Auto Save never fires. Either register changes with `[self undoManager]` (which also gives correct "Undo *Action*" titles) or call `[self updateChangeCount:NSChangeDone]`. For an `NSTextView`, `[textView setAllowsUndo:YES]` is all it takes: in a document's window its edits go through the document's undo manager, so typing marks the document "Edited", Undo reads "Undo Typing", and the file is saved when the app is deactivated and at intervals.
- A window made in code is not cascaded by its window controller, so every new document would open exactly on top of the last. The template's `-placeNewWindow:` puts the first window at the top center of the screen and each further one down and to the right of the front document.
- Revert To asks the user to confirm in a sheet, then calls `readFromData:` on the open document. Because `readFromData:` ends by refreshing the views, the window shows the reverted content.
- Give Undo actions names: `[[self undoManager] setActionName:@"Move Shape"]`. The Edit menu then reads "Undo Move Shape".
- Printing: override `printOperationWithSettings:error:` and return an `NSPrintOperation` for a view laid out for the paper. Don't print the on-screen text view: it is as wide as the window, and every line is cut off at that width on paper. The template lays the text out again in an off-screen `NSTextView` as wide as the paper's printable area. The File menu's Print… sends `printDocument:` and Page Setup… sends `runPageLayout:`; `NSDocument` implements both.
- After loading text into the text view, put the insertion point at the start (`setSelectedRange:NSMakeRange(0, 0)`); `setString:` leaves it at the end while the view shows the top.
- Plain text files carry no encoding label. The template reads UTF-8, then UTF-16 with a byte-order mark, then Windows Latin 1, and writes UTF-8.
- A viewer that cannot save declares `CFBundleTypeRole` `Viewer`, leaves `autosavesInPlace` at `NO`, and trims the File menu to Open…, Open Recent, Close and Print….
- Add `NSSupportsAutomaticTermination` and `NSSupportsSuddenTermination` (both `true`) to `Info.plist` so the system can quietly quit the app when it has no windows and the user has moved on. With the keys set, the app keeps running while it is frontmost with no windows, and its process ends within a couple of seconds of the user switching to another app. Do this only if everything the app must save goes through `NSDocument` or `NSUserDefaults`.
- A format of the app's own needs an exported type and a document icon; `Info-document.plist` contains both, commented out, with instructions. The Finder then shows the icon and the kind, and opens the files in the app.

The app delegate for a document-based app is tiny: build the menu bar in `applicationWillFinishLaunching:` and nothing else (`assets/templates/AppDelegate-document.m`). Do not create a window in the delegate.

## 4. Apps that are not document-based

### Rules

- **One main window**, titled with the app's name (the short name if there is one). It may have a toolbar, a source list, a drawer.
- **Save continuously.** Write changes as they happen (to `NSUserDefaults` for settings, to a file in `~/Library/Application Support/AppName/` for data). No Save command, no "unsaved changes" alert. A dot in the close button is permitted for this kind of app when a window truly holds unsaved changes, but designing so that it never needs one is better.
- **File menu**: the first menu after the app menu holds the commands that create things and that deal with files, in this order: "New Note" (⌘N), "New Folder" and any other New commands, "Import…", "Export…", "Close" (⌘W), "Print…". This is where Notes, Contacts, Reminders and Calendar put New Note, New Card, New Reminder and New Event. Call the menu File unless another word describes its contents better (Terminal calls it Shell, and its first item is New Window). Drop it only if nothing belongs there, and then put Close in the Window menu. Never include Open…, Save or Revert for a library that has no user-visible files.
- **Object menus hold what you do to existing things.** Give a main kind of object its own menu between View and Window when it has several commands of its own (Contacts has Card; Mail has Mailbox and Message), ordered from the most general on the left to the most specific on the right. Commands that create objects stay in the File menu; commands that act on the selected one (Delete Note, Move to Folder, Mark as Company) go in its menu.
- **A sheet** is the right way to ask a modal question in a single-window app.
- **Quit when the main window closes** if the app has nothing to do without it. If it keeps doing something useful (playing audio, downloading, timing, monitoring), keep running, and bring the main window back when the Dock icon is clicked and from an item in the Window menu.
- **Full screen** suits apps people settle into (media, reading, writing, mail). It does not suit brief utilities such as a calculator or an address book.

### Code without nibs

See `assets/templates/AppDelegate.m`. The essentials:

```objc
- (void)applicationWillFinishLaunching:(NSNotification *)note {
    [MVKMainMenu installWithOptions:MVKMenuHasToolbar];      // menu bar first
}

- (void)applicationDidFinishLaunching:(NSNotification *)note {
    [self showMainWindow:nil];
}

- (void)showMainWindow:(id)sender {
    if (!_window) {
        _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 720, 460)
            styleMask:NSTitledWindowMask | NSClosableWindowMask |
                      NSMiniaturizableWindowMask | NSResizableWindowMask
              backing:NSBackingStoreBuffered defer:NO];
        [_window setReleasedWhenClosed:NO];          // required under ARC
        [_window setTitle:MVKAppName()];
        [_window setContentMinSize:NSMakeSize(480, 320)];
        [_window center];                            // first launch: visually centered
        [_window setFrameAutosaveName:@"MainWindow"]; // later launches: where the user left it
        // build content here
    }
    [_window makeKeyAndOrderFront:sender];
}

// Quit with the window, unless the app keeps working without it.
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app { return YES; }

// Dock click with no visible window: show the main window again.
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)visible {
    if (!visible) [self showMainWindow:nil];
    return YES;
}
```

If the app stays running with its window closed, return `NO` from `applicationShouldTerminateAfterLastWindowClosed:` and add an item named after the window (for example the app's name) to the Window menu that calls `showMainWindow:`.

## 5. Launch, Dock click, closing, quitting

| Event | Document-based | Not document-based |
|---|---|---|
| App opened with nothing to restore | New untitled window | Main window |
| Dock icon clicked, app running, windows visible | All of the app's unminimized windows come forward; minimized ones stay in the Dock | Same |
| Dock icon clicked, only minimized windows | The most recently minimized window expands and becomes active | Same |
| Dock icon clicked, no windows at all | New untitled window | Main window reopens |
| Last window closed | App stays running (system may quit it quietly later) | App quits, unless it still has work to do |
| Window closed, document never named, has content | Close-confirmation Save dialog (automatic) | Not applicable |
| Window closed, document already named | Just closes; changes are already saved | Just closes; changes are already saved |
| Quit, logout, restart | No prompts; everything is saved, including untitled documents, and restored next time | No prompts |

AppKit gives a document-based app the whole left column with no code. For the right column you write the two delegate methods shown above.

Never leave the user facing an app with a menu bar and no window and no obvious way to get one.

## 6. Resume and remembered state

Users expect the windows that were open at quit or logout to come back in the same places, and full-screen windows to come back full screen.

- Document windows: handled by `NSDocument` and `NSDocumentController` when Auto Save is on. Open documents, including untitled ones with their unsaved text, come back after a normal quit and after a crash or forced kill, with no prompt at quit.
- Other windows: `setFrameAutosaveName:` remembers size and position, which is all it takes to reopen a window where the user left it. Before showing a restored frame AppKit adjusts it to fit the current screens.
- If the remembered size no longer fits the display, keep the position and shrink the window. If neither fits, keep it on the same display and show as much as possible. A window must never be left where the user cannot drag it (under the Dock, on a display that has been unplugged).
- Remember the things inside the window that the user set up: source-list selection, split positions (`[splitView setAutosaveName:]`), table column widths and order (`[tableView setAutosaveName:]` plus `setAutosaveTableColumns:YES`), toolbar configuration (`[toolbar setAutosavesConfiguration:YES]`), whether each drawer is open and how wide, which preferences pane was last showing.
- A window with switchable panes reopens on the pane last used while the app keeps running.
- Moving or resizing a document window is not a change to the document: remember the new frame, but do not mark the document edited or touch its modification date.
