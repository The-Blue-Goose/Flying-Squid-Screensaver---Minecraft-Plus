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
                NSArray *frames = [view valueForKey:@"waterFrames"];
                [view setValue:@160 forKey:@"waterTileSize"];
                NSCAssert(![PNG(first) isEqual:PNG(Render(view))], @"Tile size must visibly change water scale");
                NSCAssert(frames == [view valueForKey:@"waterFrames"], @"Resizing tiles reuses cached tinted pixels");
                [view setValue:@32 forKey:@"waterTileSize"];
                NSCAssert([PNG(first) isEqual:PNG(Render(view))], @"Restoring tile size must restore rendering");
                NSCAssert([[view valueForKey:@"waterPatterns"] count] == 32, @"All water frames must load");
                [view setValue:@1 forKey:@"elapsed"];
                NSCAssert(![PNG(first) isEqual:PNG(Render(view))], @"Water must animate");
            }
            NSString *path = [NSString stringWithFormat:@"%s/background-%ld.png", argv[2], (long)style];
            [PNG(first) writeToFile:path atomically:YES];
        }
        [view setValue:@3 forKey:@"backgroundStyle"];
        [view setValue:@0 forKey:@"elapsed"];
        [view setValue:@0 forKey:@"backgroundOpacity"];
        NSCAssert([black isEqual:PNG(Render(view))], @"Deep at zero opacity stays black");
        [view setValue:@1 forKey:@"backgroundOpacity"];
        [view setValue:@42 forKey:@"deepSeed"];
        NSData *deep = PNG(Render(view));
        NSCAssert(![deep isEqual:black], @"Deep particles must be visible");
        [view setValue:@1 forKey:@"elapsed"];
        NSCAssert(![deep isEqual:PNG(Render(view))], @"Deep particles must fade over time");
        [view setValue:@0 forKey:@"elapsed"];
        [view setValue:@20 forKey:@"waterTileSize"];
        NSCAssert(![deep isEqual:PNG(Render(view))], @"Spacing changes particle density");
        [view setValue:@80 forKey:@"waterTileSize"];
        [deep writeToFile:[NSString stringWithFormat:@"%s/deep-background.png", argv[2]] atomically:YES];
        for (NSInteger style = 3; style <= 5; style++) {
            [view setValue:@(style) forKey:@"backgroundStyle"];
            [view setValue:@240 forKey:@"waterTileSize"];
            NSInteger sparseCount = [[view valueForKey:@"environmentParticleCount"] integerValue];
            [view setValue:@120 forKey:@"waterTileSize"];
            NSInteger mediumCount = [[view valueForKey:@"environmentParticleCount"] integerValue];
            [view setValue:@20 forKey:@"waterTileSize"];
            NSInteger denseCount = [[view valueForKey:@"environmentParticleCount"] integerValue];
            NSCAssert(sparseCount < mediumCount && mediumCount < denseCount, @"Spacing visibly controls density across its range");
        }
        [view setValue:@4 forKey:@"backgroundStyle"];
        [view setValue:@80 forKey:@"waterTileSize"];
        NSData *rain = PNG(Render(view));
        NSCAssert(![rain isEqual:black] && ![rain isEqual:deep], @"Rain renders distinct streaks");
        [rain writeToFile:[NSString stringWithFormat:@"%s/raining-background.png", argv[2]] atomically:YES];
        [view setValue:@0.1 forKey:@"elapsed"];
        NSCAssert(![rain isEqual:PNG(Render(view))], @"Rain moves over time");
        [view setValue:@0 forKey:@"backgroundOpacity"];
        NSCAssert([black isEqual:PNG(Render(view))], @"Rain at zero opacity remains black");
        [view setValue:@1 forKey:@"backgroundOpacity"];
        [view setValue:@0 forKey:@"elapsed"];
        [view setValue:@5 forKey:@"backgroundStyle"];
        NSData *snow = PNG(Render(view));
        NSCAssert(![snow isEqual:black] && ![snow isEqual:rain] && ![snow isEqual:deep], @"Snow is visible and distinct from rain and Deep");
        [snow writeToFile:[NSString stringWithFormat:@"%s/snowing-background.png", argv[2]] atomically:YES];
        [view setValue:@1 forKey:@"elapsed"];
        NSCAssert(![snow isEqual:PNG(Render(view))], @"Snow drifts and falls");
        [view setValue:@0 forKey:@"backgroundOpacity"];
        NSCAssert([black isEqual:PNG(Render(view))], @"Zero opacity hides snow");
        [view setValue:@1 forKey:@"backgroundOpacity"];
        [view setValue:@0 forKey:@"elapsed"];

        // The supplied water has its own alpha channel. Foreground water must
        // tint sprites while rendering the same texture wherever no squid is
        // present, without a second black clearing pass erasing the scene.
        [view setValue:@2 forKey:@"backgroundStyle"];
        NSData *waterOnly = PNG(Render(view));
        Class particleClass = NSClassFromString(@"GlowSquidParticle");
        id squid = [[particleClass alloc] init];
        [squid setValue:@120 forKey:@"size"];
        [squid setValue:@80 forKey:@"x"];
        [squid setValue:@60 forKey:@"y"];
        [[view valueForKey:@"squids"] addObject:squid];
        NSData *behind = PNG(Render(view));
        NSCAssert(![waterOnly isEqual:behind], @"Squid remains visible over background water");
        [view setValue:@YES forKey:@"effectInForeground"];
        NSData *opaqueFront = PNG(Render(view));
        [waterOnly writeToFile:[NSString stringWithFormat:@"%s/water-only.png", argv[2]] atomically:YES];
        [opaqueFront writeToFile:[NSString stringWithFormat:@"%s/water-foreground.png", argv[2]] atomically:YES];
        NSCAssert(![behind isEqual:opaqueFront], @"Foreground water changes sprite tint");
        [[view valueForKey:@"squids"] removeAllObjects];
        NSCAssert([waterOnly isEqual:PNG(Render(view))], @"Layer order does not change water alone");
        [[view valueForKey:@"squids"] addObject:squid];
        [view setValue:@0 forKey:@"backgroundOpacity"];
        NSData *transparentFront = PNG(Render(view));
        [view setValue:@NO forKey:@"effectInForeground"];
        NSCAssert([transparentFront isEqual:PNG(Render(view))], @"Zero-opacity foreground preserves sprites");
        [view setValue:@YES forKey:@"effectInForeground"];
        [view setValue:@0.35 forKey:@"backgroundOpacity"];
        NSData *front = PNG(Render(view));
        [view setValue:@NO forKey:@"effectInForeground"];
        NSCAssert(![front isEqual:PNG(Render(view))], @"Translucent foreground water changes sprite tint");
        [view setValue:@32 forKey:@"waterTileSize"];
        [[view valueForKey:@"squids"] removeAllObjects];
        [view setValue:@0 forKey:@"backgroundStyle"];
        [view setValue:@0 forKey:@"backgroundOpacity"];
        NSWindow *sheet = view.configureSheet;
        [sheet orderFront:nil];
        NSPopUpButton *styleControl = [view valueForKey:@"backgroundStylePopup"];
        NSSlider *opacity = [view valueForKey:@"backgroundOpacitySlider"];
        NSSlider *tileSize = [view valueForKey:@"waterTileSizeSlider"];
        NSCAssert(!tileSize.enabled, @"Tile size only applies to water styles");
        NSColorWell *color = [view valueForKey:@"backgroundColorWell"];
        NSButton *foreground = [view valueForKey:@"foregroundButton"];
        NSCAssert(!foreground.enabled, @"Foreground toggle is disabled for solid color");
        [styleControl selectItemAtIndex:1];
        opacity.doubleValue = 70;
        tileSize.doubleValue = 120;
        color.color = [NSColor colorWithSRGBRed:0.2 green:0.6 blue:0.9 alpha:1];
        [NSApp sendAction:styleControl.action to:styleControl.target from:styleControl];
        ScreenSaverView *preview = [view valueForKey:@"settingsPreview"];
        NSCAssert(tileSize.enabled && [[preview valueForKey:@"waterTileSize"] doubleValue] == 120, @"Tile size updates live preview");
        NSColor *selected = [preview valueForKey:@"backgroundColor"];
        [styleControl selectItemAtIndex:2];
        [NSApp sendAction:styleControl.action to:styleControl.target from:styleControl];
        NSCAssert([[preview valueForKey:@"backgroundColor"] isEqual:selected], @"Color must carry between styles");
        NSCAssert([[preview valueForKey:@"waterTileSize"] doubleValue] == 120, @"Tile size must carry between styles");
        NSCAssert([[view valueForKey:@"waterTileSize"] doubleValue] == 32, @"Preview size must not change saved values");
        NSCAssert(fabs([[preview valueForKey:@"backgroundOpacity"] doubleValue] - 0.7) < .001, @"Opacity must carry between styles");
        NSCAssert([[view valueForKey:@"backgroundOpacity"] doubleValue] == 0, @"Preview edits must not change saved values");
        [styleControl selectItemAtIndex:3];
        foreground.state = NSControlStateValueOn;
        [NSApp sendAction:styleControl.action to:styleControl.target from:styleControl];
        NSCAssert([[preview valueForKey:@"backgroundStyle"] integerValue] == 3, @"Deep preview selected");
        NSCAssert(foreground.enabled && [[preview valueForKey:@"effectInForeground"] boolValue], @"Layer toggle updates preview");
        NSCAssert([[[view valueForKey:@"waterTileSizeTitle"] stringValue] isEqual:@"Spacing"], @"Deep has spacing control");
        [styleControl selectItemAtIndex:4];
        [NSApp sendAction:styleControl.action to:styleControl.target from:styleControl];
        NSCAssert([[[view valueForKey:@"waterTileSizeTitle"] stringValue] isEqual:@"Spacing"], @"Raining has spacing control");
        NSCAssert([[preview valueForKey:@"backgroundStyle"] integerValue] == 4, @"Raining updates preview");
        [styleControl selectItemAtIndex:5];
        tileSize.doubleValue = 40;
        color.color = NSColor.whiteColor;
        [NSApp sendAction:styleControl.action to:styleControl.target from:styleControl];
        NSCAssert([[preview valueForKey:@"backgroundStyle"] integerValue] == 5, @"Snowing updates preview");
        NSCAssert([[[view valueForKey:@"waterTileSizeTitle"] stringValue] isEqual:@"Spacing"], @"Snow has density control");
        NSCAssert(foreground.enabled && tileSize.enabled, @"Snow supports foreground and spacing controls");
        NSView *content = sheet.contentView;
        NSBitmapImageRep *settings = [content bitmapImageRepForCachingDisplayInRect:content.bounds];
        [content cacheDisplayInRect:content.bounds toBitmapImageRep:settings];
        [PNG(settings) writeToFile:[NSString stringWithFormat:@"%s/snow-settings.png", argv[2]] atomically:YES];
        [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:view from:nil];
        ScreenSaverView *large = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 3840, 2160) isPreview:NO];
        NSInteger previous = 0;
        for (NSNumber *spacing in @[@80, @50, @40, @30, @20]) {
            [large setValue:spacing forKey:@"waterTileSize"];
            NSInteger count = [[large valueForKey:@"environmentParticleCount"] integerValue];
            NSCAssert(count > previous && count <= 2400, @"4K density must respond to spacing and stay bounded");
            previous = count;
        }
        [view configureSheet];
        NSCAssert(opacity.doubleValue == 0 && styleControl.indexOfSelectedItem == 0, @"Cancel must discard pending background changes");
        NSCAssert(tileSize.doubleValue == 32 && !tileSize.enabled, @"Cancel must restore saved tile size");
        NSCAssert(foreground.state == NSControlStateValueOff, @"Cancel restores saved foreground choice");
        [NSApp sendAction:NSSelectorFromString(@"restoreDefaults:") to:view from:nil];
        NSCAssert(opacity.doubleValue == 0 && styleControl.indexOfSelectedItem == 0, @"Defaults must be solid and transparent");
        NSCAssert(tileSize.doubleValue == 32, @"Default water tiles are 32 points");
        NSCAssert([[[view valueForKey:@"environmentHint"] stringValue] containsString:@"0%"], @"Default opacity hint explains hidden effect");
        [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:view from:nil];
        puts("PASS: all six styles, Snow motion/density, water cache reuse, foreground, preview, Cancel and black defaults");
    }
    return 0;
}
