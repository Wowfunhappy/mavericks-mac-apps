//
//  MyAppAgent.m
//  The background agent: the part that does the work. It has no window, no menu
//  bar and no Dock icon (LSBackgroundOnly in its Info.plist), and launchd starts
//  and stops it; see MyAppPane.m. Everything the user can change about it is in
//  the preference pane.
//
//  When it needs the user's attention it posts a notification (NSUserNotification).
//  It never opens a window of its own; if something has to be decided, the
//  notification says so and sends the user to the pane in System Preferences.
//

#import <Cocoa/Cocoa.h>
#import "MyAppShared.h"

@interface MyAppAgent : NSObject <NSApplicationDelegate>
@end

@implementation MyAppAgent {
    NSTimer *_timer;
}

static void MyAppSettingsChanged(CFNotificationCenterRef center, void *observer, CFStringRef name,
                                 const void *object, CFDictionaryRef userInfo) {
    [(__bridge MyAppAgent *)observer readSettings];
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), (__bridge const void *)self,
                                    MyAppSettingsChanged, MyAppSettingsChangedName, NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
    [self readSettings];
}

// Called at launch and whenever the pane changes a setting.
- (void)readSettings {
    NSTimeInterval interval = [MyAppSetting(@"CheckInterval") doubleValue];
    [_timer invalidate];
    if (interval <= 0) {                // nothing to do: the pane removes the launchd job; leave quietly
        [NSApp terminate:nil];
        return;
    }
    if (interval < 60) interval = 60;
    _timer = [NSTimer scheduledTimerWithTimeInterval:interval target:self selector:@selector(doWork:) userInfo:nil repeats:YES];
    NSLog(@"MyApp agent: checking every %.0f seconds", interval);
}

// Replace with the agent's real job.
- (void)doWork:(NSTimer *)timer {
    NSLog(@"MyApp agent: working");
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *application = [NSApplication sharedApplication];
        MyAppAgent *agent = [[MyAppAgent alloc] init];
        [application setDelegate:agent];
        [application run];
    }
    return 0;
}
