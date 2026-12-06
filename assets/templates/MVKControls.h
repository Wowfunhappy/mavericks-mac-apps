//
//  MVKControls.h
//  Standard OS X 10.9 controls created in code with the bezel style, control
//  size and font that Interface Builder would have given them.
//
//  Every function returns a view with translatesAutoresizingMaskIntoConstraints
//  turned off, ready for Auto Layout. Controls size themselves from their
//  content; do not set their heights.
//

#import <Cocoa/Cocoa.h>

// ---- Text ----------------------------------------------------------------
NSTextField *MVKLabel(NSString *text);             // static text, system font 13
NSTextField *MVKSmallLabel(NSString *text);        // static text, small system font 11
NSTextField *MVKHeadingLabel(NSString *text);      // emphasized small system font, for a group of settings
NSTextField *MVKWrappingLabel(NSString *text, CGFloat width);  // static text that wraps to several lines
NSTextField *MVKTextField(NSString *value);        // editable field
NSSearchField *MVKSearchField(NSString *placeholder);

// ---- Buttons (window body) ----------------------------------------------
NSButton *MVKPushButton(NSString *title, id target, SEL action);     // text only; verb, title-style
NSButton *MVKDefaultButton(NSString *title, id target, SEL action);  // pulsing blue; Return presses it. Must be the safe choice.
NSButton *MVKCancelButton(id target, SEL action);                    // "Cancel"; Esc presses it
NSButton *MVKCheckbox(NSString *title, id target, SEL action);       // sentence-style title
NSButton *MVKRadioButton(NSString *title, id target, SEL action);    // same superview + same action = one group
NSButton *MVKHelpButton(id target, SEL action);                      // the round "?" button
NSButton *MVKGradientButton(NSString *systemImageName, id target, SEL action);  // e.g. NSImageNameAddTemplate, under a list
NSButton *MVKDisclosureTriangle(id target, SEL action);

// ---- Menus in windows -----------------------------------------------------
NSPopUpButton *MVKPopUp(NSArray *titles, id target, SEL action);     // nouns/adjectives, title-style, up to about 12
NSPopUpButton *MVKActionMenuButton(NSMenu *menu);                    // gear pull-down, for under a list

// ---- Toolbar (window frame) only ------------------------------------------
// A toolbar uses ONE of two styles for all of its items:
//
//   Toolbar controls: bezeled buttons and segments holding a small black template image or a word
//   (MVKToolbarButton, MVKToolbarTextButton, MVKToolbarSegments, wrapped with MVKToolbarItem).
//   The image must be a template image, 19 x 19 points or smaller: an NSImageName...Template
//   system image or one made with MVKTemplateImage. Never a full-color image.
//
//   Freestanding icons: a full-color 32 x 32 picture with its label underneath and no bezel
//   (MVKToolbarIconItem). NSImageNameInfo, NSImageNameColorPanel and the other full-color
//   system images belong here.
//
// A search field may accompany either style.
NSToolbarItem *MVKToolbarIconItem(NSString *identifier, NSString *label, NSString *helpTag,
                                  NSImage *colorImage, id target, SEL action);

// A template image drawn in code: draw in black inside `bounds` (origin at the bottom left).
// The system colors, dims and highlights it to suit the control it sits in.
//     NSImage *info = MVKTemplateImage(NSMakeSize(16, 16), ^(NSRect bounds) { ... });
NSImage *MVKTemplateImage(NSSize size, void (^draw)(NSRect bounds));
NSButton *MVKToolbarButton(NSImage *templateImage, id target, SEL action);
NSButton *MVKToolbarTextButton(NSString *title, id target, SEL action);   // text instead of an icon; never both
NSSegmentedControl *MVKToolbarSegments(NSArray *imagesOrTitles, id target, SEL action);
NSToolbarItem *MVKToolbarItem(NSString *identifier, NSString *label, NSString *helpTag, NSView *control);

// ---- Alerts ---------------------------------------------------------------
// An alert for an action that destroys data and cannot be undone ("Delete", "Erase", "Replace").
// It looks and behaves like the system's own: caution icon, Cancel as the default button
// (Return, Enter, Esc and Command-period all cancel), and the destructive button at the right,
// which must be clicked on purpose. Show it with -beginSheetModalForWindow:completionHandler:
// or -runModal; the result is NSAlertFirstButtonReturn when the user chose the destructive button.
NSAlert *MVKDestructiveAlert(NSString *message, NSString *informativeText, NSString *destructiveButtonTitle);

// ---- Containers -----------------------------------------------------------
NSScrollView *MVKScrollViewWrapping(NSView *documentView);           // overlay scrollers, bezel border
NSBox *MVKSeparatorLine(void);                                        // horizontal separator between groups

// ---- Small-size variants (panels, tight drawers) ---------------------------
// Switches a control and its font to the small size. Use for every control in the window, or none.
void MVKMakeSmall(NSControl *control);
