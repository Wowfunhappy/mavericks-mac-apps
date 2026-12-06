# Windows

Contents
1. Kinds of window
2. Title bar and titles
3. Opening, placing, resizing, zooming, minimizing, closing
4. Toolbars
5. Scope bars
6. Source lists (sidebars)
7. Drawers
8. Popovers
9. Panels, inspectors, Info windows
10. About window
11. Dialogs and sheets
12. Preferences window
13. Open, Choose, Save, Print and Find
14. Alerts
15. Scrolling, layering, click-through
16. Full screen
17. Bottom bars

Class and constant names are the ones that exist in the 10.9 SDK.

## 1. Kinds of window

| Kind | What it is | Title bar buttons |
|---|---|---|
| Document window | Shows one file's content | Close, minimize, zoom (zoom only if resizable) |
| App window | Main window of an app that is not document-based | Close, minimize, zoom (if resizable) |
| Panel | Floats above the app's windows with tools or attributes for the active document or selection; hidden when the app is inactive | Close only (zoom allowed); never an active minimize |
| Dialog | Asks for a response. Document-modal (a sheet), app-modal, or modeless | None when modal |
| Alert | A dialog reporting a problem or risk | None |

Every window, including a panel with no title, has a title bar so it can be dragged, and a close button. Inactive buttons stay visible but dimmed rather than disappearing (panels may show only the close button).

The window body's content views (text, lists) are white by default on a light gray surround. Don't recolor standard windows.

## 2. Title bar and titles

Only four things ever appear in a title bar: the title, the close/minimize/zoom buttons, the full-screen button, and (for documents) the proxy icon with its title-bar menu. The system draws all of them. Never add controls, pop-up menus or custom buttons to a title bar.

- Document window: the document's display name (extension shown only if the user's Finder setting shows it). `NSDocument` does this.
- App window: the app's name (short name if it has one).
- Panel: a noun describing its contents ("Inspector", "Media", "Layout").
- New, unsaved document: "Untitled"; then "Untitled 2", "Untitled 3". No "1" on the first. After all untitled windows are closed, numbering starts again at "Untitled". `NSDocument` supplies these names; don't set them yourself.
- The title may change to reflect what the window currently shows (the selected mailbox, the current pane).
- Several parts are joined by an em dash with a space on each side: "Inbox — iCloud".
- Never a file path in a title. The path is available by Command-clicking the title of a document window. If a path must be shown in the body, use a path control.
- The close-button dot (unsaved changes) is for apps that are not document-based; with Auto Save it should not appear.

## 3. Opening, placing, resizing, zooming, minimizing, closing

**Placement of a new window**
- Document window: horizontally centered, top edge against the menu bar, sized to show as much of the document as is useful. Each further window 20 points right and 20 down. `-placeNewWindow:` in the `Document.m` template does this; AppKit's own offset between cascaded windows is 21 by 23 points.
- Other windows: horizontally centered and "visually centered" vertically: the gap below the window about twice the gap above it. `[window center]` does this.
- Never overlapping the Dock. Never spanning two displays. On several displays, the first window goes on the one with the menu bar; later windows go where the user is working (the display holding most of the front window).
- A reopened window returns to the size and place the user gave it (`setFrameAutosaveName:`), adjusted if the displays have changed.
- A window must never end up where the user cannot drag it back.

**Resizing and zoom**
- The app defines a *standard state*: the best size and position for the task, which is not automatically "as big as the screen". A document window's standard state shows as much of the document as is sensible (a page width, not the whole display).
- When the user has moved or resized the window by 7 points or more, that is the *user state*. The zoom button and Window > Zoom switch between the two.
- Zooming moves the window as little as possible, keeps it wholly on one display (the one holding most of it), and never covers the Dock. Supply the standard frame from the window delegate method `windowWillUseStandardFrame:defaultFrame:`, which AppKit calls each time the window is zoomed.
- Zoom is not full screen.
- Set a sensible `contentMinSize`. Use Auto Layout so content adapts as the window resizes.

**Minimizing**: the minimize button, double-clicking the title bar, and ⌘M all minimize to the Dock. All automatic.

