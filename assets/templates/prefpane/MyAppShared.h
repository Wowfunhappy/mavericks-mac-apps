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

// Stores the value and tells the agent to read its settings again.
static inline void MyAppSetSetting(NSString *key, id value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, MyAppSettingsDomain);
    CFPreferencesAppSynchronize(MyAppSettingsDomain);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), MyAppSettingsChangedName, NULL, NULL, true);
}
