//
//  MVKMainMenu.m
//  Standard OS X 10.9 menu bar built in code. See MVKMainMenu.h.
//
//  Written for the 10.9 SDK (old constant names such as NSCommandKeyMask).
//

#import "MVKMainMenu.h"

#define CMD   NSCommandKeyMask
#define SHIFT NSShiftKeyMask
#define OPT   NSAlternateKeyMask
#define CTRL  NSControlKeyMask

static const NSInteger MVKWindowMenuCustomSectionTag = 9001;   // separator that ends the app-specific section

NSString *MVKAppName(void) {
    NSString *name = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"];
    if (![name length]) name = [[NSProcessInfo processInfo] processName];
    return name;
}

#pragma mark - Small helpers

static NSString *MVKShortcutName(NSString *key, NSUInteger mods);

// Shortcut each item was created with, for the self-check: AppKit silently removes
// a shortcut that duplicates a standard command's (a second Command-H, for example).
static NSMapTable *MVKRequestedShortcuts(void) {
    static NSMapTable *table = nil;
    if (!table) table = [NSMapTable weakToStrongObjectsMapTable];
    return table;
}

static NSMenuItem *MVKAdd(NSMenu *menu, NSString *title, SEL action, NSString *key, NSUInteger mods) {
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:action keyEquivalent:(key ? key : @"")];
    if ([key length]) {
        [item setKeyEquivalentModifierMask:mods];
        [MVKRequestedShortcuts() setObject:MVKShortcutName(key, mods) forKey:item];
    }
    [menu addItem:item];
    return item;
}

static void MVKSeparator(NSMenu *menu) {
    [menu addItem:[NSMenuItem separatorItem]];
}

static NSMenu *MVKAddSubmenu(NSMenu *parent, NSString *title) {
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:NULL keyEquivalent:@""];
    NSMenu *submenu = [[NSMenu alloc] initWithTitle:title];
    [item setSubmenu:submenu];
    [parent addItem:item];
    return submenu;
}

#pragma mark - Actions that AppKit does not provide

@interface MVKMenuActions : NSObject
+ (MVKMenuActions *)shared;
@end

@implementation MVKMenuActions

+ (MVKMenuActions *)shared {
    static MVKMenuActions *shared = nil;
    if (!shared) shared = [[MVKMenuActions alloc] init];
    return shared;
}

- (NSArray *)closableWindows {
    NSMutableArray *result = [NSMutableArray array];
    for (NSWindow *window in [NSApp orderedWindows]) {
        if ([window isVisible] && ![window isKindOfClass:[NSPanel class]] && ([window styleMask] & NSClosableWindowMask)) {
            [result addObject:window];
        }
    }
    return result;
}

// File > Close All (the Option-key alternate of Close).
- (void)closeAllWindows:(id)sender {
    for (NSWindow *window in [self closableWindows]) [window performClose:sender];
}

// Format > Text > Show Ruler / Hide Ruler. Sent through here so that the title flips;
// NSTextView's own validation of toggleRuler: puts a checkmark on the item instead.
- (void)toggleTextRuler:(id)sender {
    [NSApp sendAction:@selector(toggleRuler:) to:nil from:sender];
}

- (BOOL)validateMenuItem:(NSMenuItem *)item {
    if ([item action] == @selector(closeAllWindows:)) return [[self closableWindows] count] > 0;
    if ([item action] == @selector(toggleTextRuler:)) {
        id text = [NSApp targetForAction:@selector(toggleRuler:)];
        BOOL visible = [text respondsToSelector:@selector(isRulerVisible)] && [text isRulerVisible];
        [item setTitle:visible ? @"Hide Ruler" : @"Show Ruler"];
        return [text respondsToSelector:@selector(usesRuler)] && [text usesRuler];
    }
    return YES;
}

@end

#pragma mark - The menus

@implementation MVKMainMenu

+ (NSMenuItem *)addItemTo:(NSMenu *)menu title:(NSString *)title action:(SEL)action
                      key:(NSString *)key modifiers:(NSUInteger)modifiers {
    return MVKAdd(menu, title, action, key, modifiers);
}

