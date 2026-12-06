//
//  MyAppPane.m
//  See MyAppPane.h. The pane is built in code: -loadMainView replaces the nib.
//
//  The pane shows the settings; each one takes effect at once (a pane has no OK,
//  Apply or Save button). Its controls are settings only; whether the agent runs
//  follows from them. The agent runs exactly when the settings give it something
//  to do: after every change the pane works that out (-settingsNeedAgent) and
//  installs or removes the launchd job in ~/Library/LaunchAgents to match.
//

#import "MyAppPane.h"
#import "MyAppShared.h"
#import "MVKControls.h"

@implementation MyAppPane {
    NSPopUpButton *_intervalPopUp;      // an example setting; replace with your own
}

#pragma mark - The view

// Every pane is 668 points wide. System Preferences sizes its window to the
// height of this view, so make it as tall as the content needs and no taller.
- (NSView *)loadMainView {
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 668, 200)];

    NSTextField *intervalLabel = MVKLabel(@"Check for changes:");
    [intervalLabel setAlignment:NSRightTextAlignment];
    _intervalPopUp = MVKPopUp(@[ @"Never", @"Every Minute", @"Every 5 Minutes", @"Every Hour" ], self, @selector(intervalChanged:));

    for (NSView *subview in @[ intervalLabel, _intervalPopUp ]) [view addSubview:subview];
    NSDictionary *views = @{ @"intervalLabel": intervalLabel, @"interval": _intervalPopUp };
    NSArray *formats = @[ @"H:|-(60)-[intervalLabel(160)]-[interval]-(>=20)-|",
                          @"V:|-[interval]-(>=20)-|" ];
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
    [self setInitialKeyView:_intervalPopUp];
    return view;
}

// Called each time the user opens the pane: show the stored settings.
- (void)willSelect {
    NSInteger interval = [MyAppSetting(@"CheckInterval") integerValue];
    [_intervalPopUp selectItemAtIndex:(interval >= 3600) ? 3 : (interval >= 300) ? 2 : (interval >= 60) ? 1 : 0];
    [self updateAgent];
    MyAppRemoveSettingsFileIfEmpty();
}

#pragma mark - Actions (each takes effect at once)

- (void)intervalChanged:(id)sender {
    NSInteger seconds[] = { 0, 60, 300, 3600 };
    NSInteger chosen = seconds[[_intervalPopUp indexOfSelectedItem]];
    MyAppSetSetting(@"CheckInterval", chosen ? @(chosen) : nil);       // the "nothing" choice is stored as no value at all
    [self updateAgent];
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

// Whether the settings as they stand give the agent anything to do. Call -updateAgent
// after every change to a setting this depends on.
- (BOOL)settingsNeedAgent {
    return [MyAppSetting(@"CheckInterval") integerValue] > 0;
}

- (BOOL)isAgentInstalled {
    return [[NSFileManager defaultManager] fileExistsAtPath:[self launchAgentPath]];
}

// Makes the launchd job match the settings: present and pointing at this copy of the
// agent when there is work for it, absent when there is none.
- (void)updateAgent {
    if (![self settingsNeedAgent]) {
        [self removeAgent];
        return;
    }
    NSDictionary *job = [NSDictionary dictionaryWithContentsOfFile:[self launchAgentPath]];
    if (![[job objectForKey:@"ProgramArguments"] isEqual:@[ [self agentExecutablePath] ]]) [self installAgent];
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
- (void)installAgent {
    if ([self isAgentInstalled]) [self launchctl:@"unload"];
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
- (void)removeAgent {
    if (![self isAgentInstalled]) return;
    [self launchctl:@"unload"];
    [[NSFileManager defaultManager] removeItemAtPath:[self launchAgentPath] error:NULL];
}

@end
