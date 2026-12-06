//
//  AppDelegate.m
//  Application delegate for an app that is NOT document-based: one main window
//  titled with the app's name, changes saved as they happen, quits with its window.
//
//  For a document-based app use AppDelegate-document.m and Document.m instead.
//

#import "AppDelegate.h"
#import "MVKMainMenu.h"
#import "MVKControls.h"
// #import "MVKDrawerController.h"

@implementation AppDelegate {
    NSWindow *_window;      // strong reference: nothing else keeps the window alive
    // Keep every drawer, popover, toolbar delegate and data source here too.
}

- (void)applicationWillFinishLaunching:(NSNotification *)notification {
    // The menu bar must exist before the app finishes launching.
    // Pick the options that match the app; see MVKMainMenu.h.
    [MVKMainMenu installWithOptions:0];


    [[NSUserDefaults standardUserDefaults] registerDefaults:@{ /* @"SomeSetting": @YES */ }];
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    [self showMainWindow:nil];
}

- (void)showMainWindow:(id)sender {
    if (!_window) {
        _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 720, 460)
                                              styleMask:NSTitledWindowMask | NSClosableWindowMask |
                                                        NSMiniaturizableWindowMask | NSResizableWindowMask
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
        [_window setReleasedWhenClosed:NO];             // required under ARC
        [_window setTitle:MVKAppName()];                // an app window is titled with the app's name
        [_window setContentMinSize:NSMakeSize(480, 320)];
        [_window setDelegate:self];
        [_window center];                               // first launch: visually centered
        [_window setFrameAutosaveName:@"MainWindow"];   // afterwards: where the user left it

        NSView *content = [_window contentView];
        NSTextField *placeholder = MVKLabel(@"Replace this with the window's content.");
        [content addSubview:placeholder];
        NSDictionary *views = NSDictionaryOfVariableBindings(placeholder);
        [content addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-[placeholder]-(>=20)-|"
                                                                        options:0 metrics:nil views:views]];
        [content addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"V:|-[placeholder]-(>=20)-|"
                                                                        options:0 metrics:nil views:views]];
    }
    [_window makeKeyAndOrderFront:sender];

    // Example: a details drawer with its "Show Details" / "Hide Details" item in the View menu
    // (MVKDrawerController.h; keep _details as an instance variable).
    // if (!_details) {
    //     _details = [[MVKDrawerController alloc] initWithName:@"Details" contentView:detailsView
    //                                             parentWindow:_window preferredEdge:NSMaxXEdge];
    //     NSMenu *view = [MVKMainMenu viewMenu];
    //     [view insertItem:[_details menuItem] atIndex:0];
    //     if ([view numberOfItems] > 1) [view insertItem:[NSMenuItem separatorItem] atIndex:1];
    // }
}

// A single-window app with nothing to do in the background quits with its window.
// Return NO if the app keeps working without it (playing, downloading, monitoring),
// and then add a Window-menu item that calls -showMainWindow:.
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}

// Clicking the Dock icon must always produce a window.
- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)hasVisibleWindows {
    if (!hasVisibleWindows) [self showMainWindow:nil];
    return YES;
}

// Implement this to get "Preferences..." (Command-comma) in the app menu.
// See MVKPreferencesWindowController.h for the window itself.
// - (void)showPreferences:(id)sender { ... }

@end