+ (NSMenuItem *)insertItemInto:(NSMenu *)menu atIndex:(NSInteger)index title:(NSString *)title action:(SEL)action
                           key:(NSString *)key modifiers:(NSUInteger)modifiers {
    NSMenuItem *item = MVKAdd(menu, title, action, key, modifiers);
    if (index >= 0 && index < [menu numberOfItems] - 1) {
        [menu removeItem:item];
        [menu insertItem:item atIndex:index];
    }
    return item;
}

+ (NSMenu *)menuTitled:(NSString *)title {
    return [[[NSApp mainMenu] itemWithTitle:title] submenu];
}

+ (NSMenu *)addMenuTitled:(NSString *)title {
    NSMenu *bar = [NSApp mainMenu];
    NSInteger index = [bar indexOfItemWithTitle:@"Window"];
    if (index < 0) index = [bar numberOfItems];
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:NULL keyEquivalent:@""];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:title];
    [item setSubmenu:menu];
    [bar insertItem:item atIndex:index];
    return menu;
}

+ (NSMenu *)viewMenu {
    NSMenu *view = [self menuTitled:@"View"];
    if (view) return view;
    // View sits after Edit (and Format, if present), before any app-specific menus.
    NSMenu *bar = [NSApp mainMenu];
    NSInteger index = [bar indexOfItemWithTitle:@"Format"];
    if (index < 0) index = [bar indexOfItemWithTitle:@"Edit"];
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:@"View" action:NULL keyEquivalent:@""];
    view = [[NSMenu alloc] initWithTitle:@"View"];
    [item setSubmenu:view];
    [bar insertItem:item atIndex:index + 1];
    return view;
}

+ (void)addWindowMenuItem:(NSMenuItem *)item {
    NSMenu *window = [self menuTitled:@"Window"];
    NSInteger index = [window indexOfItemWithTag:MVKWindowMenuCustomSectionTag];
    if (index < 0) { [window addItem:item]; return; }
    [window insertItem:item atIndex:index];
    // The section is closed by a separator that stays hidden while the section is empty.
    [[window itemAtIndex:index + 1] setHidden:NO];
}

