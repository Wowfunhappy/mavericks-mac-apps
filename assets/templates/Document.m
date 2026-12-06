//
//  Document.m
//  NSDocument subclass for a document-based app with no nib: one window per
//  document, Auto Save and Versions on. NSDocument supplies the naming of
//  untitled windows, proxy icon, title-bar menu, Save and close-confirmation
//  dialogs, Open Recent, Duplicate, Rename, Move To, Revert and quit behavior.
//
//  Info.plist must name this class in CFBundleDocumentTypes (see Info-document.plist).
//  The app delegate (AppDelegate-document.m) only installs the menu bar.
//

#import "Document.h"

@implementation Document {
    NSString   *_text;          // the model; replace with your own
    NSTextView *_textView;      // the view; created in -makeWindowControllers
}

+ (BOOL)autosavesInPlace {
    return YES;                 // Auto Save and Versions
}

- (id)init {
    self = [super init];
    if (self) _text = @"";
    return self;
}

// Replaces -windowNibName. Not called until the document needs a window, which
// when opening a file is AFTER -readFromData:ofType:error:.
- (void)makeWindowControllers {
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 620, 700)
                                                   styleMask:NSTitledWindowMask | NSClosableWindowMask |
                                                             NSMiniaturizableWindowMask | NSResizableWindowMask
                                                     backing:NSBackingStoreBuffered
                                                       defer:YES];
    [window setReleasedWhenClosed:NO];
    [window setContentMinSize:NSMakeSize(320, 240)];
    // Attach a toolbar here, before the window is placed, so that its height is counted:
    // one NSToolbar per window, all with the same identifier, this document as delegate,
    // and nil targets on its controls so that actions reach the front document.
    [self placeNewWindow:window];

    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:[[window contentView] bounds]];
    [scroll setHasVerticalScroller:YES];
    [scroll setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
    NSSize size = [scroll contentSize];
    _textView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, size.width, size.height)];
    [_textView setMinSize:NSMakeSize(0, 0)];
    [_textView setMaxSize:NSMakeSize(FLT_MAX, FLT_MAX)];
    [_textView setVerticallyResizable:YES];
    [_textView setHorizontallyResizable:NO];
    [_textView setAutoresizingMask:NSViewWidthSizable];
    [[_textView textContainer] setWidthTracksTextView:YES];
    [_textView setAllowsUndo:YES];          // typing then marks the document edited and Auto Save runs
    [_textView setRichText:NO];
    [_textView setFont:[NSFont userFixedPitchFontOfSize:0]];
    [_textView setUsesFindBar:YES];         // without this (or setUsesFindPanel:) Edit > Find stays dimmed
    [scroll setDocumentView:_textView];
    [window setContentView:scroll];

    NSWindowController *controller = [[NSWindowController alloc] initWithWindow:window];
    [controller setShouldCascadeWindows:NO];    // -placeNewWindow: has positioned the window
    [self addWindowController:controller];
    // -windowDidLoad and -windowControllerDidLoadNib: are not called for a window made in code.

    [self showModelInWindow];
}

// A new document window opens offset right and down from the frontmost document
// window. With none open it is horizontally centered with its top just under the
// menu bar, no taller than the screen allows. (NSWindowController cascades only
// windows it loads from a nib.)
- (void)placeNewWindow:(NSWindow *)window {
    NSWindow *front = nil;
    for (NSWindow *candidate in [NSApp orderedWindows]) {
        if ([candidate isVisible] && [[candidate windowController] document]) { front = candidate; break; }
    }
    if (front) {
        [window cascadeTopLeftFromPoint:[front cascadeTopLeftFromPoint:NSZeroPoint]];
        return;
    }
    NSRect visible = [[NSScreen mainScreen] visibleFrame];
    NSRect frame = [window frame];
    frame.size.height = MIN(frame.size.height, visible.size.height);
    frame.origin.x = NSMidX(visible) - frame.size.width / 2;
    frame.origin.y = NSMaxY(visible) - frame.size.height;
    [window setFrame:frame display:NO];
}

// Safe to call before the window exists and again after a Revert.
- (void)showModelInWindow {
    if (!_textView) return;
    [_textView setString:_text];
    [_textView setSelectedRange:NSMakeRange(0, 0)];     // insertion point at the top, where the view is scrolled
}

- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)outError {
    if (_textView) _text = [[_textView string] copy];
    return [_text dataUsingEncoding:NSUTF8StringEncoding];
}

- (BOOL)readFromData:(NSData *)data ofType:(NSString *)typeName error:(NSError **)outError {
    // Plain text carries no encoding label: UTF-8 first, then UTF-16 when it has a byte-order mark,
    // then Windows Latin 1, which accepts any bytes.
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text && [data length] >= 2) {
        const unsigned char *bytes = [data bytes];
        if ((bytes[0] == 0xFF && bytes[1] == 0xFE) || (bytes[0] == 0xFE && bytes[1] == 0xFF)) {
            text = [[NSString alloc] initWithData:data encoding:NSUTF16StringEncoding];
        }
    }
    if (!text) text = [[NSString alloc] initWithData:data encoding:NSWindowsCP1252StringEncoding];
    if (!text) {
        if (outError) *outError = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadCorruptFileError userInfo:nil];
        return NO;
    }
    _text = text;
    [self showModelInWindow];
    return YES;
}

// File > Print... sends -printDocument:, which calls this. The text is laid out again
// in a view as wide as the paper's printable area; printing the on-screen view would
// cut each line off at the window's width.
- (NSPrintOperation *)printOperationWithSettings:(NSDictionary *)settings error:(NSError **)outError {
    NSPrintInfo *info = [[self printInfo] copy];
    [[info dictionary] addEntriesFromDictionary:settings];
    [info setHorizontalPagination:NSFitPagination];
    [info setVerticalPagination:NSAutoPagination];
    [info setVerticallyCentered:NO];
    NSSize paper = [info paperSize];
    CGFloat width = paper.width - [info leftMargin] - [info rightMargin];
    NSTextView *page = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, width, 100)];
    [page setVerticallyResizable:YES];
    [page setHorizontallyResizable:NO];
    [[page textContainer] setWidthTracksTextView:YES];
    [page setString:(_textView ? [_textView string] : _text)];
    [page setFont:(_textView ? [_textView font] : [NSFont userFixedPitchFontOfSize:0])];
    [page sizeToFit];
    return [NSPrintOperation printOperationWithView:page printInfo:info];
}

@end
