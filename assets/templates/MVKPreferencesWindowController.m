//
//  MVKPreferencesWindowController.m
//  See MVKPreferencesWindowController.h. Written for the 10.9 SDK.
//

#import "MVKPreferencesWindowController.h"

static NSString * const MVKPreferencesPaneKey = @"MVKPreferencesSelectedPane";
static NSString * const MVKPreferencesOriginKey = @"MVKPreferencesWindowTopLeft";

// The pane toolbar is the window's navigation: View > Hide Toolbar and
// Customize Toolbar... stay dimmed while this window is the main window.
@interface MVKPreferencesWindow : NSWindow
@end

@implementation MVKPreferencesWindow
- (BOOL)validateUserInterfaceItem:(id <NSValidatedUserInterfaceItem>)item {
    if ([item action] == @selector(toggleToolbarShown:) || [item action] == @selector(runToolbarCustomizationPalette:)) return NO;
    return [super validateUserInterfaceItem:item];
}
- (void)toggleToolbarShown:(id)sender { }
- (void)runToolbarCustomizationPalette:(id)sender { }
@end

@implementation MVKPreferencesWindowController {
    NSMutableArray *_identifiers;
    NSMutableDictionary *_titles, *_images, *_views;
    NSString *_selected;
}

- (instancetype)init {
    NSWindow *window = [[MVKPreferencesWindow alloc] initWithContentRect:NSMakeRect(0, 0, 480, 240)
                                                               styleMask:NSTitledWindowMask | NSClosableWindowMask
                                                                 backing:NSBackingStoreBuffered
                                                                   defer:YES];
    self = [super initWithWindow:window];
    if (!self) return nil;
    [window setReleasedWhenClosed:NO];
    [window setShowsToolbarButton:NO];
    [window setExcludedFromWindowsMenu:YES];
    _identifiers = [NSMutableArray array];
    _titles = [NSMutableDictionary dictionary];
    _images = [NSMutableDictionary dictionary];
    _views = [NSMutableDictionary dictionary];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(windowMoved:)
                                                 name:NSWindowDidMoveNotification object:window];
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)addPaneWithIdentifier:(NSString *)identifier title:(NSString *)title image:(NSImage *)image view:(NSView *)view {
    [_identifiers addObject:identifier];
    [_titles setObject:title forKey:identifier];
    if (image) {
        if ([image size].width > 32 || [image size].height > 32) {     // toolbar icons are 32 x 32 points
            image = [image copy];
            [image setSize:NSMakeSize(32, 32)];
        }
        [_images setObject:image forKey:identifier];
    }
    [view setTranslatesAutoresizingMaskIntoConstraints:YES];
    [view setAutoresizingMask:NSViewNotSizable];
    [_views setObject:view forKey:identifier];
}

- (NSString *)selectedPaneIdentifier {
    return _selected;
}

- (void)showWindow:(id)sender {
    NSWindow *window = [self window];
    if (!_selected && [_identifiers count]) {
        if ([_identifiers count] > 1) {
            NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"MVKPreferencesToolbar"];
            [toolbar setDelegate:self];
            [toolbar setAllowsUserCustomization:NO];
            [toolbar setAutosavesConfiguration:NO];
            [toolbar setDisplayMode:NSToolbarDisplayModeIconAndLabel];
            [window setToolbar:toolbar];
        }
        NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:MVKPreferencesPaneKey];
        NSString *first = [_identifiers containsObject:saved] ? saved : [_identifiers objectAtIndex:0];
        [self showPane:first animate:NO];

        NSString *origin = [[NSUserDefaults standardUserDefaults] stringForKey:MVKPreferencesOriginKey];
        if (origin) {
            [window setFrameTopLeftPoint:NSPointFromString(origin)];
            NSRect frame = [window constrainFrameRect:[window frame] toScreen:[window screen] ?: [NSScreen mainScreen]];
            [window setFrame:frame display:NO];
        } else {
            [window center];
        }
    }
    [super showWindow:sender];
}

- (void)selectPaneWithIdentifier:(NSString *)identifier {
    if ([_identifiers containsObject:identifier]) [self showPane:identifier animate:[[self window] isVisible]];
}

- (void)selectPaneFromToolbar:(NSToolbarItem *)sender {
    [self showPane:[sender itemIdentifier] animate:YES];
}

- (void)showPane:(NSString *)identifier animate:(BOOL)animate {
    if ([identifier isEqualToString:_selected]) return;
    NSWindow *window = [self window];
    NSView *view = [_views objectForKey:identifier];
    NSView *old = _selected ? [_views objectForKey:_selected] : nil;
    _selected = [identifier copy];
    [[NSUserDefaults standardUserDefaults] setObject:identifier forKey:MVKPreferencesPaneKey];
    [[window toolbar] setSelectedItemIdentifier:identifier];

    if ([_identifiers count] > 1) {
        [window setTitle:[_titles objectForKey:identifier]];
    } else {
        NSString *app = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"] ?: [[NSProcessInfo processInfo] processName];
        [window setTitle:[app stringByAppendingString:@" Preferences"]];
    }

    // Keep the title bar where it is and grow or shrink downward.
    [old removeFromSuperview];
    NSSize size = [view frame].size;
    NSRect content = [window contentRectForFrameRect:[window frame]];
    NSRect target = [window frameRectForContentRect:NSMakeRect(NSMinX(content), NSMaxY(content) - size.height, size.width, size.height)];
    [window setFrame:target display:YES animate:animate];
    [view setFrameOrigin:NSZeroPoint];
    [[window contentView] addSubview:view];
    [window recalculateKeyViewLoop];
    [window makeFirstResponder:[view nextValidKeyView]];
}

- (void)windowMoved:(NSNotification *)notification {
    NSRect frame = [[self window] frame];
    [[NSUserDefaults standardUserDefaults] setObject:NSStringFromPoint(NSMakePoint(NSMinX(frame), NSMaxY(frame)))
                                              forKey:MVKPreferencesOriginKey];
}

#pragma mark - Toolbar

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar { return _identifiers; }
- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar { return _identifiers; }
- (NSArray *)toolbarSelectableItemIdentifiers:(NSToolbar *)toolbar { return _identifiers; }

- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar itemForItemIdentifier:(NSString *)identifier willBeInsertedIntoToolbar:(BOOL)flag {
    NSToolbarItem *item = [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
    [item setLabel:[_titles objectForKey:identifier]];
    [item setImage:[_images objectForKey:identifier]];
    [item setTarget:self];
    [item setAction:@selector(selectPaneFromToolbar:)];
    return item;
}

@end
