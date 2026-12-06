//
//  MVKMainMenu.h
//  A standard OS X 10.9 menu bar built in code (no nib), plus a self-check.
//
//  Call +installWithOptions: from -applicationWillFinishLaunching:, then add
//  your own menus and items. Edit MVKMainMenu.m freely: it is a starting
//  point that already follows the OS X 10.9 menu conventions.
//

#import <Cocoa/Cocoa.h>

typedef NS_OPTIONS(NSUInteger, MVKMenuOptions) {
    MVKMenuDocumentBased = 1 << 0,  // Full File menu driven by NSDocument (New, Open..., Save, Duplicate, ...); AppKit adds Open Recent
    MVKMenuPrinting      = 1 << 1,  // File > Page Setup... and Print...  (always on for document-based apps)
    MVKMenuFind          = 1 << 2,  // Edit > Find submenu, wired for NSTextView (which needs setUsesFindBar:YES or
                                    // setUsesFindPanel:YES). Find is an expected command: if the app has anything to
                                    // search and you don't use this, add your own Find... (Command-F) item.
    MVKMenuSpelling      = 1 << 3,  // Edit > Spelling and Grammar, Speech submenus (text-editing apps)
    MVKMenuRichText      = 1 << 4,  // Format menu (Font, Text) and Edit > Paste and Match Style
    MVKMenuHasToolbar    = 1 << 5,  // View > Show/Hide Toolbar, Customize Toolbar...
    MVKMenuFullScreen    = 1 << 6,  // View > Enter Full Screen
    MVKMenuHelp          = 1 << 7,  // Help > AppName Help (only if the bundle contains a help book)
    MVKMenuReplace       = 1 << 8   // With MVKMenuFind: Edit > Find > Find and Replace... (editable text)
};

// The app's short name: CFBundleName, or the process name as a fallback.
NSString *MVKAppName(void);

@interface MVKMainMenu : NSObject

// Builds and installs the menu bar: AppName, File, Edit, [Format], [View], Window, [Help].
//
// The app menu contains "Preferences..." only if the application delegate
// implements -showPreferences:. Set the delegate before calling this.
//
// In an app that is not document-based the File menu contains just Close
// (plus printing if requested). Add your own item-level commands to it, rename
// it with -[NSMenu setTitle:] on both the menu and its parent item, or remove it
// and move Close to the Window menu.
+ (void)installWithOptions:(MVKMenuOptions)options;

// A top-level menu by title ("File", "Edit", "Format", "View", "Window", "Help"); nil if absent.
+ (NSMenu *)menuTitled:(NSString *)title;

// Adds an app-specific top-level menu in the correct place (after View, before Window)
// and returns it, empty. Call once per menu, in left-to-right order.
+ (NSMenu *)addMenuTitled:(NSString *)title;

// Adds the View menu if it is not there yet (for example to hold a
// "Show Details" / "Hide Details" drawer item) and returns it.
+ (NSMenu *)viewMenu;

// Adds an item at the end of `menu`. `key` is a lowercase character or @"";
// `modifiers` is a mask such as NSCommandKeyMask | NSShiftKeyMask. Create items
// that have shortcuts with this method: the self-check can then report a shortcut
// that AppKit removed because a standard command already uses it.
// A nil target sends the action to the first responder, which is what you
// want for nearly every command: AppKit then enables and dims the item for you.
+ (NSMenuItem *)addItemTo:(NSMenu *)menu
                    title:(NSString *)title
                   action:(SEL)action
                      key:(NSString *)key
                modifiers:(NSUInteger)modifiers;

// The same, at a position: index 0 puts the item first (for example "New Note"
// above Close in the File menu). Follow it with a separator where a group ends:
// [menu insertItem:[NSMenuItem separatorItem] atIndex:1].
+ (NSMenuItem *)insertItemInto:(NSMenu *)menu
                       atIndex:(NSInteger)index
                         title:(NSString *)title
                        action:(SEL)action
                           key:(NSString *)key
                     modifiers:(NSUInteger)modifiers;

// Inserts an item (or separator, with +[NSMenuItem separatorItem]) into the
// app-specific section of the Window menu, between Zoom and Bring All to Front.
+ (void)addWindowMenuItem:(NSMenuItem *)item;

// Text description of the whole menu bar followed by lint warnings.
// Run the app with the environment variable MVK_DUMP_MENUS=1 to print this
// about a second after launch and exit. That run is a real launch: the app's
// start-up code runs and the app comes to the front, so quit any running copy first.
+ (NSString *)report;

@end
