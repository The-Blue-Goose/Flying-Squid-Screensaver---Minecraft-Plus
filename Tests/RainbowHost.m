#import <Cocoa/Cocoa.h>
#import <ScreenSaver/ScreenSaver.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSString stringWithUTF8String:argv[1]]];
        NSError *error = nil;
        if (![bundle loadAndReturnError:&error]) return 3;
        ScreenSaverView *view = [[bundle.principalClass alloc] initWithFrame:NSZeroRect isPreview:NO];
        [view setValue:@YES forKey:@"rainbowEnabled"];
        [view setValue:@1 forKey:@"rainbowSquidChanceDenominator"];
        [view setValue:@1 forKey:@"regularSquidChanceDenominator"];
        [view setFrameSize:NSMakeSize(1280, 720)];
        NSArray *particles = [view valueForKey:@"squids"];
        NSUInteger rainbowCount = 0;
        NSUInteger regularCount = 0;
        CGFloat maximumRainbowRate = 0.0;
        CGFloat minimumRainbowSize = CGFLOAT_MAX;
        for (id particle in particles) {
            rainbowCount += [[particle valueForKey:@"rainbow"] boolValue] ? 1 : 0;
            regularCount += [[particle valueForKey:@"regular"] boolValue] ? 1 : 0;
            maximumRainbowRate = MAX(maximumRainbowRate, [[particle valueForKey:@"animationRate"] doubleValue]);
            minimumRainbowSize = MIN(minimumRainbowSize, [[particle valueForKey:@"size"] doubleValue]);
        }
        NSImage *rainbowAtlas = [view valueForKey:@"rainbowAtlas"];
        printf("rainbow check: %lu/%lu rainbow, %lu regular, max rate %.3f, min size %.1f, atlas %.0fx%.0f\n",
               (unsigned long)rainbowCount, (unsigned long)particles.count,
               (unsigned long)regularCount, maximumRainbowRate, minimumRainbowSize,
               rainbowAtlas.size.width, rainbowAtlas.size.height);
        if (rainbowCount != particles.count || regularCount != 0 || maximumRainbowRate > 1.35 * 0.55 + 0.001
            || minimumRainbowSize < 720.0 * 0.065 - 0.01
            || rainbowAtlas.size.width != 1536.0 || rainbowAtlas.size.height != 640.0) {
            fprintf(stderr, "rainbow rarity priority, slowdown, or atlas configuration failed\n");
            return 4;
        }

        NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 1280, 720)
                                                       styleMask:NSWindowStyleMaskBorderless
                                                         backing:NSBackingStoreBuffered defer:NO];
        window.contentView = view;
        [window orderFront:nil];
        [view setValue:@YES forKey:@"settingsPreviewOnly"];
        [view startAnimation];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
            [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            [png writeToFile:[NSString stringWithUTF8String:argv[2]] atomically:YES];
            printf("rainbow render check: %ldx%ld\n", (long)rep.pixelsWide, (long)rep.pixelsHigh);
            [NSApp terminate:nil];
        });
        [NSApp run];
    }
    return 0;
}