+ (void)installWithOptions:(MVKMenuOptions)options {
    NSString *appName = MVKAppName();
    BOOL documentBased = (options & MVKMenuDocumentBased) != 0;
    BOOL printing = documentBased || (options & MVKMenuPrinting);

    NSMenu *bar = [[NSMenu alloc] initWithTitle:@"MainMenu"];

    // ----- App menu: About | Preferences... | Services | Hide, Hide Others, Show All | Quit
    NSMenuItem *appItem = [[NSMenuItem alloc] initWithTitle:appName action:NULL keyEquivalent:@""];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:appName];
    [appItem setSubmenu:appMenu];
    [bar addItem:appItem];

    MVKAdd(appMenu, [@"About " stringByAppendingString:appName], @selector(orderFrontStandardAboutPanel:), @"", 0);
    MVKSeparator(appMenu);
    if ([[NSApp delegate] respondsToSelector:NSSelectorFromString(@"showPreferences:")]) {
        MVKAdd(appMenu, @"Preferences…", NSSelectorFromString(@"showPreferences:"), @",", CMD);
        MVKSeparator(appMenu);
    }
    NSMenu *services = MVKAddSubmenu(appMenu, @"Services");
    MVKSeparator(appMenu);
    MVKAdd(appMenu, [@"Hide " stringByAppendingString:appName], @selector(hide:), @"h", CMD);
    MVKAdd(appMenu, @"Hide Others", @selector(hideOtherApplications:), @"h", CMD | OPT);
    MVKAdd(appMenu, @"Show All", @selector(unhideAllApplications:), @"", 0);
    MVKSeparator(appMenu);
    MVKAdd(appMenu, [@"Quit " stringByAppendingString:appName], @selector(terminate:), @"q", CMD);

    // ----- File menu
    NSMenu *file = MVKAddSubmenu(bar, @"File");
    if (documentBased) {
        MVKAdd(file, @"New", @selector(newDocument:), @"n", CMD);
        MVKAdd(file, @"Open…", @selector(openDocument:), @"o", CMD);
        // NSDocumentController inserts the Open Recent submenu here, directly below the openDocument: item.
        MVKSeparator(file);
    }
    MVKAdd(file, @"Close", @selector(performClose:), @"w", CMD);
    NSMenuItem *closeAll = MVKAdd(file, @"Close All", @selector(closeAllWindows:), @"w", CMD | OPT);
    [closeAll setTarget:[MVKMenuActions shared]];
    [closeAll setAlternate:YES];                         // shown in place of Close while Option is held
    if (documentBased) {
        MVKAdd(file, @"Save…", @selector(saveDocument:), @"s", CMD);
        MVKAdd(file, @"Duplicate", @selector(duplicateDocument:), @"s", CMD | SHIFT);
        NSMenuItem *saveAs = MVKAdd(file, @"Save As…", @selector(saveDocumentAs:), @"s", CMD | SHIFT | OPT);
        [saveAs setAlternate:YES];                       // legacy command, Option-key alternate of Duplicate only
        MVKAdd(file, @"Rename…", @selector(renameDocument:), @"", 0);
        MVKAdd(file, @"Move To…", @selector(moveDocument:), @"", 0);
        MVKAdd(file, @"Revert to Saved", @selector(revertDocumentToSaved:), @"", 0);
    }
    if (printing) {
        MVKSeparator(file);
        MVKAdd(file, @"Page Setup…", @selector(runPageLayout:), @"p", CMD | SHIFT);
        // NSDocument prints with printDocument:. Elsewhere, print: goes to the first responder view.
        MVKAdd(file, @"Print…", documentBased ? @selector(printDocument:) : @selector(print:), @"p", CMD);
    }

    // ----- Edit menu. AppKit appends Start Dictation... and Special Characters... to a menu titled "Edit".
    NSMenu *edit = MVKAddSubmenu(bar, @"Edit");
    MVKAdd(edit, @"Undo", @selector(undo:), @"z", CMD);                 // AppKit retitles: "Undo Typing"
    MVKAdd(edit, @"Redo", @selector(redo:), @"z", CMD | SHIFT);
    MVKSeparator(edit);
    MVKAdd(edit, @"Cut", @selector(cut:), @"x", CMD);
    MVKAdd(edit, @"Copy", @selector(copy:), @"c", CMD);
    MVKAdd(edit, @"Paste", @selector(paste:), @"v", CMD);
    if (options & MVKMenuRichText) {
        MVKAdd(edit, @"Paste and Match Style", @selector(pasteAsPlainText:), @"v", CMD | SHIFT | OPT);
    }
    MVKAdd(edit, @"Delete", @selector(delete:), @"", 0);
    MVKAdd(edit, @"Select All", @selector(selectAll:), @"a", CMD);
    if (options & MVKMenuFind) {
        MVKSeparator(edit);
        NSMenu *find = MVKAddSubmenu(edit, @"Find");                  // no ellipsis on the parent of a submenu
        [MVKAdd(find, @"Find…", @selector(performFindPanelAction:), @"f", CMD) setTag:1];
        if (options & MVKMenuReplace) {
            [MVKAdd(find, @"Find and Replace…", @selector(performFindPanelAction:), @"f", CMD | OPT) setTag:12];
        }
        [MVKAdd(find, @"Find Next", @selector(performFindPanelAction:), @"g", CMD) setTag:2];
        [MVKAdd(find, @"Find Previous", @selector(performFindPanelAction:), @"g", CMD | SHIFT) setTag:3];
        [MVKAdd(find, @"Use Selection for Find", @selector(performFindPanelAction:), @"e", CMD) setTag:7];
        MVKAdd(find, @"Jump to Selection", @selector(centerSelectionInVisibleArea:), @"j", CMD);
    }
    if (options & MVKMenuSpelling) {
        if (!(options & MVKMenuFind)) MVKSeparator(edit);
        NSMenu *spelling = MVKAddSubmenu(edit, @"Spelling and Grammar");
        MVKAdd(spelling, @"Show Spelling and Grammar", @selector(showGuessPanel:), @":", CMD);
        MVKAdd(spelling, @"Check Document Now", @selector(checkSpelling:), @";", CMD);
        MVKSeparator(spelling);
        MVKAdd(spelling, @"Check Spelling While Typing", @selector(toggleContinuousSpellChecking:), @"", 0);
        NSMenu *speech = MVKAddSubmenu(edit, @"Speech");
        MVKAdd(speech, @"Start Speaking", @selector(startSpeaking:), @"", 0);
        MVKAdd(speech, @"Stop Speaking", @selector(stopSpeaking:), @"", 0);
    }

    // ----- Format menu (styled-text apps only)
    if (options & MVKMenuRichText) {
        NSFontManager *fonts = [NSFontManager sharedFontManager];
        NSMenu *format = MVKAddSubmenu(bar, @"Format");
        NSMenu *font = MVKAddSubmenu(format, @"Font");
        [MVKAdd(font, @"Show Fonts", @selector(orderFrontFontPanel:), @"t", CMD) setTarget:fonts];
        NSMenuItem *bold = MVKAdd(font, @"Bold", @selector(addFontTrait:), @"b", CMD);
        [bold setTarget:fonts]; [bold setTag:NSBoldFontMask];
        NSMenuItem *italic = MVKAdd(font, @"Italic", @selector(addFontTrait:), @"i", CMD);
        [italic setTarget:fonts]; [italic setTag:NSItalicFontMask];
        MVKAdd(font, @"Underline", @selector(underline:), @"u", CMD);
        MVKSeparator(font);
        NSMenuItem *bigger = MVKAdd(font, @"Bigger", @selector(modifyFont:), @"+", CMD);
        [bigger setTarget:fonts]; [bigger setTag:NSSizeUpFontAction];
        NSMenuItem *smaller = MVKAdd(font, @"Smaller", @selector(modifyFont:), @"-", CMD);
        [smaller setTarget:fonts]; [smaller setTag:NSSizeDownFontAction];
        MVKSeparator(font);
        MVKAdd(font, @"Show Colors", @selector(orderFrontColorPanel:), @"c", CMD | SHIFT);
        MVKSeparator(font);
        MVKAdd(font, @"Copy Style", @selector(copyFont:), @"c", CMD | OPT);
        MVKAdd(font, @"Paste Style", @selector(pasteFont:), @"v", CMD | OPT);
        NSMenu *text = MVKAddSubmenu(format, @"Text");
        MVKAdd(text, @"Align Left", @selector(alignLeft:), @"{", CMD);
        MVKAdd(text, @"Center", @selector(alignCenter:), @"|", CMD);
        MVKAdd(text, @"Justify", @selector(alignJustified:), @"", 0);
        MVKAdd(text, @"Align Right", @selector(alignRight:), @"}", CMD);
        MVKSeparator(text);
        [MVKAdd(text, @"Show Ruler", @selector(toggleTextRuler:), @"r", CMD) setTarget:[MVKMenuActions shared]];
        MVKAdd(text, @"Copy Ruler", @selector(copyRuler:), @"c", CMD | CTRL);
        MVKAdd(text, @"Paste Ruler", @selector(pasteRuler:), @"v", CMD | CTRL);
    }

    // ----- View menu (needed when a window has a toolbar or can go full screen)
    if (options & (MVKMenuHasToolbar | MVKMenuFullScreen)) {
        NSMenu *view = MVKAddSubmenu(bar, @"View");
        if (options & MVKMenuHasToolbar) {
            MVKAdd(view, @"Show Toolbar", @selector(toggleToolbarShown:), @"t", CMD | OPT);   // AppKit flips Show/Hide
            MVKAdd(view, @"Customize Toolbar…", @selector(runToolbarCustomizationPalette:), @"", 0);
        }
        if (options & MVKMenuFullScreen) {
            if (options & MVKMenuHasToolbar) MVKSeparator(view);
            MVKAdd(view, @"Enter Full Screen", @selector(toggleFullScreen:), @"f", CMD | CTRL); // AppKit flips Enter/Exit
        }
    }

    // ----- Window menu: Minimize, Zoom | app-specific | Bring All to Front | (window list, added by AppKit)
    NSMenu *window = MVKAddSubmenu(bar, @"Window");
    MVKAdd(window, @"Minimize", @selector(performMiniaturize:), @"m", CMD);
    NSMenuItem *minimizeAll = MVKAdd(window, @"Minimize All", @selector(miniaturizeAll:), @"m", CMD | OPT);
    [minimizeAll setAlternate:YES];
    MVKAdd(window, @"Zoom", @selector(performZoom:), @"", 0);
    MVKSeparator(window);
    NSMenuItem *customSectionEnd = [NSMenuItem separatorItem];     // app-specific items are inserted above this one
    [customSectionEnd setTag:MVKWindowMenuCustomSectionTag];
    [customSectionEnd setHidden:YES];                              // hidden until the section has an item
    [window addItem:customSectionEnd];
    MVKAdd(window, @"Bring All to Front", @selector(arrangeInFront:), @"", 0);

    // ----- Help menu (only when the bundle really contains a help book)
    NSMenu *help = nil;
    if (options & MVKMenuHelp) {
        help = MVKAddSubmenu(bar, @"Help");
        // No shortcut: Command-? belongs to the system, which opens the Help menu itself.
        MVKAdd(help, [appName stringByAppendingString:@" Help"], @selector(showHelp:), @"", 0);
    }

    [NSApp setMainMenu:bar];
    [NSApp setServicesMenu:services];
    [NSApp setWindowsMenu:window];
    if (help) [NSApp setHelpMenu:help];

    // Self-check: MVK_DUMP_MENUS=1 prints the menu bar and lint warnings, then exits.
    if (getenv("MVK_DUMP_MENUS")) {
        [[NSNotificationCenter defaultCenter] addObserverForName:NSApplicationDidFinishLaunchingNotification
                                                          object:nil queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [NSApp activateIgnoringOtherApps:YES];      // items validate against the key window
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    printf("%s\n", [[MVKMainMenu report] UTF8String]);
                    fflush(stdout);
                    exit(0);
                });
            });
        }];
    }
}

