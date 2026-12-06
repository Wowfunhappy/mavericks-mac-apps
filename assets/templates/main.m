//
//  main.m
//  Entry point for an app with no nib file.
//

#import <Cocoa/Cocoa.h>
#import "AppDelegate.h"

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *application = [NSApplication sharedApplication];
        AppDelegate *delegate = [[AppDelegate alloc] init];   // NSApplication does not retain its delegate;
        [application setDelegate:delegate];                   // this local keeps it alive for the life of -run
        [application run];
    }
    return 0;
}