**Closing**
- Close button, File > Close, ⌘W.
- Remember size and position at close.
- Apps that are not document-based generally quit when the main window closes; see `app-structure.md`.
- Closing a document window that has content but has never been named shows the close-confirmation Save dialog (Save, Cancel, Don't Save). Closing one that has been named shows nothing. Quitting never shows it.

## 4. Toolbars

A toolbar holds the commands people use most in that window, at the top, as part of the window frame.

**Contents**
- Only the most frequently used commands. Every toolbar item is also a menu command; most menu commands are not toolbar items.
- Order from the left by importance or frequency, or by object hierarchy (document-level, then page-level, then selection-level). Group related items.
- No Preferences item. No app-specific contextual menu on the toolbar. For commands on the selection, add an Action menu item.
- A search field, when present, sits at the right end.

**Controls**: use only the window-frame styles in a toolbar, and use them nowhere else.

| Toolbar control | 10.9 class and style |
|---|---|
| Button | `NSButton`, `NSTexturedRoundedBezelStyle` |
| Segmented control | `NSSegmentedControl`, `NSSegmentStyleTexturedRounded` |
| Pop-up or pull-down menu (including the Action menu) | `NSPopUpButton`, `NSTexturedRoundedBezelStyle` |
| Search field | `NSSearchField` |
| Share button | `NSButton` with `NSImageNameShareTemplate`, and `[button sendActionOn:NSLeftMouseDownMask]` |

- A toolbar control shows an icon **or** text, not both. Don't mix icon segments and text segments in one segmented control.
- **Pick one of two styles for the whole toolbar, and never mix them:**
  - *Toolbar controls*: bezeled buttons and segmented controls, each holding a small black template image (at most 19×19 points) or a word. This is the usual style for main and document windows (Finder, Mail, Preview, Transmission). Only template images go inside a bezel: the `NSImageName…Template` system images, or one drawn with `MVKTemplateImage()`. Build the items with `MVKToolbarButton`, `MVKToolbarTextButton` or `MVKToolbarSegments`, wrapped in `MVKToolbarItem`.
  - *Freestanding icons*: a full-color 32×32 picture with its label underneath and no bezel. This is the style of preferences windows, and of main windows whose commands are better told apart by colorful pictures (Keynote). Build the items with `MVKToolbarIconItem`.
- A full-color image inside a bezeled button is always wrong. `NSImageNameInfo`, `NSImageNameColorPanel`, `NSImageNameFontPanel` and the other full-color system images are freestanding icons; for the same command in the toolbar-control style, draw a template glyph (an italic "i" for an Info or Details button, as Transmission does).
- `./build.sh check` reports a toolbar that mixes the styles or has a full-color image inside a control.
- Every item has a label (title-style capitalization) for the "Icon and Text" and "Text Only" display modes. Text inside a control is a noun for a thing or state, or a verb for an action.
- Clicking an item performs an action; it does not stay highlighted. Exceptions: a segmented control that selects among views, and a true two-state toggle. A toggle needs a label for each state ("Go Offline" / "Go Online") and a help tag covering both.

**Behavior**
- Let users show and hide the toolbar (View > Show/Hide Toolbar, ⌥⌘T) and customize it (View > Customize Toolbar…). By default show icons with text.
- Default display mode and configuration persist: `setAllowsUserCustomization:YES`, `setAutosavesConfiguration:YES`.
- Allow click-through (acting on the first click in an inactive window) only for harmless items; see section 15.

**Code**: create an `NSToolbar` with an identifier, set a delegate (keep a strong reference to it) that implements the three methods below, then `[window setToolbar:]`. `MVKToolbarItem()` wraps a control in an `NSToolbarItem` with its label, palette label, help tag and size; the label also becomes the control's accessibility title. Install the menu bar with `MVKMenuHasToolbar` so that View > Hide Toolbar and Customize Toolbar… exist; AppKit supplies the customization sheet and flips the Show/Hide title.

```objc
_toolbar = [[NSToolbar alloc] initWithIdentifier:@"MainToolbar"];
[_toolbar setDelegate:self];
[_toolbar setAllowsUserCustomization:YES];
[_toolbar setAutosavesConfiguration:YES];
[_toolbar setDisplayMode:NSToolbarDisplayModeIconAndLabel];
[_window setToolbar:_toolbar];

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar {
    return @[@"new", @"share", @"search", NSToolbarFlexibleSpaceItemIdentifier, NSToolbarSpaceItemIdentifier];
}
- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar {
    return @[@"new", @"share", NSToolbarFlexibleSpaceItemIdentifier, @"search"];     // search field at the right end
}
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar itemForItemIdentifier:(NSString *)identifier
                                             willBeInsertedIntoToolbar:(BOOL)inserted {
    if ([identifier isEqualToString:@"new"]) {
        NSButton *button = MVKToolbarButton([NSImage imageNamed:NSImageNameAddTemplate], nil, @selector(newNote:));
        return MVKToolbarItem(identifier, @"New Note", @"Create a note", button);
    }
    if ([identifier isEqualToString:@"share"]) {
        NSButton *button = MVKToolbarButton([NSImage imageNamed:NSImageNameShareTemplate], self, @selector(share:));
        [button sendActionOn:NSLeftMouseDownMask];          // the Share menu opens on mouse-down
        if (inserted) _shareButton = button;                // the item is also built for the customization sheet
        return MVKToolbarItem(identifier, @"Share", @"Share the selected note", button);
    }
    if ([identifier isEqualToString:@"search"]) {
        NSSearchField *field = MVKSearchField(@"Search");
        [field setTranslatesAutoresizingMaskIntoConstraints:YES];     // a toolbar item's view is placed by its frame
        [field setTarget:self];
        [field setAction:@selector(search:)];
        return MVKToolbarItem(identifier, @"Search", @"Search all notes", field);
    }
    return nil;
}

- (void)share:(id)sender {
    NSSharingServicePicker *picker = [[NSSharingServicePicker alloc] initWithItems:@[ [self selectedText] ]];
    [picker showRelativeToRect:[_shareButton bounds] ofView:_shareButton preferredEdge:NSMinYEdge];
}
```

In a document-based app each document window gets its own `NSToolbar`, all created with the same identifier (so they share one saved configuration), with the document as delegate; attach it in `makeWindowControllers` before the window is placed. Give the controls a `nil` target so their actions travel the responder chain to the front document. For a button with words instead of an icon use `MVKToolbarTextButton()`.

Every view handed to a toolbar item is positioned by its frame, so it needs a real frame size and `translatesAutoresizingMaskIntoConstraints` left on (`MVKToolbarButton` and `MVKToolbarSegments` already return such views; an `MVKControls` body control needs the call shown for the search field).

## 5. Scope bars

A strip under the toolbar for narrowing a search or filtering what the window shows. It usually appears when a search begins rather than staying up all the time.

- Contains only a search field and scope buttons. Recessed scope buttons (`NSRecessedBezelStyle`) name locations or categories to search in ("This Mac", "All", "Notes"). Round-rectangle scope buttons (`NSRoundRectBezelStyle`) save or adjust criteria ("Save", "+").
- Further criteria appear as filter rows beneath it.
- Let users save searches they have built.
- For navigating to collections, use a source list instead.

## 6. Source lists (sidebars)

A list down the left side of a window, separated by a movable splitter, in which the user picks what the rest of the window shows.

Use one when navigating and selecting content are primary tasks, collections of objects are central to how users think about the app, and a shallow hierarchy is the natural way in. It is the standard backbone of an app that is not document-based but manages user content.

- **Blue background**: only for the one source list that is the app's primary navigation (Finder, Mail, iTunes).
- **White background**: any other source list: a second one in the same window, or one in a panel or preferences window (Network preferences).
- At most **two levels** of hierarchy. Deeper data wants a second source list or a column (browser) view.
- Group titles inside the list ("LIBRARY", "PLAYLISTS") separate kinds of item; there is no column header.
- Let users add, remove, reorder and rename their own containers. Put **gradient buttons** at the bottom edge for this: add (`NSImageNameAddTemplate`), remove (`NSImageNameRemoveTemplate`), and an Action menu. Never a segmented control for add/remove.
- Icons are monochrome template images (see `icons-and-images.md`), not full-color icons.
- The splitter must not get lost: set minimum widths, or provide a way to bring a collapsed sidebar back (View > Show Sidebar).

**Code**: an `NSOutlineView` inside an `NSScrollView`, as the left pane of an `NSSplitView`. The source-list highlight style gives the blue-gray background, the selection gradient and the group-row text style.

```objc
_outline = [[NSOutlineView alloc] initWithFrame:NSZeroRect];
NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"main"];
[column setResizingMask:NSTableColumnAutoresizingMask];
[_outline addTableColumn:column];
[_outline setOutlineTableColumn:column];
[_outline setColumnAutoresizingStyle:NSTableViewLastColumnOnlyAutoresizingStyle];
[_outline setHeaderView:nil];
[_outline setSelectionHighlightStyle:NSTableViewSelectionHighlightStyleSourceList];
[_outline setRowSizeStyle:NSTableViewRowSizeStyleDefault];     // follow the user's "Sidebar icon size" setting
[_outline setFloatsGroupRows:NO];
[_outline setDataSource:self];
[_outline setDelegate:self];

NSScrollView *sidebar = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 180, 460)];
[sidebar setHasVerticalScroller:YES];
[sidebar setAutohidesScrollers:YES];
[sidebar setBorderType:NSNoBorder];
[sidebar setDrawsBackground:NO];
[sidebar setDocumentView:_outline];

_split = [[NSSplitView alloc] initWithFrame:[[_window contentView] bounds]];
[_split setVertical:YES];
[_split setDividerStyle:NSSplitViewDividerStyleThin];
[_split addSubview:sidebar];
[_split addSubview:contentScrollView];
[_split setDelegate:self];
[_split setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
[_window setContentView:_split];
[_split setPosition:180 ofDividerAtIndex:0];
[_split setAutosaveName:@"MainSplit"];              // after the first setPosition:, so a saved position wins
[_outline sizeLastColumnToFit];                     // without this the 100-point column cuts the names off
[_outline expandItem:nil expandChildren:YES];

// NSOutlineViewDelegate: group rows are the section titles and cannot be selected.
- (BOOL)outlineView:(NSOutlineView *)o isGroupItem:(id)item      { return [self isSection:item]; }
- (BOOL)outlineView:(NSOutlineView *)o shouldSelectItem:(id)item { return ![self isSection:item]; }
- (NSView *)outlineView:(NSOutlineView *)o viewForTableColumn:(NSTableColumn *)column item:(id)item {
    BOOL section = [self isSection:item];
    NSString *identifier = section ? @"SectionCell" : @"RowCell";
    NSTableCellView *cell = [o makeViewWithIdentifier:identifier owner:self];
    if (!cell) {
        cell = [[NSTableCellView alloc] initWithFrame:NSMakeRect(0, 0, 100, 20)];
        [cell setIdentifier:identifier];
        CGFloat textX = section ? 0 : 25;
        NSTextField *text = [[NSTextField alloc] initWithFrame:NSMakeRect(textX, 1, 100 - textX, 17)];
        [text setBezeled:NO];
        [text setDrawsBackground:NO];
        [text setEditable:NO];
        [text setSelectable:NO];
        [[text cell] setLineBreakMode:NSLineBreakByTruncatingTail];
        [text setAutoresizingMask:NSViewWidthSizable | NSViewMinYMargin | NSViewMaxYMargin];
        [cell addSubview:text];
        [cell setTextField:text];
        if (!section) {
            NSImageView *image = [[NSImageView alloc] initWithFrame:NSMakeRect(3, 2, 16, 16)];
            [image setAutoresizingMask:NSViewMinYMargin | NSViewMaxYMargin];
            [cell addSubview:image];
            [cell setImageView:image];
        }
    }
    [[cell textField] setStringValue:[self titleOfItem:item]];
    if (!section) [[cell imageView] setImage:[self templateImageForItem:item]];
    return cell;
}

// NSSplitViewDelegate: the sidebar keeps its width when the window resizes and can't be dragged away.
- (CGFloat)splitView:(NSSplitView *)s constrainMinCoordinate:(CGFloat)p ofSubviewAt:(NSInteger)i { return 140; }
- (CGFloat)splitView:(NSSplitView *)s constrainMaxCoordinate:(CGFloat)p ofSubviewAt:(NSInteger)i { return 320; }
- (BOOL)splitView:(NSSplitView *)s shouldAdjustSizeOfSubview:(NSView *)view { return view != [[s subviews] objectAtIndex:0]; }
```

Build the cell views exactly this way: plain frame-positioned subviews assigned to the cell's `textField` and `imageView`, with no font set and no constraints. With the default row size style AppKit then sets the row height, the text size and the icon size itself to match the user's "Sidebar icon size" setting (small: 11-point text, 16-point icons; medium: 13-point text, 18-point icons; large: 13-point text, 32-point icons), and draws section titles in the small gray style.

Write section titles in capitals ("LIBRARY", "FOLDERS"); the group-row style does not capitalize them for you.

## 7. Drawers

A drawer is a child window that slides out from under an edge of its parent window and can be opened and closed while the parent stays fully visible and usable.

**Use a drawer when** the content belongs to a single window, is secondary to the window's main content, and is wanted fairly often but not all the time. In that situation choose the drawer in preference to a panel, a popover or a collapsible pane inside the window.

Good candidates:
- Details, info or properties of the selected item
- Notes, comments or annotations on a document
- Options for the current document or task that are adjusted now and then
- Attachments, related files, references
- History, activity, transfers, a log or console for this window
- A results list for a search within this window
- A palette or library of items to drag into the window, or a shelf to drop items onto

**Use something else when**
- It is the primary way to navigate the window's content or a hierarchy: source list.
- The user must respond before going on: sheet.
- It is a brief, occasional adjustment tied to one control: popover.
- It applies across all open documents, or should float free of any one window: panel or inspector.
- It is a preference: preferences window.
- It would need to be open all the time: make it part of the window body.

**Rules**
- **Side edges.** Open on the left or right. Pick one preferred edge per drawer and keep it; if there is no room on that side the drawer opens on the other.
- **Not in full screen.** A full-screen window has no room for a drawer. If the window can go full screen, show the drawer's content there as a side panel inside the window instead, and return it to the drawer when the window leaves full screen; or reconsider whether the app needs full screen.
- **Smaller than the parent.** A drawer is shorter than its window, so it reads as tucked behind it, and it shrinks with the window.
- **Never cut off.** The window cannot be made so short that the drawer's contents are clipped or overlap. While the drawer is open, the window's minimum height is whatever the drawer's contents need; opening the drawer on a shorter window makes the window grow.
- **Fully on screen.** It must be able to open completely without running off the display.
- **Opens by command.** A "Show *Name*" / "Hide *Name*" item in the View menu (one item whose title flips), usually a toolbar button as well, and optionally a shortcut that is not reserved. The system has its own shortcut, ⌥⌘`, for moving keyboard focus into an open drawer (System Preferences > Keyboard > Shortcuts).
- **Opens for drops.** If the drawer contains something that accepts drops, open it when the user drags a suitable item near that edge.
- **Resizable, and remembers.** The user drags the outer edge. Keep the new width and use it next time. If the user drags it so narrow that the content can't be made out, close it.
- **Keeps its state.** Open stays open when the window becomes inactive, and comes back open when the window is closed and reopened, or the app relaunched. Minimizing the window closes the drawer; expanding it reopens the drawer.
- **Part of the window.** Its controls are active whenever the window is; they are in the Tab key loop; they are never dimmed separately.
- **Standard controls**, the same size as the parent window's or small. A Help button, if any, goes in a lower corner.
- **Not the only route.** Anything a drawer's controls can do that is a command is also in the menu bar.
- A window may have more than one drawer (one per side). Keep each to a single purpose and name each one.

**Code**: use `assets/templates/MVKDrawerController.{h,m}`, which wraps `NSDrawer` (fully supported on 10.9) and implements the rules above: preferred edge with fallback to the other side, shorter than the window, window kept tall enough for the contents (`minimumHeight`), width and open state remembered in the user defaults, closing when dragged narrower than its minimum, closing on minimize and sliding open again afterwards, the flipping menu title, and opening for a drag.

```objc
// In the window's owner. Keep the controller in an instance variable.
_details = [[MVKDrawerController alloc] initWithName:@"Details"          // "Show Details" / "Hide Details"
                                         contentView:detailsView
                                        parentWindow:_window
                                       preferredEdge:NSMaxXEdge];         // right side
[_details setMinimumHeight:330];                                          // always: the least height that shows every control
[_details openWhenDraggingTypes:@[NSFilenamesPboardType]];                // only if the drawer accepts drops

// App with one main window: the controller is the menu item's target.
NSMenu *view = [MVKMainMenu viewMenu];
[view insertItem:[_details menuItem] atIndex:0];
[view insertItem:[NSMenuItem separatorItem] atIndex:1];

// Toolbar button for the same command. The toolbar may build its items before the drawer
// controller exists, so point the button at a method of the owner that forwards:
MVKToolbarButton(templateImage, self, @selector(toggleDetails:));
- (void)toggleDetails:(id)sender { [_details toggle:sender]; }
```

For the button's image in a toolbar of controls, draw a template glyph such as the italic "i" in `icons-and-images.md` section 5, or use `MVKToolbarTextButton`. In a toolbar of freestanding icons, use `MVKToolbarIconItem` with `NSImageNameInfo`. Set widths in this order when the defaults (240, 160 to 420) don't suit the content: `setMinimumWidth:`, `setMaximumWidth:`, `setDefaultWidth:`.

In a document-based app each document window has its own drawer, so the one View menu item must reach the front document. Add the item once with a `nil` target, and implement the action and its validation in the `NSDocument` subclass:

```objc
// App delegate, after installing the menu bar:
NSMenu *view = [MVKMainMenu viewMenu];
[MVKMainMenu insertItemInto:view atIndex:0 title:@"Show Notes" action:@selector(toggleNotesDrawer:) key:@"" modifiers:0];
if ([view numberOfItems] > 1) [view insertItem:[NSMenuItem separatorItem] atIndex:1];     // above the toolbar group

// Document.m (create _notes at the end of -makeWindowControllers, after the window controller is added):
- (void)toggleNotesDrawer:(id)sender { [_notes toggle:sender]; }

- (BOOL)validateMenuItem:(NSMenuItem *)item {
    if ([item action] == @selector(toggleNotesDrawer:)) { [_notes updateTitleOfMenuItem:item]; return YES; }
    return [super validateMenuItem:item];
}
```

Points specific to drawers on document windows:

- The remembered width and open state belong to the drawer's name, not to one window. Every document's "Notes" drawer shares them, so a new or reopened document shows its drawer the way the user last left one.
- A toolbar button for the drawer has a `nil` target and the document's action (`toggleNotesDrawer:`), like the menu item.
- An `NSTextView` in the drawer with `setAllowsUndo:YES` uses the document's undo manager: typing in it marks the document edited, triggers Auto Save and mixes into the document's Undo history. If the drawer's text is not part of the file, make the document the text view's delegate and return a separate `NSUndoManager` (kept in an instance variable) from `undoManagerForTextView:`.
- Edit > Find acts on whichever text view has focus. For a text view inside a drawer use `setUsesFindPanel:YES`; the find bar does not fit a drawer's width.
- Give the drawer's content no fixed or minimum widths wider than about 60 points. The user can drag the drawer narrower than its minimum before it closes, and wider constraints log conflicts during the drag.

What AppKit does by itself: the drawer follows the window when it moves and shrinks with it; `-[NSDrawer open]` picks the opposite edge when the preferred one has no room on screen. The content view is laid out by frame, so give it an autoresizing mask or constraints that let it follow the drawer's width.

## 8. Popovers

A small view that appears from a control or a spot in the window, with an arrow pointing at where it came from, and usually goes away on its own.

- For small amounts of focused UI that is needed occasionally and belongs to a specific control or place.
- The arrow points at the element that opened it.
- No close button. It closes when the user clicks elsewhere (`NSPopoverBehaviorTransient`), or when the user interacts with the window outside it (`NSPopoverBehaviorSemitransient`, for tasks that take several steps). A popover that just offers choices closes when one is picked, like a menu.
- Keep whatever the user did in it; closing never throws work away.
- Just big enough for its contents. Never screen-filling. Size changes while it is open are animated.
- Never an alert: people chose to open a popover and will dismiss it without reading.
- Never a popover from inside a popover, and never from a menu bar extra.
- May be made detachable into a panel when the user would want to keep it up; the panel then looks like the popover did.
- Standard appearance (`NSPopoverAppearanceMinimal`). The dark HUD look is for dark, media-centric apps only.
- Controls in a popover on a white background may use the light-content appearance (`controls.md`).
- Prefer a drawer when the content is used often and belongs to the window; keep popovers for the brief and occasional.

**Code**: `NSPopover` needs a content view controller. On 10.9 an `NSViewController` created without a nib must be given its view yourself: override `loadView` to build and assign `self.view`. (`viewDidLoad` is not called on 10.9.) Lay the view out with constraints and the popover takes the view's fitting size. Keep the popover in an instance variable, set `[popover setBehavior:NSPopoverBehaviorTransient]`, and show it with `showRelativeToRect:[button bounds] ofView:button preferredEdge:NSMaxYEdge`. For a toolbar button, use the button that is actually in the toolbar (the delegate is also asked for a copy for the customization sheet; see the toolbar code in section 4).

## 9. Panels, inspectors, Info windows

A panel (`NSPanel`) floats above the app's document windows and holds controls or information that affect the active document or selection.

- Use one when the tools must stay available while the user works across the app's windows. If a few toolbar controls, a popover or a drawer on the window would do, use that instead: panels cost screen space until the user closes them.
- Standard panels look like ordinary windows with small controls (`NSUtilityWindowMask` gives the small title bar). Transparent (HUD) panels are only for media-centric or dark, immersive apps where a standard panel would get in the way of the image being adjusted: quick adjustments with sliders and steppers, white and gray controls, minimal color, small size. Don't switch one panel between the two looks.
- A panel has a title bar, a close button, and no active minimize button.
- Panels hide when the app is inactive (`setHidesOnDeactivate:YES`, the default for `NSPanel`) and come forward with whichever document becomes active.
- Not listed in the Window menu as windows. A "Show *Name*" / "Hide *Name*" command belongs in the Window menu (not View).
- Menu commands that open a panel have no ellipsis.

**Inspector**: a panel showing, and usually editing, the attributes of whatever is selected right now. It updates as the selection changes, and edits apply immediately. Shortcut ⌥⌘I.

**Info window**: shows the attributes of the item that was selected when it was opened and keeps showing that item. It is an ordinary window, listed in the Window menu, not hidden on deactivate; several can be open at once. Shortcut ⌘I ("Get Info").

**Fonts and Colors**: the system panels (`NSFontPanel`, `NSColorPanel`). Always use them for choosing fonts and colors.

## 10. About window

Use the standard one: send `orderFrontStandardAboutPanel:` from About *AppName*. It already meets the rules below, reading from `Info.plist` (`CFBundleName`, `CFBundleShortVersionString`, `CFBundleVersion`, `NSHumanReadableCopyright`) and from an optional `Credits.rtf` or `Credits.html` in Resources.

If you build your own: modeless; movable; a title bar with no title; close is the only active button; shows the app icon, the full app name, the version (the same one the Finder shows), copyright, and optionally a line about what the app does and how to get support. It is not listed in the Window menu and stays visible when the app is inactive. Branding, logos and slogans belong here rather than in working windows. Buttons that open a website or start an email are fine.

## 11. Dialogs and sheets

**Which kind**
- Concerns one document or window: a **sheet** attached to it. This includes Save, Print, Export, "choose a file to attach", and alerts about that document. Also the right choice for a modal question in a single-window app.
- Concerns the whole app or several windows: **app-modal** dialog.
- The user needs to keep working in the window while it is open, or to watch changes take effect: **modeless** dialog, drawer or panel, not a sheet.

**Sheets**
- One at a time per window. If answering one leads to another, the first closes before the second opens.
- Not on a window without a title bar.
- Not when the user needs to see or copy something from the window underneath in order to answer.
- Not when several windows show the same document (use app-modal).
- Use them sparingly; any modal dialog interrupts.
- Code: build the sheet as an `NSWindow` with `NSTitledWindowMask`, lay out its content with constraints, call `[sheet setContentSize:[[sheet contentView] fittingSize]]` and `[sheet setInitialFirstResponder:firstField]`, then `[window beginSheet:sheet completionHandler:^(NSModalResponse r){ … }]`. The buttons' actions call `[window endSheet:sheet returnCode:NSModalResponseOK]` or `NSModalResponseCancel`. With `MVKDefaultButton` and `MVKCancelButton`, Return and Enter press the action button and Esc and ⌘. press Cancel, with no further code. For alerts, `[alert beginSheetModalForWindow:window completionHandler:…]`; the handler receives `NSAlertFirstButtonReturn` (1000) for the first button added, `NSAlertSecondButtonReturn` (1001) for the second.

**Contents**
- Put the insertion point or selection in the first field or list that takes input.
- Show sensible default values so users confirm rather than type.
- Make static text selectable where copying it would help (error text, serial numbers, addresses).
- Validate as early as you can, preferably by making bad input impossible, rather than with an alert after OK. Don't validate on every keystroke. Check a field when the user leaves it.
- Settings in a modeless dialog take effect at once. An operation that takes more than a couple of seconds waits for the user to start it.
- Optional detail is hidden behind a disclosure triangle with a label that flips ("Show Details" / "Hide Details"), or a disclosure button beside the control it extends (as in the Save dialog).

**Buttons that dismiss the dialog** (bottom right)
- The **action button** is rightmost. It confirms what the dialog is about and is named with a verb for that action: Save, Print, Delete, Erase, Export, Add. Use "OK" only when there is no action to name.
- **Cancel** is immediately to its left. It restores the state before the dialog opened. Esc and ⌘. both trigger it (a button whose key equivalent is Esc answers ⌘. as well).
- A **third** dismissing button goes to the left of Cancel. If it loses data ("Don't Save"), separate it from the safe buttons by at least 24 points.
- The **default button** (blue, pulsing, pressed by Return and Enter) is normally the action button. It must be safe: if the likely action destroys data, make Cancel the default or have no default. Don't have a default button at all if Return is needed inside the dialog's own text fields.
- **Apply** previews changes without closing; only for settings whose effect is visible. It never closes the dialog. Cancel after Apply undoes what was applied.
- A button that changes the dialog itself (Show Details) sits at the bottom left, to the right of the Help button if there is one.
- **Help button**: bottom left in a dialog that has dismissing buttons; bottom right in one that has none (such as a preferences pane). Only when there is help for that context.
- Push-button titles: title-style capitalization, verbs, with an ellipsis if the button opens a further dialog.

## 12. Preferences window

A modeless window of settings that are changed rarely. Opened by *AppName* > Preferences…, ⌘, only. No toolbar item or button elsewhere leads to it.

- Offer few preferences. Anything changed often belongs in a menu, toolbar, drawer or panel. Nothing here changes system-wide settings or how Auto Save works.
- Changes take effect immediately. There is no OK, Cancel, Apply or Save button; closing the window is how the user finishes.
- Not resizable; minimize and zoom buttons inactive. Style mask: `NSTitledWindowMask | NSClosableWindowMask` only. Each pane has its own fixed size and the window animates between sizes.
- With several categories, a toolbar of freestanding icon buttons switches panes ("General", "Appearance", "Accounts", "Advanced"). The selected item stays highlighted (`toolbarSelectableItemIdentifiers:` and `setSelectedItemIdentifier:`). The toolbar cannot be customized (`setAllowsUserCustomization:NO`) and should not be hideable: left alone, View > Hide Toolbar would hide it, so the window must refuse `toggleToolbarShown:`.
- The window title is the name of the current pane. With a single pane it is "*AppName* Preferences".
- It reopens on the pane last used.
- Use the system images for the common panes: `NSImageNamePreferencesGeneral`, `NSImageNameAdvanced`, `NSImageNameUserAccounts`.
- Layout: a centered block of settings with right-aligned labels ending in colons on the left and controls on the right; checkboxes in a column; related checkboxes indented under the one that enables them. Help button, if any, at the bottom right.
- Store values with `NSUserDefaults`; register defaults at launch with `registerDefaults:`.
- Its position is remembered, and it is not listed in the Window menu (`setExcludedFromWindowsMenu:YES`), as in TextEdit.

**Code**: use `assets/templates/MVKPreferencesWindowController.{h,m}`. It builds the window, the selectable toolbar, the per-pane size with animated change, the pane-name title, the remembered pane and position, keeps the window out of the Window menu, and dims View > Hide Toolbar and Customize Toolbar… while the preferences window is in front. You supply one view per pane:

```objc
// App delegate. Implementing -showPreferences: is what makes "Preferences…" (⌘,) appear in the app menu.
- (void)showPreferences:(id)sender {
    if (!_preferences) {
        _preferences = [[MVKPreferencesWindowController alloc] init];
        [_preferences addPaneWithIdentifier:@"general" title:@"General"
                                      image:[NSImage imageNamed:NSImageNamePreferencesGeneral] view:[self generalPane]];
        [_preferences addPaneWithIdentifier:@"advanced" title:@"Advanced"
                                      image:[NSImage imageNamed:NSImageNameAdvanced] view:[self advancedPane]];
    }
    [_preferences showWindow:sender];
}
```

Build each pane as a plain `NSView` laid out with constraints, then give it its final size before adding it: `NSSize size = [pane fittingSize]; size.width = MAX(size.width, 480); [pane setFrameSize:size];`. Use the same width for every pane so that only the height animates.

## 13. Open, Choose, Save, Print and Find

Always the system's own dialogs: `NSOpenPanel`, `NSSavePanel`, `NSPrintPanel` / `NSPrintOperation`, `NSPageLayout`. Never a custom file browser or print dialog.

**Open** (File > Open…, ⌘O)
- Means "open this in the app". App-modal.
- Starts in a sensible folder (Documents, Pictures…), then in the folder last used.
- Files the app cannot open are dimmed: set `allowedFileTypes`. A pop-up to filter by type may be added as an accessory view, including an "All Applicable Files" choice.
- Allow multiple selection if the app can open several at once. Pair with Open Recent.
- `NSDocumentController` runs this for document-based apps.

**Choose** (any command that needs the user to pick a file or folder for a task: "Choose Picture…", "Add Files…", "Import…")
- An `NSOpenPanel` with its title set to the command's name ("Choose Picture") and its button renamed with `setPrompt:` ("Choose", "Import", "Add").
- As a sheet when what is chosen goes into the current document.

**Save**
- Appears the first time a document is given a name and place, and when exporting. Document-modal (a sheet). Thereafter users should hardly ever see it.
- The name field starts as "Untitled", selected. "Hide extension" is on by default and the choice is remembered.
- Default location is a standard folder, then the last one used.
- Extra options go in an accessory view below the location controls; a Format pop-up there replaces any number of "Save As *Format*" commands.
- The close-confirmation version adds a message and a Don't Save button. `NSDocument` handles all of this.

**Print and Page Setup**: `NSPrintOperation` shows the standard Print dialog, as a sheet for a document (`runOperationModalForWindow:…`). App-specific options go in an accessory panel named after the app. Page Setup settings are stored with the document.

**Find**: a modeless Find window (one serves all open documents), or a find bar/scope bar in the window. `NSTextView` provides both; `[textView setUsesFindBar:YES]` selects the in-window bar.

## 14. Alerts

An alert interrupts. Use one only when the user must know something **and can act on it**: an error that blocks what they asked for, or an unusual action that will destroy data and cannot be undone.

Don't use an alert:
- to pass on information (show a status indicator in the window instead, which the user can click for more),
- to confirm ordinary deletions and other common actions that can be undone,
- as a routine "Are you sure?".

And when something does warrant an alert, don't present it any other way (not a popover, banner or custom window).

Anatomy (`NSAlert`):
- **Message** (`messageText`, bold): one short sentence saying what happened or what is being asked. Specific: name the document and the cause. Never "An error occurred". A question ("Are you sure you want to erase the disk?") suits a risky action the user started.
- **Informative text** (`informativeText`, small): always present. The consequences, and what the user can do. Say so here if the action can't be undone. Suggest a fix where one exists.
- **Buttons**: as for dialogs. First button added is the rightmost and the default. Name it for the action (Erase, Delete, Replace, Revert); avoid "OK", which is ambiguous in an "are you sure" alert. Cancel to its left.
- **Icon**: the app icon (the default alert style). The yellow caution icon badged with the app icon (`NSCriticalAlertStyle`) only when the user may be about to destroy data without meaning to; not for commands whose whole purpose is to overwrite or remove.
- Sentence-style capitalization and plain user language throughout.
- As a sheet when it concerns one window; app-modal otherwise.

`NSAlert` makes the first button added the default (Return) and gives a button titled "Cancel" the Esc key, which also answers ⌘..

**When the action destroys data and can't be undone** (Delete, Erase, Replace), build the alert with `MVKDestructiveAlert()` from `MVKControls`. It matches the system's own "Replace?" alert: caution icon, Cancel as the blue default button on the left, the destructive button on the right. Return, Enter, Esc and ⌘. all cancel; the destructive button has to be clicked.

```objc
NSAlert *alert = MVKDestructiveAlert(@"Are you sure you want to delete the folder “Work”?",
                                     @"Its 12 notes will be deleted. You can’t undo this action.", @"Delete");
[alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse response) {
    if (response == NSAlertFirstButtonReturn) [self deleteSelectedFolder];
}];
```

## 15. Scrolling, layering, click-through

**Scrolling**
- Scroll bars are overlays that appear while scrolling and fade out; users may set them to always show. Don't force legacy always-visible bars: never put a control or placard inline with a scroll bar. Don't shift content when the bars appear.
- If something important sits at the trailing edge, leave 10 points clear (8 with small scrollers).
- Hint that there is more by letting the last visible row be cut off.
- Page Up, Page Down and clicks in the track move by one windowful less a line of overlap.
- Scroll automatically only as far as needed: to show a new selection or the insertion point, when typing lands off screen, and while a drag-selection passes the edge. Show the selection with some context around it.
- Small or mini scrollers only in panels, with all other controls the same size. Sliders, not scroll bars, change values.

**Layering**: document windows interleave freely with other apps' windows. Clicking a window brings only it (and the app's panels) forward. Clicking the Dock icon or choosing Bring All to Front brings them all. Panels float above the app's own windows. The *main* window is the document the user is working on; the *key* window receives typing and may be a panel in front of it.

**Click-through** (a control that acts on the first click when its window is inactive): fine for harmless actions, and for actions that ask for confirmation. Not for anything destructive or hard to undo (Delete, Send), anything that dismisses a dialog, or anything that moves the user out of their context. Controls that don't allow it should look disabled while the window is inactive.

## 16. Full screen

- Offer it for windows where people settle in to a task or to content. Not for utilities. A window with a drawer shows the drawer's content as a side panel while it is full screen (section 7).
- Use the system mechanism: `[window setCollectionBehavior:NSWindowCollectionBehaviorFullScreenPrimary]`. The button appears in the title bar by itself; add View > Enter Full Screen (⌃⌘F, `toggleFullScreen:`). Never draw your own full-screen control.
- Everything needed for the task must be available inside the full-screen window. An auxiliary panel that should accompany it is marked `NSWindowCollectionBehaviorFullScreenAuxiliary`.
- Keep the toolbar visible if the task needs it; hide it (revealed with the menu bar at the top edge) if the content is the point.
- Use the extra width sensibly without rearranging the window beyond recognition.
- Don't block Mission Control, space-switching gestures or the Dock. Pause playback or a game when the user switches away, and stay full screen until the user leaves it.

## 17. Bottom bars

A strip of window-frame surface along the bottom edge holding window-frame controls. Don't use one in a new app: put the controls in the toolbar, or use gradient buttons under the list they act on. If the person asks for one: `[window setAutorecalculatesContentBorderThickness:NO forEdge:NSMinYEdge]` then `[window setContentBorderThickness:22 forEdge:NSMinYEdge]` (22 for small controls, 32 for regular), and keep the window's other content views out of that strip, since the bar is only drawn where nothing opaque covers it; window-frame controls only (no icon buttons, no body controls); no contextual menus; every item also a menu command.