#pragma mark - Report and lint

static NSString *MVKShortcutName(NSString *key, NSUInteger mods) {
    if (![key length]) return @"";
    BOOL uppercase = ![key isEqualToString:[key lowercaseString]];
    NSMutableString *s = [NSMutableString string];          // order: Control, Option, Shift, Command
    if (mods & CTRL) [s appendString:@"Ctrl-"];
    if (mods & OPT) [s appendString:@"Opt-"];
    if ((mods & SHIFT) || uppercase) [s appendString:@"Shift-"];
    if (mods & CMD) [s appendString:@"Cmd-"];
    unichar c = [key characterAtIndex:0];
    if (c == 0x08 || c == 0x7F) [s appendString:@"Delete"];
    else if (c == 0x1B) [s appendString:@"Esc"];
    else if (c == NSUpArrowFunctionKey) [s appendString:@"Up"];
    else if (c == NSDownArrowFunctionKey) [s appendString:@"Down"];
    else if (c == NSLeftArrowFunctionKey) [s appendString:@"Left"];
    else if (c == NSRightArrowFunctionKey) [s appendString:@"Right"];
    else if (c == 0xF747) [s appendString:@"fn fn"];
    else if ([key isEqualToString:@"\r"]) [s appendString:@"Return"];
    else if ([key isEqualToString:@" "]) [s appendString:@"Space"];
    else if ([key isEqualToString:@"\t"]) [s appendString:@"Tab"];
    else if ([key characterAtIndex:0] < 0x21 || [key characterAtIndex:0] >= 0x7F) [s appendFormat:@"(key U+%04X)", [key characterAtIndex:0]];
    else [s appendString:[key uppercaseString]];
    return s;
}

