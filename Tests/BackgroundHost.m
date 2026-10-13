#import <Cocoa/Cocoa.h>
#import <ScreenSaver/ScreenSaver.h>

static NSBitmapImageRep *Render(ScreenSaverView *view) {
    NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
    [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
    return rep;
}
static NSData *PNG(NSBitmapImageRep *rep) {
    return [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSString stringWithUTF8String:argv[1]]];
        if (![bundle load]) return 3;
        ScreenSaverView *view = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 400, 240) isPreview:YES];
        [[view valueForKey:@"squids"] removeAllObjects];
        NSWindow *window = [[NSWindow alloc] initWithContentRect:view.bounds styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
        window.contentView = view;
        [window orderFront:nil];
        NSData *black = PNG(Render(view));
        for (NSInteger style = 0; style < 3; style++) {
            [view setValue:@(style) forKey:@"backgroundStyle"];
            [view setValue:@0 forKey:@"backgroundOpacity"];
            NSCAssert([black isEqual:PNG(Render(view))], @"Zero opacity must remain black for every style");
            [view setValue:@1 forKey:@"backgroundOpacity"];
            [view setValue:@0 forKey:@"elapsed"];
            NSBitmapImageRep *first = Render(view);
            NSColor *pixel = [[first colorAtX:10 y:10] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
            NSCAssert(pixel.blueComponent > pixel.redComponent, @"Background must inherit the blue tint");
            if (style > 0) {
                NSCAssert([[view valueForKey:@"waterPatterns"] count] == 32, @"All water frames must load");
                [view setValue:@1 forKey:@"elapsed"];
                NSCAssert(![PNG(first) isEqual:PNG(Render(view))], @"Water must animate");
            }
            NSString *path = [NSString stringWithFormat:@"%s/background-%ld.png", argv[2], (long)style];
            [PNG(first) writeToFile:path atomically:YES];
        }
        [view setValue:@0 forKey:@"backgroundStyle"];
        [view setValue:@0 forKey:@"backgroundOpacity"];
        NSWindow *sheet = view.configureSheet;
        [sheet orderFront:nil];
        NSPopUpButton *styleControl = [view valueForKey:@"backgroundStylePopup"];
        NSSlider *opacity = [view valueForKey:@"backgroundOpacitySlider"];
        NSColorWell *color = [view valueForKey:@"backgroundColorWell"];
        [styleControl selectItemAtIndex:1];
        opacity.doubleValue = 70;
        color.color = [NSColor colorWithSRGBRed:0.2 green:0.6 blue:0.9 alpha:1];
        [NSApp sendAction:styleControl.action to:styleControl.target from:styleControl];
        ScreenSaverView *preview = [view valueForKey:@"settingsPreview"];
        NSColor *selected = [preview valueForKey:@"backgroundColor"];
        [styleControl selectItemAtIndex:2];
        [NSApp sendAction:styleControl.action to:styleControl.target from:styleControl];
        NSCAssert([[preview valueForKey:@"backgroundColor"] isEqual:selected], @"Color must carry between styles");
        NSCAssert(fabs([[preview valueForKey:@"backgroundOpacity"] doubleValue] - 0.7) < .001, @"Opacity must carry between styles");
        NSCAssert([[view valueForKey:@"backgroundOpacity"] doubleValue] == 0, @"Preview edits must not change saved values");
        NSView *content = sheet.contentView;
        NSBitmapImageRep *settings = [content bitmapImageRepForCachingDisplayInRect:content.bounds];
        [content cacheDisplayInRect:content.bounds toBitmapImageRep:settings];
        [PNG(settings) writeToFile:[NSString stringWithFormat:@"%s/water-settings-active.png", argv[2]] atomically:YES];
        [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:view from:nil];
        [view configureSheet];
        NSCAssert(opacity.doubleValue == 0 && styleControl.indexOfSelectedItem == 0, @"Cancel must discard pending background changes");
        [NSApp sendAction:NSSelectorFromString(@"restoreDefaults:") to:view from:nil];
        NSCAssert(opacity.doubleValue == 0 && styleControl.indexOfSelectedItem == 0, @"Defaults must be solid and transparent");
        [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:view from:nil];
        puts("PASS: zero-opacity black, both 32-frame animations, tint, shared controls, preview isolation, Cancel and defaults");
    }
    return 0;
}
