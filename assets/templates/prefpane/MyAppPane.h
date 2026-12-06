//
//  MyAppPane.h
//  The preference pane: the whole user interface of something that works in
//  the background. It appears in System Preferences under "Other".
//
//  System Preferences loads every pane into one process, and Objective-C class
//  names are shared across all of them. Give every class in the pane a name
//  that begins with the product's own name (MyAppPane, MyAppRowView), never a
//  generic one (Pane, AppDelegate, Controller).
//

#import <PreferencePanes/PreferencePanes.h>

@interface MyAppPane : NSPreferencePane
@end