static NSString *MVKShortcut(NSMenuItem *item) {
    return MVKShortcutName([item keyEquivalent], [item keyEquivalentModifierMask]);
}

static BOOL MVKIsListMenu(NSString *path) {
    // Menus whose items are user or system data rather than commands.
    return [path hasSuffix:@"Open Recent"] || [path hasSuffix:@"Services"] || [path isEqualToString:@"Window"];
}

static void MVKWalk(NSMenu *menu, NSString *path, int depth, NSMutableString *out,
                    NSMutableArray *warnings, NSMutableDictionary *shortcuts) {
    [menu update];      // run validation so titles and enabled states are current
    NSString *indent = [@"" stringByPaddingToLength:(NSUInteger)(depth * 2) withString:@" " startingAtIndex:0];
    for (NSMenuItem *item in [menu itemArray]) {
        if ([item isHidden]) continue;
        if ([item isSeparatorItem]) { [out appendFormat:@"%@----\n", indent]; continue; }
        NSString *title = [item title];
        NSString *shortcut = MVKShortcut(item);
        [out appendFormat:@"%@%@", indent, title];
        if ([shortcut length]) [out appendFormat:@"   [%@]", shortcut];
        if ([item isAlternate]) [out appendString:@"   (alternate, shown while its modifier is held)"];
        if ([item state] == NSOnState) [out appendString:@"   (checkmark)"];
        if ([item state] == NSMixedState) [out appendString:@"   (dash)"];

        if ([item hasSubmenu]) {
            [out appendString:@"  >\n"];
            NSString *subpath = [path length] ? [NSString stringWithFormat:@"%@ > %@", path, title] : title;
            MVKWalk([item submenu], subpath, depth + 1, out, warnings, shortcuts);
        } else {
            if ([item action]) [out appendFormat:@"   -> %@", NSStringFromSelector([item action])];
            if (![item isEnabled]) [out appendString:@"   (dimmed now)"];
            [out appendString:@"\n"];
            if (![item action] && !MVKIsListMenu(path)) {
                [warnings addObject:[NSString stringWithFormat:@"\"%@ > %@\" has no action.", path, title]];
            }
        }

        if (MVKIsListMenu(path)) continue;
        // Items AppKit appends to the Edit menu are the system's own.
        if ([item action] == NSSelectorFromString(@"startDictation:") ||
            [item action] == NSSelectorFromString(@"orderFrontCharacterPalette:")) continue;
        NSString *where = [NSString stringWithFormat:@"\"%@ > %@\"", path, title];
        if ([title rangeOfString:@"..."].location != NSNotFound) {
            [warnings addObject:[NSString stringWithFormat:@"%@ uses three periods; use the ellipsis character (Option-;).", where]];
        }
        if ([title hasSuffix:@":"]) {
            [warnings addObject:[NSString stringWithFormat:@"%@ ends with a colon; menu items never do.", where]];
        }
        if ([title length]) {
            NSString *first = [title substringToIndex:1];
            if (![first isEqualToString:[first uppercaseString]]) {
                [warnings addObject:[NSString stringWithFormat:@"%@ should use title-style capitalization.", where]];
            }
        }
        NSString *lower = [title lowercaseString];
        if ([lower hasPrefix:@"settings"] || [lower hasPrefix:@"options…"]) {
            [warnings addObject:[NSString stringWithFormat:@"%@: on 10.9 this command is \"Preferences…\" in the app menu.", where]];
        }
        if ([lower isEqualToString:@"exit"]) {
            [warnings addObject:[NSString stringWithFormat:@"%@: the command is \"Quit\", in the app menu.", where]];
        }
        NSString *requested = [MVKRequestedShortcuts() objectForKey:item];
        if (requested && ![shortcut length]) {
            [warnings addObject:[NSString stringWithFormat:@"%@ was given %@, which belongs to a standard command; AppKit removed it. Choose another shortcut.",
                                 where, requested]];
        }
        if ([shortcut length]) {
            NSString *other = [shortcuts objectForKey:shortcut];
            if (other) {
                [warnings addObject:[NSString stringWithFormat:@"%@ and %@ share the shortcut %@.", other, where, shortcut]];
            } else {
                [shortcuts setObject:where forKey:shortcut];
            }
            // Standard shortcuts keep their standard meaning.
            NSDictionary *standard = @{ @"Cmd-Q": @"terminate:", @"Cmd-H": @"hide:", @"Opt-Cmd-H": @"hideOtherApplications:",
                                        @"Cmd-M": @"performMiniaturize:", @"Cmd-W": @"performClose:", @"Cmd-Z": @"undo:",
                                        @"Shift-Cmd-Z": @"redo:", @"Cmd-X": @"cut:", @"Cmd-C": @"copy:", @"Cmd-V": @"paste:",
                                        @"Cmd-A": @"selectAll:", @"Cmd-,": @"showPreferences:" };
            NSString *expected = [standard objectForKey:shortcut];
            if (expected && [item action] && ![NSStringFromSelector([item action]) isEqualToString:expected]) {
                [warnings addObject:[NSString stringWithFormat:@"%@ uses %@, which is reserved for the standard command (%@).",
                                     where, shortcut, expected]];
            }
            NSSet *system = [NSSet setWithObjects:@"Cmd-Space", @"Shift-Cmd-Space", @"Opt-Cmd-Space", @"Ctrl-Cmd-Space",
                             @"Cmd-Tab", @"Shift-Cmd-Tab", @"Cmd-`", @"Shift-Cmd-`", @"Opt-Cmd-`", @"Opt-Cmd-Esc",
                             @"Opt-Cmd-D", @"Shift-Cmd-Q", @"Opt-Shift-Cmd-Q", @"Shift-Cmd-3", @"Ctrl-Shift-Cmd-3",
                             @"Shift-Cmd-4", @"Ctrl-Shift-Cmd-4", @"Opt-Cmd-8", @"Ctrl-Opt-Cmd-8", @"Opt-Cmd--",
                             @"Opt-Cmd-=", @"Opt-Cmd-/", @"Ctrl-Opt-Cmd-,", @"Ctrl-Opt-Cmd-.", @"Cmd-?", @"Shift-Cmd-/",
                             @"Cmd-Left", @"Cmd-Right", nil];
            if ([system containsObject:shortcut]) {
                [warnings addObject:[NSString stringWithFormat:@"%@ uses %@, which OS X reserves.", where, shortcut]];
            }
        }
    }
}

