//
//  MVKDrawerController.h
//  A side drawer that follows the OS X drawer rules: it opens on its preferred
//  edge (or the other one when there is no room), stays shorter than its window,
//  keeps the window tall enough to show all of the drawer's contents,
//  remembers its width and whether it was open, closes when dragged too narrow,
//  closes when its window is minimized and slides open again when the window
//  returns, and can open by itself when something droppable is dragged to its
//  edge of the window.
//
//  One controller object per drawer. Keep a strong reference to it for as long as
//  the window exists (an instance variable of the window's owner).
//
//  The saved width and open state are kept per drawer name, not per window: in a
//  document-based app every document's "Notes" drawer shares them, so a new
//  document window shows its drawer the way the user last left one.
//

#import <Cocoa/Cocoa.h>

@interface MVKDrawerController : NSObject <NSDrawerDelegate>

// `name` is the user-visible noun for the drawer, title-style ("Details", "Notes").
// It titles the menu item ("Show Details" / "Hide Details") and keys the saved state,
// so give each drawer in the app a different name. `edge` is NSMaxXEdge (right) or
// NSMinXEdge (left). If the drawer was open when last used it opens again, at once
// or as soon as the window is shown.
- (instancetype)initWithName:(NSString *)name
                 contentView:(NSView *)contentView
                parentWindow:(NSWindow *)window
               preferredEdge:(NSRectEdge)edge;

@property (readonly) NSDrawer *drawer;
@property (readonly) NSString *name;
@property (readonly, getter=isOpen) BOOL open;

// Width used the first time, and the limits for resizing. Defaults: 240, 160, 420.
// Set them right after init. Dragging the drawer narrower than minimumWidth closes it.
@property (nonatomic) CGFloat defaultWidth;
@property (nonatomic) CGFloat minimumWidth;
@property (nonatomic) CGFloat maximumWidth;

// The least height at which the whole content view is usable: every control visible, none
// overlapping. While the drawer is open the parent window cannot be made shorter than this
// needs (a window that is too short when the drawer opens grows), and the window's own
// minimum size returns when the drawer closes. Always set it, right after init and after
// the window's minimum size is set. Work it out from the content view's layout: the fixed
// heights and gaps, plus the smallest sensible height of each part that stretches.
@property (nonatomic) CGFloat minimumHeight;

// The menu and toolbar action.
- (IBAction)toggle:(id)sender;
- (void)open;
- (void)close;

// A "Show Name" item whose target is this controller; its title flips by itself.
// Use it in the View menu of an app with one main window:
//     [[MVKMainMenu viewMenu] insertItem:[details menuItem] atIndex:0];
// For an item with a shortcut, create it with +[MVKMainMenu insertItemInto:...]
// (action @selector(toggle:)) and set its target to this controller.
- (NSMenuItem *)menuItem;

// For a drawer on every document window, the View menu item must reach the
// frontmost document instead: give the item a nil target and an action that the
// document (or window delegate) implements by calling -toggle:, and call this
// from the same object's -validateMenuItem: to flip the title.
- (void)updateTitleOfMenuItem:(NSMenuItem *)item;

// Opens the drawer when a drag carrying any of these pasteboard types reaches the
// drawer's edge of the parent window, so the user can drop onto the drawer's
// contents. The content view (or a view inside it) must itself accept the drop.
- (void)openWhenDraggingTypes:(NSArray *)pasteboardTypes;

@end
