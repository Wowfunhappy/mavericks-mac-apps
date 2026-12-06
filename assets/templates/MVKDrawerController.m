//
//  MVKDrawerController.m
//  See MVKDrawerController.h. Written for the 10.9 SDK.
//

#import "MVKDrawerController.h"

// An invisible strip along the drawer's edge of the parent window that notices a
// suitable drag arriving there and opens the drawer. It never accepts the drop itself.
@interface MVKDrawerDragSensor : NSView
@property (weak) MVKDrawerController *controller;
@end

@implementation MVKDrawerDragSensor
- (NSView *)hitTest:(NSPoint)point { return nil; }                 // mouse events pass through
- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender {
    [self.controller open];
    return NSDragOperationNone;
}
@end

@implementation MVKDrawerController {
    NSWindow *_window;
    NSString *_openKey, *_widthKey;
    BOOL _resizeCheckPending;
    BOOL _closingTooNarrow;             // dragged below minimumWidth; restore the last good width once closed
    BOOL _windowClosing;                // the drawer goes away with its window; that is not the user closing it
    BOOL _closedForMinimize;            // closed while the window is in the Dock; slides open again afterwards
    MVKDrawerDragSensor *_sensor;
    __weak NSMenuItem *_menuItem;
    BOOL _windowMinimumRaised;
    NSSize _windowMinimum;          // the window's own contentMinSize, while raised
    CGFloat _heightDifference;      // window frame height less the drawer content's height
}

- (instancetype)initWithName:(NSString *)name contentView:(NSView *)contentView
                parentWindow:(NSWindow *)window preferredEdge:(NSRectEdge)edge {
    self = [super init];
    if (!self) return nil;
    _name = [name copy];
    _window = window;
    _openKey = [NSString stringWithFormat:@"MVKDrawer %@ Open", name];
    _widthKey = [NSString stringWithFormat:@"MVKDrawer %@ Width", name];
    _defaultWidth = 240;
    _minimumWidth = 160;
    _maximumWidth = 420;
    _heightDifference = 71;         // measured again each time the drawer opens

    _drawer = [[NSDrawer alloc] initWithContentSize:NSMakeSize([self savedWidth], 300) preferredEdge:edge];
    [_drawer setParentWindow:window];
    [_drawer setContentView:contentView];
    [_drawer setLeadingOffset:16];          // shorter than the window at the top...
    [_drawer setTrailingOffset:16];         // ...and at the bottom
    [_drawer setDelegate:self];
    [self applyLimits];

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [contentView setPostsFrameChangedNotifications:YES];
    [center addObserver:self selector:@selector(contentFrameChanged:) name:NSViewFrameDidChangeNotification object:contentView];
    [center addObserver:self selector:@selector(parentWindowWillClose:) name:NSWindowWillCloseNotification object:window];
    [center addObserver:self selector:@selector(parentWindowWillMiniaturize:) name:NSWindowWillMiniaturizeNotification object:window];
    [center addObserver:self selector:@selector(parentWindowDidDeminiaturize:) name:NSWindowDidDeminiaturizeNotification object:window];

    if ([[NSUserDefaults standardUserDefaults] boolForKey:_openKey]) {
        if ([window isVisible]) {
            [_drawer open];
        } else {
            // A drawer can only open on a visible window: wait until the window is shown.
            [center addObserver:self selector:@selector(parentWindowUpdated:) name:NSWindowDidUpdateNotification object:window];
            [center addObserver:self selector:@selector(parentWindowUpdated:) name:NSWindowDidBecomeMainNotification object:window];
        }
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)parentWindowUpdated:(NSNotification *)notification {
    if (![_window isVisible]) return;
    [[NSNotificationCenter defaultCenter] removeObserver:self name:NSWindowDidUpdateNotification object:_window];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:NSWindowDidBecomeMainNotification object:_window];
    if (![self isOpen]) [_drawer open];
}

- (void)applyLimits {
    [_drawer setMinContentSize:NSMakeSize(60, 100)];            // the user may drag below minimumWidth: that closes it
    [_drawer setMaxContentSize:NSMakeSize(_maximumWidth, 10000)];
}

- (void)setMinimumWidth:(CGFloat)width { _minimumWidth = width; [self applyLimits]; }
- (void)setMaximumWidth:(CGFloat)width { _maximumWidth = width; [self applyLimits]; }

- (void)setDefaultWidth:(CGFloat)width {
    _defaultWidth = width;
    if (![[NSUserDefaults standardUserDefaults] objectForKey:_widthKey]) {      // the user has not chosen a width
        [_drawer setContentSize:NSMakeSize(width, [_drawer contentSize].height)];
    }
}

// The window must stay tall enough for the drawer's contents while the drawer is open.
- (void)setMinimumHeight:(CGFloat)height {
    _minimumHeight = height;
    if ([self isOpen]) [self raiseWindowMinimum];
}

- (void)raiseWindowMinimum {
    if (_minimumHeight <= 0) return;
    if (!_windowMinimumRaised) {
        _windowMinimum = [_window contentMinSize];
        _windowMinimumRaised = YES;
    }
    NSRect frame = [_window frame];
    CGFloat contentHeight = [_window contentRectForFrameRect:frame].size.height;
    CGFloat needed = _minimumHeight + _heightDifference - (frame.size.height - contentHeight);
    NSSize minimum = _windowMinimum;
    if (minimum.height < needed) minimum.height = needed;
    [_window setContentMinSize:minimum];
    if (contentHeight < minimum.height && !([_window styleMask] & NSFullScreenWindowMask)) {
        CGFloat grow = minimum.height - contentHeight;          // grow downward; the title bar stays put
        frame.origin.y -= grow;
        frame.size.height += grow;
        NSRect visible = [[_window screen] visibleFrame];
        if (frame.origin.y < NSMinY(visible)) frame.origin.y = MIN(NSMinY(visible), NSMaxY(visible) - frame.size.height);
        [_window setFrame:frame display:YES animate:[_window isVisible]];
    }
}

