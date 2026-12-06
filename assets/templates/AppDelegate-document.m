//
//  AppDelegate-document.m
//  Application delegate for a DOCUMENT-BASED app. Copy it into the project as
//  AppDelegate.m (with AppDelegate.h and Document.m). It only installs the menu
//  bar: NSDocumentController creates, opens and restores the document windows.
//

#import "AppDelegate.h"
#import "MVKMainMenu.h"

@implementation AppDelegate

- (void)applicationWillFinishLaunching:(NSNotification *)notification {
    // The menu bar must exist before the app finishes launching.
    // Add the options that match the app; see MVKMainMenu.h.
    [MVKMainMenu installWithOptions:MVKMenuDocumentBased | MVKMenuFind | MVKMenuReplace];

    [[NSUserDefaults standardUserDefaults] registerDefaults:@{ /* @"SomeSetting": @YES */ }];
}

// Implement this to get "Preferences..." (Command-comma) in the app menu.
// See MVKPreferencesWindowController.h for the window itself.
// - (void)showPreferences:(id)sender { ... }

@end
