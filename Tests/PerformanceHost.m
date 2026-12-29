#import <Cocoa/Cocoa.h>
#import <ScreenSaver/ScreenSaver.h>

// Measures warmed rendering at maximum density on a CPU bitmap. This is a
// conservative diagnostic, not a claim about display/GPU frame rates.
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSString stringWithUTF8String:argv[1]]];
        if (![bundle load]) return 3;
        NSArray *names = @[@"Solid", @"Old Water", @"New Water", @"Deep", @"Rain", @"Snow", @"Planets"];
        for (NSNumber *widthValue in @[@1920, @3840]) {
            NSInteger width = widthValue.integerValue, height = width * 9 / 16;
            ScreenSaverView *view = [[bundle.principalClass alloc] initWithFrame:NSZeroRect isPreview:NO];
            [view setValue:@40 forKey:@"baseSquidCount"];
            [view setFrameSize:NSMakeSize(width, height)];
            [view setValue:@0.7 forKey:@"backgroundOpacity"];
            [view setValue:@20 forKey:@"waterTileSize"];
            [view setValue:@1600 forKeyPath:@"spaceOptions.stars"];
            [view setValue:@8 forKeyPath:@"spaceOptions.frequency"];
            NSBitmapImageRep *bitmap = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:width pixelsHigh:height
                bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            [NSGraphicsContext saveGraphicsState];
            NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
            for (NSInteger style = 0; style < names.count; style++) {
                [view setValue:@(style) forKey:@"backgroundStyle"];
                [view drawRect:view.bounds];
                CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
                for (NSInteger frame = 0; frame < 30; frame++) {
                    @autoreleasepool {
                        [view setValue:@(frame / 30.0) forKey:@"elapsed"];
                        [view drawRect:view.bounds];
                    }
                }
                printf("%ldx%ld %-10s %.2f ms/render (max density)\n", (long)width, (long)height,
                    [names[style] UTF8String], (CFAbsoluteTimeGetCurrent() - start) * 1000 / 30);
            }
            [NSGraphicsContext restoreGraphicsState];
        }
    }
    return 0;
}
