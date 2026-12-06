//
//  MVKControls.m
//  See MVKControls.h. Written for the 10.9 SDK (old constant names).
//

#import "MVKControls.h"

static NSFont *MVKSystemFont(void) {
    return [NSFont systemFontOfSize:[NSFont systemFontSize]];             // Lucida Grande 13 on 10.9
}

static NSFont *MVKSmallSystemFont(void) {
    return [NSFont systemFontOfSize:[NSFont smallSystemFontSize]];        // Lucida Grande 11
}

static void MVKPrepare(NSView *view) {
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
}

#pragma mark - Text

static NSTextField *MVKStaticText(NSString *text, NSFont *font) {
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    [field setStringValue:(text ? text : @"")];
    [field setBezeled:NO];
    [field setDrawsBackground:NO];
    [field setEditable:NO];
    [field setSelectable:NO];
    [field setFont:font];
    [[field cell] setLineBreakMode:NSLineBreakByTruncatingTail];
    MVKPrepare(field);
    return field;
}

NSTextField *MVKLabel(NSString *text) {
    return MVKStaticText(text, MVKSystemFont());
}

NSTextField *MVKSmallLabel(NSString *text) {
    return MVKStaticText(text, MVKSmallSystemFont());
}

NSTextField *MVKHeadingLabel(NSString *text) {
    return MVKStaticText(text, [NSFont boldSystemFontOfSize:[NSFont smallSystemFontSize]]);
}

NSTextField *MVKWrappingLabel(NSString *text, CGFloat width) {
    NSTextField *field = MVKStaticText(text, MVKSmallSystemFont());
    [[field cell] setWraps:YES];
    [[field cell] setLineBreakMode:NSLineBreakByWordWrapping];
    [field setPreferredMaxLayoutWidth:width];
    [field setSelectable:YES];          // explanatory and error text is worth being able to copy
    return field;
}

NSTextField *MVKTextField(NSString *value) {
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    [field setStringValue:(value ? value : @"")];
    [field setFont:MVKSystemFont()];
    [[field cell] setScrollable:YES];
    [[field cell] setWraps:NO];
    MVKPrepare(field);
    return field;
}

NSSearchField *MVKSearchField(NSString *placeholder) {
    NSSearchField *field = [[NSSearchField alloc] initWithFrame:NSMakeRect(0, 0, 180, 22)];
    [field setFont:MVKSystemFont()];
    if (placeholder) [[field cell] setPlaceholderString:placeholder];
    MVKPrepare(field);
    return field;
}

#pragma mark - Buttons

static NSButton *MVKButton(NSString *title, id target, SEL action) {
    NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect];
    [button setTitle:(title ? title : @"")];
    [button setFont:MVKSystemFont()];
    [button setTarget:target];
    [button setAction:action];
    MVKPrepare(button);
    return button;
}

NSButton *MVKPushButton(NSString *title, id target, SEL action) {
    NSButton *button = MVKButton(title, target, action);
    [button setButtonType:NSMomentaryPushInButton];
    [button setBezelStyle:NSRoundedBezelStyle];
    return button;
}

NSButton *MVKDefaultButton(NSString *title, id target, SEL action) {
    NSButton *button = MVKPushButton(title, target, action);
    [button setKeyEquivalent:@"\r"];
    return button;
}

NSButton *MVKCancelButton(id target, SEL action) {
    NSButton *button = MVKPushButton(@"Cancel", target, action);
    [button setKeyEquivalent:@"\033"];      // Esc; AppKit then lets Command-period press it too
    return button;
}

NSButton *MVKCheckbox(NSString *title, id target, SEL action) {
    NSButton *button = MVKButton(title, target, action);
    [button setButtonType:NSSwitchButton];
    return button;
}

NSButton *MVKRadioButton(NSString *title, id target, SEL action) {
    NSButton *button = MVKButton(title, target, action);
    [button setButtonType:NSRadioButton];
    return button;
}

NSButton *MVKHelpButton(id target, SEL action) {
    NSButton *button = MVKButton(@"", target, action);
    [button setButtonType:NSMomentaryPushInButton];
    [button setBezelStyle:NSHelpButtonBezelStyle];
    return button;
}