+ (NSString *)report {
    NSMutableString *out = [NSMutableString stringWithString:@"MENU BAR\n"];
    NSMutableArray *warnings = [NSMutableArray array];
    NSMutableDictionary *shortcuts = [NSMutableDictionary dictionary];
    NSMenu *bar = [NSApp mainMenu];
    NSArray *items = [bar itemArray];

    NSMutableArray *titles = [NSMutableArray array];
    for (NSUInteger i = 0; i < [items count]; i++) {
        NSMenuItem *top = [items objectAtIndex:i];
        NSString *title = (i == 0) ? MVKAppName() : [top title];
        [titles addObject:title];
        [out appendFormat:@"%@%@\n", title, (i == 0) ? @"   (app menu)" : @""];
        MVKWalk([top submenu], title, 1, out, warnings, shortcuts);
    }

    // Order: AppName, File, Edit, Format, View, (app-specific...), Window, Help
    NSArray *leading = @[ @"File", @"Edit", @"Format", @"View" ];
    NSInteger last = 0;
    for (NSString *name in leading) {
        NSUInteger index = [titles indexOfObject:name];
        if (index == NSNotFound) continue;
        if ((NSInteger)index < last) [warnings addObject:[NSString stringWithFormat:@"The %@ menu is out of order (File, Edit, Format, View).", name]];
        last = (NSInteger)index;
    }
    NSUInteger windowIndex = [titles indexOfObject:@"Window"];
    NSUInteger helpIndex = [titles indexOfObject:@"Help"];
    NSUInteger count = [titles count];
    if ([titles indexOfObject:@"Edit"] == NSNotFound) {
        [warnings addObject:@"There is no Edit menu; if the app has a text field anywhere, Cut, Copy, Paste and Undo will not work in it."];
    }
    if (windowIndex == NSNotFound) {
        [warnings addObject:@"There is no Window menu; every app needs one for Minimize and Zoom."];
    } else if (helpIndex == NSNotFound && windowIndex != count - 1) {
        [warnings addObject:@"App-specific menus belong before the Window menu."];
    } else if (helpIndex != NSNotFound && windowIndex != helpIndex - 1) {
        [warnings addObject:@"The Window menu belongs immediately before Help."];
    }
    if (helpIndex != NSNotFound && helpIndex != count - 1) {
        [warnings addObject:@"The Help menu must be last."];
    }
    if (windowIndex != NSNotFound && (NSInteger)windowIndex < last) {
        [warnings addObject:@"The Window menu must come after File, Edit, Format and View."];
    }

    // App menu shape.
    NSMenu *appMenu = [[items firstObject] submenu];
    NSArray *appItems = [appMenu itemArray];
    if ([appItems count]) {
        if (![[[appItems firstObject] title] hasPrefix:@"About "]) [warnings addObject:@"The app menu must start with \"About AppName\"."];
        if (![[[appItems lastObject] title] hasPrefix:@"Quit "]) [warnings addObject:@"The app menu must end with \"Quit AppName\"."];
    }
    for (NSUInteger i = 1; i < [items count]; i++) {
        NSMenu *menu = [[items objectAtIndex:i] submenu];
        for (NSMenuItem *item in [menu itemArray]) {
            NSString *t = [item title];
            if ([t hasPrefix:@"Preferences"] || [t hasPrefix:@"Quit"] || [t hasPrefix:@"About "]) {
                [warnings addObject:[NSString stringWithFormat:@"\"%@\" belongs in the app menu, not in %@.", t, [titles objectAtIndex:i]]];
            }
        }
    }
    if ([MVKAppName() length] > 16) {
        [warnings addObject:@"CFBundleName is longer than 16 characters; give the app a shorter menu-bar name."];
    }

    // Toolbars: one style per toolbar, and only template images inside toolbar controls.
    for (NSWindow *window in [NSApp windows]) {
        NSToolbar *toolbar = [window toolbar];
        if (!toolbar) continue;
        NSUInteger controls = 0, icons = 0;
        for (NSToolbarItem *item in [toolbar items]) {
            NSView *view = [item view];
            if ([view isKindOfClass:[NSSearchField class]]) continue;
            if ([[item itemIdentifier] hasPrefix:@"NSToolbar"]) continue;       // spaces, separators and other system items
            if (view) {
                controls++;
                NSMutableArray *images = [NSMutableArray array];
                if ([view isKindOfClass:[NSSegmentedControl class]]) {
                    for (NSInteger i = 0; i < [(NSSegmentedControl *)view segmentCount]; i++) {
                        NSImage *image = [(NSSegmentedControl *)view imageForSegment:i];
                        if (image) [images addObject:image];
                    }
                } else if ([view respondsToSelector:@selector(image)] && [(NSButton *)view image]) {
                    [images addObject:[(NSButton *)view image]];
                }
                for (NSImage *image in images) {
                    if (![image isTemplate]) {
                        [warnings addObject:[NSString stringWithFormat:@"Toolbar item \"%@\" has a full-color image inside a toolbar control; "
                                             @"use a template image there, or make the toolbar all freestanding icons (MVKToolbarIconItem).", [item label]]];
                    }
                }
            } else if ([item image]) {
                icons++;
            }
        }
        if (controls && icons) {
            [warnings addObject:[NSString stringWithFormat:@"The toolbar of \"%@\" mixes toolbar controls and freestanding icons; use one style.", [window title]]];
        }
    }

    [out appendString:@"\nWARNINGS\n"];
    if ([warnings count] == 0) [out appendString:@"none\n"];
    for (NSString *warning in warnings) [out appendFormat:@"- %@\n", warning];
    [out appendString:@"\nThis check covers structure and naming only. Still read the tree against references/menus.md:\n"
                      @"ellipses, grouping, toggles, and whether every toolbar, contextual and drawer command is here.\n"];
    return out;
}

@end