- (void)restoreWindowMinimum {
    if (!_windowMinimumRaised) return;
    _windowMinimumRaised = NO;
    [_window setContentMinSize:_windowMinimum];
}

- (void)drawerWillOpen:(NSNotification *)notification {
    [self raiseWindowMinimum];
}

- (BOOL)isOpen {
    NSInteger state = [_drawer state];
    return state == NSDrawerOpenState || state == NSDrawerOpeningState;
}

- (IBAction)toggle:(id)sender {
    if ([self isOpen]) [self close]; else [self open];
}

- (void)open {
    [_drawer open];             // preferred edge, or the opposite one when there is no room
}

- (void)close {
    [_drawer close];
}

#pragma mark - Menu item

- (NSMenuItem *)menuItem {
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:[@"Show " stringByAppendingString:_name]
                                                  action:@selector(toggle:) keyEquivalent:@""];
    [item setTarget:self];
    _menuItem = item;
    return item;
}

- (void)updateTitleOfMenuItem:(NSMenuItem *)item {
    [item setTitle:[([self isOpen] ? @"Hide " : @"Show ") stringByAppendingString:_name]];
}

- (BOOL)validateMenuItem:(NSMenuItem *)item {
    if ([item action] == @selector(toggle:)) [self updateTitleOfMenuItem:item];
    return [_window isVisible] || [_window isMiniaturized];
}

#pragma mark - Remembering state and width

- (void)drawerDidOpen:(NSNotification *)notification {
    _windowClosing = NO;
    _heightDifference = [_window frame].size.height - [[_drawer contentView] frame].size.height;
    [self raiseWindowMinimum];
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:_openKey];
    if (_menuItem) [self updateTitleOfMenuItem:_menuItem];
}

- (void)parentWindowWillClose:(NSNotification *)notification {
    _windowClosing = YES;
}

// Minimizing closes the drawer; when the window comes back out of the Dock the drawer
// slides open again. (Left open, it would simply pop back into place with the window.)
- (void)parentWindowWillMiniaturize:(NSNotification *)notification {
    if ([self isOpen]) {
        _closedForMinimize = YES;
        [_drawer close];
    }
}

- (void)parentWindowDidDeminiaturize:(NSNotification *)notification {
    if (!_closedForMinimize) return;
    // Opening has to wait until the window has settled back on screen.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        _closedForMinimize = NO;
        [_drawer open];
    });
}

- (void)drawerDidClose:(NSNotification *)notification {
    [self restoreWindowMinimum];
    if (!_windowClosing && !_closedForMinimize) [[NSUserDefaults standardUserDefaults] setBool:NO forKey:_openKey];
    if (_closingTooNarrow) {
        _closingTooNarrow = NO;
        [_drawer setContentSize:NSMakeSize([self savedWidth], [_drawer contentSize].height)];
    }
    if (_menuItem) [self updateTitleOfMenuItem:_menuItem];
}

- (CGFloat)savedWidth {
    CGFloat width = [[NSUserDefaults standardUserDefaults] doubleForKey:_widthKey];
    return (width < _minimumWidth) ? _defaultWidth : width;
}

// The drawer's width changes while the user drags its outer edge. The result is
// judged once the drag is over (the default run loop mode does not run during it):
// a usable width is remembered, and a drawer left too narrow to use is closed.
- (void)contentFrameChanged:(NSNotification *)notification {
    if (_resizeCheckPending) return;
    _resizeCheckPending = YES;
    [self performSelector:@selector(resizeEnded) withObject:nil afterDelay:0 inModes:@[NSDefaultRunLoopMode]];
}

- (void)resizeEnded {
    _resizeCheckPending = NO;
    if ([_drawer state] != NSDrawerOpenState) return;
    CGFloat width = [_drawer contentSize].width;
    if (width >= _minimumWidth) {
        [[NSUserDefaults standardUserDefaults] setDouble:width forKey:_widthKey];
    } else {
        _closingTooNarrow = YES;
        [_drawer close];
    }
}

#pragma mark - Opening for a drag

- (void)openWhenDraggingTypes:(NSArray *)pasteboardTypes {
    if (!_sensor) {
        // The strip goes beside the content view, not inside it: the content view may be
        // a split view or a scroll view, which would treat a subview as part of its layout.
        NSView *content = [_window contentView];
        NSRect strip = [content frame];
        BOOL right = ([_drawer preferredEdge] == NSMaxXEdge);
        if (right) strip.origin.x = NSMaxX(strip) - 24;
        strip.size.width = 24;
        _sensor = [[MVKDrawerDragSensor alloc] initWithFrame:strip];
        [_sensor setAutoresizingMask:NSViewHeightSizable | (right ? NSViewMinXMargin : NSViewMaxXMargin)];
        [_sensor setController:self];
        [[content superview] addSubview:_sensor positioned:NSWindowAbove relativeTo:content];
    }
    [_sensor registerForDraggedTypes:pasteboardTypes];
}

@end
