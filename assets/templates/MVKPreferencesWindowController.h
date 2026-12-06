//
//  MVKPreferencesWindowController.h
//  A standard OS X 10.9 preferences window built in code: a toolbar of pane
//  icons, the window titled with the current pane, a fixed size per pane with an
//  animated change between them, no minimize or zoom, position and last pane remembered.
//
//  Keep one instance for the life of the app (an instance variable of the app
//  delegate) and show it from -showPreferences:.
//
//      _preferences = [[MVKPreferencesWindowController alloc] init];
//      [_preferences addPaneWithIdentifier:@"general" title:@"General"
//                                    image:[NSImage imageNamed:NSImageNamePreferencesGeneral] view:generalView];
//      [_preferences addPaneWithIdentifier:@"advanced" title:@"Advanced"
//                                    image:[NSImage imageNamed:NSImageNameAdvanced] view:advancedView];
//      ...
//      - (void)showPreferences:(id)sender { [_preferences showWindow:sender]; }
//
//  Controls in a pane act at once and store their values in NSUserDefaults.
//  A preferences window has no OK, Cancel or Apply button.
//

#import <Cocoa/Cocoa.h>

@interface MVKPreferencesWindowController : NSWindowController <NSToolbarDelegate>

// Add panes in toolbar order, before the window is first shown. `title` is a
// title-style noun; it labels the toolbar item and titles the window. `view` is
// shown at the size it has when added (use -fittingSize for an Auto Layout view).
// With a single pane there is no toolbar and the window is titled "AppName Preferences".
- (void)addPaneWithIdentifier:(NSString *)identifier
                        title:(NSString *)title
                        image:(NSImage *)image
                         view:(NSView *)view;

- (void)selectPaneWithIdentifier:(NSString *)identifier;
@property (readonly) NSString *selectedPaneIdentifier;

@end