NSButton *MVKGradientButton(NSString *systemImageName, id target, SEL action) {
    NSButton *button = MVKButton(@"", target, action);
    [button setButtonType:NSMomentaryPushInButton];
    [button setBezelStyle:NSSmallSquareBezelStyle];
    [button setImage:[NSImage imageNamed:systemImageName]];
    [button setImagePosition:NSImageOnly];
    // The small-square bezel has no height of its own; 24 x 23 matches the buttons under system lists.
    [button addConstraint:[NSLayoutConstraint constraintWithItem:button attribute:NSLayoutAttributeWidth
                                                       relatedBy:NSLayoutRelationGreaterThanOrEqual toItem:nil
                                                       attribute:NSLayoutAttributeNotAnAttribute multiplier:1 constant:24]];
    [button addConstraint:[NSLayoutConstraint constraintWithItem:button attribute:NSLayoutAttributeHeight
                                                       relatedBy:NSLayoutRelationEqual toItem:nil
                                                       attribute:NSLayoutAttributeNotAnAttribute multiplier:1 constant:23]];
    return button;
}

NSButton *MVKDisclosureTriangle(id target, SEL action) {
    NSButton *button = MVKButton(@"", target, action);
    [button setBezelStyle:NSDisclosureBezelStyle];
    [button setButtonType:NSPushOnPushOffButton];
    return button;
}

#pragma mark - Menus in windows

NSPopUpButton *MVKPopUp(NSArray *titles, id target, SEL action) {
    NSPopUpButton *popUp = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    [popUp setFont:MVKSystemFont()];
    if (titles) [popUp addItemsWithTitles:titles];
    [popUp setTarget:target];
    [popUp setAction:action];
    MVKPrepare(popUp);
    return popUp;
}

NSPopUpButton *MVKActionMenuButton(NSMenu *menu) {
    // A pull-down shows its first item as the button face, so put the gear there.
    NSPopUpButton *popUp = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:YES];
    [popUp setBezelStyle:NSSmallSquareBezelStyle];
    [[popUp cell] setArrowPosition:NSPopUpArrowAtBottom];
    NSMenu *copy = [menu copy];
    NSMenuItem *face = [[NSMenuItem alloc] initWithTitle:@"" action:NULL keyEquivalent:@""];
    [face setImage:[NSImage imageNamed:NSImageNameActionTemplate]];
    [copy insertItem:face atIndex:0];
    [popUp setMenu:copy];
    [[popUp cell] accessibilitySetOverrideValue:@"Actions" forAttribute:NSAccessibilityDescriptionAttribute];
    MVKPrepare(popUp);
    return popUp;
}

#pragma mark - Toolbar only

// An image inside a toolbar control is at most 19 x 19 points; a larger one is clipped by the bezel.
static NSImage *MVKFitToolbarImage(NSImage *image) {
    NSSize size = [image size];
    CGFloat longest = MAX(size.width, size.height);
    if (longest <= 19) return image;
    NSImage *fitted = [image copy];
    [fitted setSize:NSMakeSize(round(size.width * 19 / longest), round(size.height * 19 / longest))];
    return fitted;
}

NSButton *MVKToolbarButton(NSImage *templateImage, id target, SEL action) {
    templateImage = MVKFitToolbarImage(templateImage);
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 40, 25)];
    [button setButtonType:NSMomentaryPushInButton];
    [button setBezelStyle:NSTexturedRoundedBezelStyle];
    [button setTitle:@""];
    [button setImage:templateImage];
    [button setImagePosition:NSImageOnly];
    [button setTarget:target];
    [button setAction:action];
    return button;      // toolbar item views are placed by the toolbar, not by Auto Layout
}

NSButton *MVKToolbarTextButton(NSString *title, id target, SEL action) {
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 60, 25)];
    [button setButtonType:NSMomentaryPushInButton];
    [button setBezelStyle:NSTexturedRoundedBezelStyle];
    [button setFont:MVKSystemFont()];
    [button setTitle:title];
    [button setTarget:target];
    [button setAction:action];
    [button sizeToFit];
    NSRect frame = [button frame];
    frame.size.width = MAX(40, ceil(frame.size.width) + 12);
    frame.size.height = 25;
    [button setFrame:frame];
    return button;
}

