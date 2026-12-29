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
        id first = [[livePreview valueForKey:@"squids"] firstObject];
        double oldX = [[first valueForKey:@"x"] doubleValue];
        double oldSize = [[first valueForKey:@"size"] doubleValue];
        NSSlider *size = [view valueForKey:@"sizeSlider"];
        size.doubleValue = 18;
        [NSApp sendAction:size.action to:size.target from:size];
        NSCAssert([[first valueForKey:@"size"] doubleValue] >= oldSize, @"Size slider shrank a swimmer");
        countSlider.integerValue = 24;
        [NSApp sendAction:countSlider.action to:countSlider.target from:countSlider];
        NSUInteger changedPreviewCount = [[livePreview valueForKey:@"squids"] count];
        NSCAssert(first == [[livePreview valueForKey:@"squids"] firstObject] &&
                  oldX == [[first valueForKey:@"x"] doubleValue], @"Slider edits must preserve swimmers");
        NSButton *rainbow = [view valueForKey:@"rainbowEnableButton"];
        rainbow.state = NSControlStateValueOn;
        [NSApp sendAction:rainbow.action to:rainbow.target from:rainbow];
        id sample = [[livePreview valueForKey:@"squids"] firstObject];
        NSCAssert([[sample valueForKey:@"rainbow"] boolValue], @"Missing preview sample");
        [sample setValue:@(-500) forKey:@"x"];
        [livePreview animateOneFrame];
        NSCAssert([[sample valueForKey:@"rainbow"] boolValue], @"Preview sample lost on respawn");
        for (NSView *control in sheet.contentView.subviews) {
            NSCAssert(NSContainsRect(sheet.contentView.bounds, control.frame), @"Control outside sheet");
        }
        if ([[view valueForKey:@"baseSquidCount"] integerValue] != savedCount) exit(7);
        if (!livePreview || changedPreviewCount <= initialPreviewCount) {
            fprintf(stderr, "live settings preview did not respond to the squid-count control\n");
            return 4;
        }
        [NSApp sendAction:NSSelectorFromString(@"restoreDefaults:") to:view from:nil];
        if (countSlider.integerValue != 15 || [[livePreview valueForKey:@"baseSquidCount"] integerValue] != 15) {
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
