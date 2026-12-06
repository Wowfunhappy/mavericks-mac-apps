//
//  make-document-icon.m
//  Makes the icon for the app's own document type: the system's blank document
//  page with the app's icon on it and, if wanted, a short format badge. Copy to
//  tools/make-document-icon.m and set DOCUMENT_ICON in build.sh; build.sh then
//  compiles and runs this whenever the app icon changes.
//
//      clang -fobjc-arc -framework Cocoa tools/make-document-icon.m -o build/make-document-icon
//      build/make-document-icon Resources/AppIcon.iconset/icon_512x512@2x.png Resources/MyAppDocument.iconset [BADGE]
//
//  The badge is the format's short name in capitals, five letters at most
//  ("NOTE", "TXT"). Leave it out when the app has a single document type; the
//  app's picture on the page already says whose document it is.
//
//  The system's page has its own drawing at every size, so this writes every
//  file of the icon set, each built on the page drawn for that size.
//

#import <Cocoa/Cocoa.h>

static NSString * const kBlankDocument = @"/System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/GenericDocumentIcon.icns";

// A large picture drawn straight into a few pixels comes out ragged. This halves the picture
// step by step until it is near the size it will be drawn at, and returns it through *reduced.
static NSRect ReducedTo(NSImage *image, NSInteger canvasPixels, NSImage * __autoreleasing *reduced, NSRect rect) {
    NSInteger target = (NSInteger)ceil(rect.size.width * canvasPixels / 1024.0);
    NSBitmapImageRep *current = nil;
    NSInteger size = 1024;
    while (size / 2 >= target) {
        size /= 2;
        NSBitmapImageRep *half = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:size pixelsHigh:size
                                                                      bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
                                                                     colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
        NSGraphicsContext *saved = [NSGraphicsContext currentContext];
        NSGraphicsContext *context = [NSGraphicsContext graphicsContextWithBitmapImageRep:half];
        [NSGraphicsContext setCurrentContext:context];
        [context setImageInterpolation:NSImageInterpolationHigh];
        if (current) [current drawInRect:NSMakeRect(0, 0, size, size) fromRect:NSZeroRect operation:NSCompositeCopy fraction:1 respectFlipped:NO hints:nil];
        else [image drawInRect:NSMakeRect(0, 0, size, size) fromRect:NSZeroRect operation:NSCompositeCopy fraction:1];
        [NSGraphicsContext setCurrentContext:saved];
        current = half;
    }
    if (current) {
        NSImage *small = [[NSImage alloc] initWithSize:NSMakeSize(size, size)];
        [small addRepresentation:current];
        *reduced = small;
    }
    return rect;
}

static NSBitmapImageRep *Draw(NSImage *page, NSImage *appIcon, NSString *badge, NSInteger pixels) {
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:pixels pixelsHigh:pixels
                                                                 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
                                                                colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    NSGraphicsContext *context = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:context];
    [context setImageInterpolation:NSImageInterpolationHigh];
    [[NSColor clearColor] set];
    NSRectFillUsingOperation(NSMakeRect(0, 0, pixels, pixels), NSCompositeCopy);

    // Everything below is laid out on a 1024-unit canvas.
    NSAffineTransform *scale = [NSAffineTransform transform];
    [scale scaleBy:pixels / 1024.0];
    [scale concat];

    [page drawInRect:NSMakeRect(0, 0, 1024, 1024) fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1];    // AppKit picks the page drawn for this size

    // The app's picture: in the upper part of the page above a badge, otherwise centered on the
    // page, a little low so the folded corner stays clear.
    NSRect picture = [badge length] ? NSMakeRect(252, 300, 520, 520) : NSMakeRect(232, 236, 560, 560);
    // At 16 pixels there is no badge and little room: as on the system's own document icons, the
    // picture is larger there and sits in the lower part of the page, under the fold.
    if (pixels <= 16) picture = NSMakeRect(192, 84, 640, 640);
    picture = ReducedTo(appIcon, pixels, &appIcon, picture);
    [appIcon drawInRect:picture fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1];

    if ([badge length] && pixels >= 32) {       // at 16 pixels a badge is an illegible smudge
        CGFloat size = 144;
        NSDictionary *attributes = nil;
        NSSize textSize = NSZeroSize;
        while (size > 60) {                 // shrink a long badge until it fits the page
            attributes = @{ NSFontAttributeName: [NSFont fontWithName:@"LucidaGrande-Bold" size:size],
                            NSForegroundColorAttributeName: [NSColor colorWithCalibratedWhite:0 alpha:0.66] };
            textSize = [badge sizeWithAttributes:attributes];
            if (textSize.width <= 600) break;
            size -= 4;
        }
        NSFont *font = [attributes objectForKey:NSFontAttributeName];
        // Baseline 118 units above the bottom of the canvas.
        [badge drawAtPoint:NSMakePoint(512 - textSize.width / 2, 118 + [font descender]) withAttributes:attributes];
    }
    [NSGraphicsContext restoreGraphicsState];
    // Tagged sRGB, which iconutil stores as it is; it damages small images that it has to convert.
    return [rep bitmapImageRepByRetaggingWithColorSpace:[NSColorSpace sRGBColorSpace]];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 3) { fprintf(stderr, "usage: make-document-icon appIcon.png Output.iconset [BADGE]\n"); return 2; }
        NSImage *appIcon = [[NSImage alloc] initWithContentsOfFile:[NSString stringWithUTF8String:argv[1]]];
        NSImage *page = [[NSImage alloc] initWithContentsOfFile:kBlankDocument];
        if (!appIcon) { fprintf(stderr, "cannot read %s\n", argv[1]); return 1; }
        if (!page) { fprintf(stderr, "cannot read %s\n", [kBlankDocument UTF8String]); return 1; }
        NSString *folder = [NSString stringWithUTF8String:argv[2]];
        NSString *badge = (argc > 3) ? [NSString stringWithUTF8String:argv[3]] : nil;
        [[NSFileManager defaultManager] createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:nil error:NULL];

        NSDictionary *files = @{ @"icon_16x16.png": @16, @"icon_16x16@2x.png": @32, @"icon_32x32.png": @32, @"icon_32x32@2x.png": @64,
                                 @"icon_128x128.png": @128, @"icon_128x128@2x.png": @256, @"icon_256x256.png": @256,
                                 @"icon_256x256@2x.png": @512, @"icon_512x512.png": @512, @"icon_512x512@2x.png": @1024 };
        for (NSString *name in [[files allKeys] sortedArrayUsingSelector:@selector(compare:)]) {
            NSBitmapImageRep *rep = Draw(page, appIcon, badge, [[files objectForKey:name] integerValue]);
            NSString *path = [folder stringByAppendingPathComponent:name];
            if (![[rep representationUsingType:NSPNGFileType properties:@{}] writeToFile:path atomically:YES]) {
                fprintf(stderr, "cannot write %s\n", [path UTF8String]);
                return 1;
            }
            printf("wrote %s\n", [path UTF8String]);
        }
    }
    return 0;
}