NSSegmentedControl *MVKToolbarSegments(NSArray *imagesOrTitles, id target, SEL action) {
    NSSegmentedControl *control = [[NSSegmentedControl alloc] initWithFrame:NSZeroRect];
    [control setSegmentStyle:NSSegmentStyleTexturedRounded];
    [control setSegmentCount:(NSInteger)[imagesOrTitles count]];
    for (NSUInteger i = 0; i < [imagesOrTitles count]; i++) {
        id entry = [imagesOrTitles objectAtIndex:i];
        if ([entry isKindOfClass:[NSImage class]]) [control setImage:MVKFitToolbarImage(entry) forSegment:(NSInteger)i];
        else [control setLabel:entry forSegment:(NSInteger)i];
        [control setWidth:36 forSegment:(NSInteger)i];      // equal widths
    }
    [control setTarget:target];
    [control setAction:action];
    [control sizeToFit];
    return control;
}

NSToolbarItem *MVKToolbarIconItem(NSString *identifier, NSString *label, NSString *helpTag,
                                  NSImage *colorImage, id target, SEL action) {
    NSToolbarItem *item = [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
    [item setLabel:label];
    [item setPaletteLabel:label];
    [item setToolTip:helpTag];
    if ([colorImage size].width > 32 || [colorImage size].height > 32) {
        colorImage = [colorImage copy];
        [colorImage setSize:NSMakeSize(32, 32)];
    }
    [item setImage:colorImage];             // drawn at 32 x 32 with no bezel
    [item setTarget:target];
    [item setAction:action];
    return item;
}

NSImage *MVKTemplateImage(NSSize size, void (^draw)(NSRect bounds)) {
    NSImage *image = [NSImage imageWithSize:size flipped:NO drawingHandler:^BOOL(NSRect rect) {
        [[NSColor blackColor] set];
        draw(rect);
        return YES;
    }];
    [image setTemplate:YES];
    return image;
}

NSToolbarItem *MVKToolbarItem(NSString *identifier, NSString *label, NSString *helpTag, NSView *control) {
    NSToolbarItem *item = [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
    [item setLabel:label];                  // title-style; shown under the control
    [item setPaletteLabel:label];
    [item setToolTip:helpTag];              // a few words starting with a verb
    [item setView:control];
    NSSize size = [control frame].size;
    [item setMinSize:size];
    [item setMaxSize:size];
    return item;
}

#pragma mark - Alerts

NSAlert *MVKDestructiveAlert(NSString *message, NSString *informativeText, NSString *destructiveButtonTitle) {
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setAlertStyle:NSCriticalAlertStyle];
    [alert setMessageText:message];
    [alert setInformativeText:(informativeText ? informativeText : @"")];
    NSButton *destructive = [alert addButtonWithTitle:destructiveButtonTitle];     // rightmost
    NSButton *cancel = [alert addButtonWithTitle:@"Cancel"];
    [destructive setKeyEquivalent:@""];
    [cancel setKeyEquivalent:@"\r"];                // the default button
    // A button has one key equivalent, so a second, invisible button gives Cancel its Esc key
    // (which Command-period follows).
    NSButton *escape = [[NSButton alloc] initWithFrame:NSZeroRect];
    [escape setKeyEquivalent:@"\033"];
    [escape setTarget:cancel];
    [escape setAction:@selector(performClick:)];
    [[[alert window] contentView] addSubview:escape];
    return alert;
}

#pragma mark - Containers

NSScrollView *MVKScrollViewWrapping(NSView *documentView) {
    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 200, 200)];
    [scroll setHasVerticalScroller:YES];
    [scroll setAutohidesScrollers:YES];
    [scroll setBorderType:NSBezelBorder];
    [scroll setDocumentView:documentView];
    MVKPrepare(scroll);
    return scroll;
}

NSBox *MVKSeparatorLine(void) {
    NSBox *box = [[NSBox alloc] initWithFrame:NSMakeRect(0, 0, 100, 1)];
    [box setBoxType:NSBoxSeparator];
    [box setTitlePosition:NSNoTitle];       // an NSBox carries the title "Title", which VoiceOver would read
    [box setTitle:@""];
    MVKPrepare(box);
    return box;
}

#pragma mark - Small size

void MVKMakeSmall(NSControl *control) {
    BOOL bold = ([[NSFontManager sharedFontManager] traitsOfFont:[control font]] & NSBoldFontMask) != 0;
    [[control cell] setControlSize:NSSmallControlSize];
    [control setFont:bold ? [NSFont boldSystemFontOfSize:[NSFont smallSystemFontSize]] : MVKSmallSystemFont()];
}
