#import <Cocoa/Cocoa.h>
#import <ScreenSaver/ScreenSaver.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSString stringWithUTF8String:argv[1]]];
        NSError *error = nil;
        if (![bundle loadAndReturnError:&error]) return 3;
        ScreenSaverView *view = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 640, 360) isPreview:YES];
        NSWindow *sheet = view.configureSheet;
        ScreenSaverView *livePreview = [view valueForKey:@"settingsPreview"];
        NSInteger savedCount = [[view valueForKey:@"baseSquidCount"] integerValue];
        NSSlider *countSlider = [view valueForKey:@"countSlider"];
        NSUInteger initialPreviewCount = [[livePreview valueForKey:@"squids"] count];
        countSlider.integerValue = 16;
        [NSApp sendAction:countSlider.action to:countSlider.target from:countSlider];
        NSUInteger changedPreviewCount = [[livePreview valueForKey:@"squids"] count];
        if ([[view valueForKey:@"baseSquidCount"] integerValue] != savedCount) exit(7);
        if (!livePreview || changedPreviewCount <= initialPreviewCount) {
            fprintf(stderr, "live settings preview did not respond to the squid-count control\n");
            return 4;
        }
        [NSApp sendAction:NSSelectorFromString(@"restoreDefaults:") to:view from:nil];
        if (countSlider.integerValue != 7 || [[livePreview valueForKey:@"baseSquidCount"] integerValue] != 7) {
            fprintf(stderr, "Restore Defaults did not reset the controls and live preview\n");
            return 5;
        }
        printf("settings interaction check: live preview count %lu -> %lu -> default %ld\n",
               (unsigned long)initialPreviewCount, (unsigned long)changedPreviewCount,
               (long)countSlider.integerValue);
        [sheet orderFront:nil];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if ([[livePreview valueForKey:@"elapsed"] doubleValue] < 0.2) {
                fprintf(stderr, "settings preview is not advancing animation frames\n");
                exit(6);
            }
            id particle = [[livePreview valueForKey:@"squids"] firstObject];
            double x = [[particle valueForKey:@"x"] doubleValue];
            NSSlider *speed = [view valueForKey:@"speedSlider"];
            speed.doubleValue = 110;
            [NSApp sendAction:speed.action to:speed.target from:speed];
            if (particle != [[livePreview valueForKey:@"squids"] firstObject]
                || x != [[particle valueForKey:@"x"] doubleValue]) exit(8);
            NSTextField *chance = [view valueForKey:@"chanceField"];
            chance.integerValue = 375;
            [NSApp sendAction:chance.action to:chance.target from:chance];
            if ([[view valueForKey:@"chanceStepper"] integerValue] != 375) exit(9);
            [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:view from:nil];
            if (livePreview.isAnimating || [[view valueForKey:@"baseSquidCount"] integerValue] != savedCount) exit(10);
            [view.configureSheet orderFront:nil];
            [sheet performClose:nil];
            if (livePreview.isAnimating) exit(11);
            [view.configureSheet orderFront:nil];
            if (!livePreview.isAnimating) exit(12);
            printf("preview animation, stable positions, rarity stepper, Cancel, close and reopen checks passed\n");
            NSView *content = sheet.contentView;
            NSBitmapImageRep *rep = [content bitmapImageRepForCachingDisplayInRect:content.bounds];
            [content cacheDisplayInRect:content.bounds toBitmapImageRep:rep];
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            [png writeToFile:[NSString stringWithUTF8String:argv[2]] atomically:YES];
            printf("settings render check: %ldx%ld\n", (long)rep.pixelsWide, (long)rep.pixelsHigh);
            [NSApp terminate:nil];
        });
        [NSApp run];
    }
    return 0;
}
