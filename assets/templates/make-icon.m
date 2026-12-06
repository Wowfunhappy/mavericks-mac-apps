//
//  make-icon.m
//  Draws the app icon once in 2D code and writes it into an .iconset folder at
//  512 and at 1024 pixels. Use this only when the 3D method (icon3d/) is not available
//  on the build machine. Copy to tools/make-icon.m; build.sh compiles and runs
//  it, then iconutil turns the folder into AppIcon.icns.
//
//      clang -fobjc-arc -framework Cocoa tools/make-icon.m -o build/make-icon
//      build/make-icon Resources/AppIcon.iconset
//
//  The notepad drawn here only demonstrates the method. Replace the body of
//  DrawIcon() with an object that says what this app is for. Keep to the 10.9
//  icon style: one recognizable object with its own silhouette (never a glyph on
//  a rounded-square tile), lit from above, with a black drop shadow. The system
//  scales this one drawing down to every smaller size, so use bold shapes and
//  strong contrast that survive at 16 points.
//

#import <Cocoa/Cocoa.h>

// Draws the icon into a square 512 points on a side, origin at the bottom left.
static void DrawIcon(void) {
    // A notepad seen straight on: paper block and binding strip. Like the system's icons, the object
    // nearly fills the canvas and rests almost on its bottom edge (about 4 percent clear below, 3 above).
    NSRect pad = NSMakeRect(86, 22, 340, 474);

    [NSGraphicsContext saveGraphicsState];
    NSShadow *shadow = [[NSShadow alloc] init];
    [shadow setShadowColor:[NSColor colorWithCalibratedWhite:0 alpha:0.55]];     // pure black shadow
    [shadow setShadowOffset:NSMakeSize(0, -5)];      // a tight shadow that ends before the canvas edge
    [shadow setShadowBlurRadius:7];
    [shadow set];
    NSBezierPath *paper = [NSBezierPath bezierPathWithRoundedRect:pad xRadius:14 yRadius:14];
    [[NSColor whiteColor] setFill];
    [paper fill];
    [NSGraphicsContext restoreGraphicsState];

    NSGradient *paperTone = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithCalibratedRed:1.00 green:0.99 blue:0.93 alpha:1]
                                                          endingColor:[NSColor colorWithCalibratedRed:0.95 green:0.92 blue:0.80 alpha:1]];
    [paperTone drawInBezierPath:paper angle:-90];

    // Binding strip across the top, with a highlight along its upper edge.
    NSRect strip = NSMakeRect(NSMinX(pad), NSMaxY(pad) - 84, NSWidth(pad), 84);
    [NSGraphicsContext saveGraphicsState];
    [paper addClip];
    NSGradient *binding = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithCalibratedRed:0.78 green:0.24 blue:0.18 alpha:1]
                                                        endingColor:[NSColor colorWithCalibratedRed:0.58 green:0.13 blue:0.10 alpha:1]];
    [binding drawInRect:strip angle:-90];
    [[NSColor colorWithCalibratedWhite:1 alpha:0.35] setFill];
    NSRectFillUsingOperation(NSMakeRect(NSMinX(strip), NSMaxY(strip) - 6, NSWidth(strip), 6), NSCompositeSourceOver);
    [NSGraphicsContext restoreGraphicsState];

    // A few heavy ruled lines: fine rules would vanish when the icon is shown small.
    [[NSColor colorWithCalibratedRed:0.35 green:0.50 blue:0.75 alpha:0.7] setStroke];
    for (NSInteger i = 0; i < 5; i++) {
        CGFloat y = NSMinY(strip) - 52 - i * 56;
        NSBezierPath *line = [NSBezierPath bezierPath];
        [line moveToPoint:NSMakePoint(NSMinX(pad) + 40, y)];
        [line lineToPoint:NSMakePoint(NSMaxX(pad) - 40, y)];
        [line setLineWidth:10];
        [line stroke];
    }

    // Outline so the shape holds on light and dark backgrounds.
    [[NSColor colorWithCalibratedWhite:0 alpha:0.3] setStroke];
    [paper setLineWidth:3];
    [paper stroke];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) {
            fprintf(stderr, "usage: make-icon <folder>.iconset\n");
            return 1;
        }
        NSString *folder = [NSString stringWithUTF8String:argv[1]];
        [[NSFileManager defaultManager] createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:nil error:NULL];

        // The same drawing at one and at two pixels per point. The Finder and the Dock need
        // the 512-pixel file; they ignore an icon that has only the 1024-pixel one.
        NSDictionary *files = @{ @"icon_512x512.png": @512, @"icon_512x512@2x.png": @1024 };
        for (NSString *name in files) {
            NSInteger pixels = [[files objectForKey:name] integerValue];
            NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                            pixelsWide:pixels pixelsHigh:pixels
                                                                         bitsPerSample:8 samplesPerPixel:4
                                                                              hasAlpha:YES isPlanar:NO
                                                                        colorSpaceName:NSCalibratedRGBColorSpace
                                                                           bytesPerRow:0 bitsPerPixel:0];
            [rep setSize:NSMakeSize(512, 512)];
            [NSGraphicsContext saveGraphicsState];
            [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:rep]];
            DrawIcon();
            [NSGraphicsContext restoreGraphicsState];
            NSBitmapImageRep *srgb = [rep bitmapImageRepByRetaggingWithColorSpace:[NSColorSpace sRGBColorSpace]];
            NSData *png = [(srgb ? srgb : rep) representationUsingType:NSPNGFileType properties:@{}];
            if (![png writeToFile:[folder stringByAppendingPathComponent:name] atomically:YES]) {
                fprintf(stderr, "make-icon: could not write to %s\n", argv[1]);
                return 1;
            }
        }
    }
    return 0;
}
