//
//  MyAppPane.m
//  See MyAppPane.h. The pane is built in code: -loadMainView replaces the nib.
//
//  The pane does two jobs: it shows the settings (each one takes effect at once;
//  a pane has no OK, Apply or Save button), and it turns the background agent on
//  and off. "On" means a launchd job in ~/Library/LaunchAgents, so the agent also
//  starts at every login; "off" removes the job.
//

#import "MyAppPane.h"
#import "MyAppShared.h"
#import "MVKControls.h"

@implementation MyAppPane {
    NSButton *_enableCheckbox;
    NSTextField *_statusLabel;
    NSPopUpButton *_intervalPopUp;      // an example setting; replace with your own
}

#pragma mark - The view

// Every pane is 668 points wide. System Preferences sizes its window to the
// height of this view, so make it as tall as the content needs and no taller.
- (NSView *)loadMainView {
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 668, 200)];

    _enableCheckbox = MVKCheckbox(@"Enable MyApp", self, @selector(enableChanged:));
    _statusLabel = MVKSmallLabel(@"");
    [_statusLabel setTextColor:[NSColor disabledControlTextColor]];
    NSBox *line = MVKSeparatorLine();
    NSTextField *intervalLabel = MVKLabel(@"Check every:");
    [intervalLabel setAlignment:NSRightTextAlignment];
    _intervalPopUp = MVKPopUp(@[ @"Minute", @"5 Minutes", @"Hour" ], self, @selector(intervalChanged:));

    for (NSView *subview in @[ _enableCheckbox, _statusLabel, line, intervalLabel, _intervalPopUp ]) [view addSubview:subview];
    NSDictionary *views = @{ @"enable": _enableCheckbox, @"status": _statusLabel, @"line": line,
                             @"intervalLabel": intervalLabel, @"interval": _intervalPopUp };
    NSArray *formats = @[ @"H:|-(60)-[enable]-(>=20)-|",
                          @"H:|-(78)-[status]-(>=20)-|",
                          @"H:|-[line]-|",
                          @"H:|-(60)-[intervalLabel(140)]-[interval]-(>=20)-|",
                          @"V:|-[enable]-(4)-[status]-(16)-[line]-(16)-[interval]-(>=20)-|" ];
    for (NSString *format in formats) {
        [view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:format options:0 metrics:nil views:views]];
    }
    [view addConstraint:[NSLayoutConstraint constraintWithItem:intervalLabel attribute:NSLayoutAttributeBaseline
                                                     relatedBy:NSLayoutRelationEqual toItem:_intervalPopUp
                                                     attribute:NSLayoutAttributeBaseline multiplier:1 constant:0]];
    NSRect frame = [view frame];
    frame.size.height = MAX(120, [view fittingSize].height);
    [view setFrame:frame];

    [self setMainView:view];
    [self setInitialKeyView:_enableCheckbox];
    return view;
}

// Called each time the user opens the pane: show the current state.
- (void)willSelect {
    NSInteger interval = [MyAppSetting(@"CheckInterval") integerValue];
    [_intervalPopUp selectItemAtIndex:(interval >= 3600) ? 2 : (interval >= 300) ? 1 : 0];
    [self showAgentState];
}

- (void)showAgentState {
    BOOL enabled = [self isAgentEnabled];
    [_enableCheckbox setState:enabled ? NSOnState : NSOffState];
    [_statusLabel setStringValue:enabled ? @"MyApp is running and starts when you log in." : @"MyApp is off."];
    [_intervalPopUp setEnabled:enabled];
}

#pragma mark - Actions (each takes effect at once)

- (void)enableChanged:(id)sender {
    if ([_enableCheckbox state] == NSOnState) [self enableAgent]; else [self disableAgent];
    [self showAgentState];
}

- (void)intervalChanged:(id)sender {
    NSInteger seconds[] = { 60, 300, 3600 };
    MyAppSetSetting(@"CheckInterval", @(seconds[[_intervalPopUp indexOfSelectedItem]]));
}

#pragma mark - The background agent

// The agent is a small background-only app inside the pane's bundle.
- (NSString *)agentExecutablePath {
    return [[[self bundle] bundlePath] stringByAppendingPathComponent:@"Contents/MacOS/MyApp Agent.app/Contents/MacOS/MyAppAgent"];
}

- (NSString *)launchAgentPath {
    NSString *folder = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/LaunchAgents"];
    return [folder stringByAppendingPathComponent:[MyAppAgentLabel stringByAppendingPathExtension:@"plist"]];
}

- (BOOL)isAgentEnabled {
    return [[NSFileManager defaultManager] fileExistsAtPath:[self launchAgentPath]];
}

- (void)launchctl:(NSString *)verb {
    NSTask *task = [[NSTask alloc] init];
    [task setLaunchPath:@"/bin/launchctl"];
    [task setArguments:@[ verb, [self launchAgentPath] ]];
    [task setStandardOutput:[NSFileHandle fileHandleWithNullDevice]];
    [task setStandardError:[NSFileHandle fileHandleWithNullDevice]];
    [task launch];
    [task waitUntilExit];
}

// Writes the launchd job with the agent's real location (the pane may be installed
// for one user or for all) and loads it, which starts the agent now and at each login.
- (void)enableAgent {
    if ([self isAgentEnabled]) [self launchctl:@"unload"];
    NSDictionary *job = @{ @"Label": MyAppAgentLabel,
                           @"ProgramArguments": @[ [self agentExecutablePath] ],
                           @"RunAtLoad": @YES,
                           @"KeepAlive": @{ @"SuccessfulExit": @NO } };      // restart after a crash, not after a clean exit
    NSString *path = [self launchAgentPath];
    [[NSFileManager defaultManager] createDirectoryAtPath:[path stringByDeletingLastPathComponent]
                              withIntermediateDirectories:YES attributes:nil error:NULL];
    [job writeToFile:path atomically:YES];
    [self launchctl:@"load"];
}

// Unloading stops the agent (launchd sends it SIGTERM); removing the file keeps it from starting at login.
- (void)disableAgent {
    if (![self isAgentEnabled]) return;
    [self launchctl:@"unload"];
    [[NSFileManager defaultManager] removeItemAtPath:[self launchAgentPath] error:NULL];
}

@end
