//
//  MyAppShared.h
//  What the preference pane and the background agent have in common: where the
//  settings live and how the pane tells the agent that one of them changed.
//
//  Neither process may use NSUserDefaults for these settings. Inside System
//  Preferences, +standardUserDefaults is System Preferences' own domain, and
//  the agent has a bundle identifier of its own. Both read and write the one
//  domain named here instead.
//

#import <Foundation/Foundation.h>

#define MyAppSettingsDomain       CFSTR("com.example.MyApp")
#define MyAppSettingsChangedName  CFSTR("com.example.MyApp.settingsChanged")

// The launchd label of the agent, also the name of its file in ~/Library/LaunchAgents.
#define MyAppAgentLabel           @"com.example.MyApp.agent"

static inline id MyAppSetting(NSString *key) {
    CFPreferencesAppSynchronize(MyAppSettingsDomain);
    return CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key, MyAppSettingsDomain));
}

// With every setting removed, the system still keeps an empty settings file. This removes it,
// so that settings at rest leave nothing behind.
static inline void MyAppRemoveSettingsFileIfEmpty(void) {
    CFPreferencesAppSynchronize(MyAppSettingsDomain);
    CFArrayRef keys = CFPreferencesCopyKeyList(MyAppSettingsDomain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    CFIndex count = keys ? CFArrayGetCount(keys) : 0;
    if (keys) CFRelease(keys);
    if (count == 0) {
        NSString *file = [NSString stringWithFormat:@"%@/Library/Preferences/%@.plist", NSHomeDirectory(), (__bridge NSString *)MyAppSettingsDomain];
        [[NSFileManager defaultManager] removeItemAtPath:file error:NULL];
    }
}

// Stores the value and tells the agent to read its settings again. A nil value removes the setting;
// store a setting's "nothing" choice that way, so that settings at rest leave nothing stored.
static inline void MyAppSetSetting(NSString *key, id value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, MyAppSettingsDomain);
    CFPreferencesAppSynchronize(MyAppSettingsDomain);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), MyAppSettingsChangedName, NULL, NULL, true);
    // The system writes the settings file a few seconds after a change; look once it has.
    if (!value) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            MyAppRemoveSettingsFileIfEmpty();
        });
    }
}
