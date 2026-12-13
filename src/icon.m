// Draws the app icon into an .iconset folder: `icon <dir>.iconset`
// (then `iconutil -c icns <dir>.iconset`).
#import <Cocoa/Cocoa.h>

static void draw(CGFloat s) {
    NSRect r = NSMakeRect(s * 0.1, s * 0.1, s * 0.8, s * 0.8);
    NSBezierPath *bg = [NSBezierPath bezierPathWithRoundedRect:r xRadius:s * 0.18 yRadius:s * 0.18];
    [[[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.20 green:0.24 blue:0.32 alpha:1]
                                   endingColor:[NSColor colorWithSRGBRed:0.05 green:0.06 blue:0.09 alpha:1]]
        drawInBezierPath:bg angle:-90];

    // Screen: a 16:10 panel with the notch area above it greyed out.
    CGFloat w = s * 0.62, h = w * 0.625, x = (s - w) / 2, y = s * 0.27;
    NSRect top = NSMakeRect(x, y + h, w, s * 0.07);
    [[NSColor colorWithWhite:0.32 alpha:1] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:top xRadius:s * 0.015 yRadius:s * 0.015] fill];
    [[NSColor colorWithWhite:0.05 alpha:1] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(s / 2 - s * 0.08, y + h + s * 0.02, s * 0.16, s * 0.05)
                                     xRadius:s * 0.02 yRadius:s * 0.02] fill];
    NSBezierPath *screen = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x, y, w, h)
                                                           xRadius:s * 0.02 yRadius:s * 0.02];
    [[[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.30 green:0.85 blue:0.55 alpha:1]
                                   endingColor:[NSColor colorWithSRGBRed:0.10 green:0.55 blue:0.95 alpha:1]]
        drawInBezierPath:screen angle:-45];

    NSDictionary *a = @{NSFontAttributeName: [NSFont systemFontOfSize:s * 0.13 weight:NSFontWeightHeavy],
                        NSForegroundColorAttributeName: NSColor.whiteColor};
    NSAttributedString *t = [[NSAttributedString alloc] initWithString:@"16:10" attributes:a];
    NSSize ts = t.size;
    [t drawAtPoint:NSMakePoint(s / 2 - ts.width / 2, y + h / 2 - ts.height / 2)];
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc != 2) { fprintf(stderr, "Usage: icon <dir>.iconset\n"); return 2; }
        NSString *dir = @(argv[1]);
        [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        for (NSNumber *n in @[@16, @32, @128, @256, @512]) {
            for (int scale = 1; scale <= 2; scale++) {
                NSInteger px = n.integerValue * scale;
                NSBitmapImageRep *rep = [[NSBitmapImageRep alloc]
                    initWithBitmapDataPlanes:NULL pixelsWide:px pixelsHigh:px bitsPerSample:8 samplesPerPixel:4
                                    hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace
                                 bytesPerRow:0 bitsPerPixel:0];
                [NSGraphicsContext saveGraphicsState];
                NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
                draw(px);
                [NSGraphicsContext restoreGraphicsState];
                NSString *name = scale == 1 ? [NSString stringWithFormat:@"icon_%@x%@.png", n, n]
                                            : [NSString stringWithFormat:@"icon_%@x%@@2x.png", n, n];
                [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}]
                    writeToFile:[dir stringByAppendingPathComponent:name] atomically:YES];
            }
        }
    }
    return 0;
}
