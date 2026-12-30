#import <Cocoa/Cocoa.h>
#import <ScreenSaver/ScreenSaver.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2 && argc != 3) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSString stringWithUTF8String:argv[1]]];
        // Run only against a temporary test bundle; never alter real preferences.
        NSCAssert([bundle.bundleIdentifier hasPrefix:@"local.glowsquid.test."], @"Use isolated test bundle");
        NSCAssert([bundle load], @"Bundle loads");
        if (argc == 3) {
            // Apple's preview and Options run in different hosts. Keep a view
            // alive in this process while the parent saves Deep in its host.
            ScreenSaverView *watch = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 640, 360) isPreview:YES];
            NSCAssert([[watch valueForKey:@"backgroundStyle"] integerValue] == 2, @"Watcher starts with saved water");
            puts("READY");
            fflush(stdout);
            NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:6];
            while (deadline.timeIntervalSinceNow > 0) {
                [watch animateOneFrame];
                if ([[watch valueForKey:@"backgroundStyle"] integerValue] == 3
                    && [[watch valueForKey:@"effectInForeground"] boolValue]) return 0;
                [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
            }
            return 8;
        }
        ScreenSaverView *owner = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 640, 360) isPreview:YES];
        ScreenSaverView *playback = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 1280, 720) isPreview:NO];
        NSCAssert([[owner valueForKey:@"rainbowSquidChanceDenominator"] integerValue] == 1000000, @"Million default");
        [owner configureSheet];
        NSTextField *chance = [owner valueForKey:@"rainbowChanceField"];
        for (NSString *input in @[@"1000000", @"1,000,000", @"1 000 000", @"1.000.000"]) {
            chance.stringValue = input;
            [NSApp sendAction:chance.action to:chance.target from:chance];
            NSCAssert(chance.integerValue == 1000000, @"Grouped rarity must survive edits");
        }
        chance.stringValue = @"10,000,000";
        NSCAssert(chance.integerValue == 10000000, @"Ten million must not become ten");
        chance.stringValue = @"1,000,000";
        NSPopUpButton *style = [owner valueForKey:@"backgroundStylePopup"];
        [style selectItemAtIndex:2];
        [[owner valueForKey:@"backgroundOpacitySlider"] setDoubleValue:70];
        [[owner valueForKey:@"waterTileSizeSlider"] setDoubleValue:120];
        [NSApp sendAction:style.action to:style.target from:style];
        [NSApp sendAction:NSSelectorFromString(@"saveSettings:") to:owner from:nil];
        [playback startAnimation];
        [playback stopAnimation];
        NSCAssert([[playback valueForKey:@"backgroundStyle"] integerValue] == 2, @"Existing playback reloads water style");
        NSCAssert(fabs([[playback valueForKey:@"backgroundOpacity"] doubleValue] - .7) < .001, @"Playback reloads opacity");
        NSCAssert([[playback valueForKey:@"waterTileSize"] integerValue] == 120, @"Playback reloads tile size");
        ScreenSaverView *fresh = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 1280, 720) isPreview:NO];
        NSCAssert([[fresh valueForKey:@"rainbowSquidChanceDenominator"] integerValue] == 1000000, @"Saved million survives recreation");
        NSCAssert([[fresh valueForKey:@"backgroundStyle"] integerValue] == 2, @"Fresh playback loads water");
        NSWindow *window = [[NSWindow alloc] initWithContentRect:fresh.bounds styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
        window.contentView = fresh;
        [[fresh valueForKey:@"squids"] removeAllObjects];
        NSBitmapImageRep *rep = [fresh bitmapImageRepForCachingDisplayInRect:fresh.bounds];
        [fresh cacheDisplayInRect:fresh.bounds toBitmapImageRep:rep];
        NSColor *pixel = [[rep colorAtX:10 y:10] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
        NSCAssert(pixel.blueComponent > .01, @"Non-preview playback must render visible water");
        NSTask *watcher = [[NSTask alloc] init];
        watcher.executableURL = [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[0]]];
        watcher.arguments = @[[NSString stringWithUTF8String:argv[1]], @"watch"];
        NSPipe *pipe = [NSPipe pipe];
        watcher.standardOutput = pipe;
        NSCAssert([watcher launchAndReturnError:nil], @"Launch separate preview host");
        NSData *ready = [pipe.fileHandleForReading readDataOfLength:6];
        NSCAssert([[[NSString alloc] initWithData:ready encoding:NSUTF8StringEncoding] isEqual:@"READY\n"], @"Preview host ready");
        [owner configureSheet];
        [style selectItemAtIndex:3];
        [[owner valueForKey:@"foregroundButton"] setState:NSControlStateValueOn];
        [NSApp sendAction:style.action to:style.target from:style];
        [NSApp sendAction:NSSelectorFromString(@"saveSettings:") to:owner from:nil];
        [watcher waitUntilExit];
        NSCAssert(watcher.terminationStatus == 0, @"Already-running separate host reloads saved Deep without restarting");
        [playback startAnimation];
        [playback stopAnimation];
        NSCAssert([[playback valueForKey:@"backgroundStyle"] integerValue] == 3, @"Existing playback reloads Deep");
        NSCAssert([[playback valueForKey:@"effectInForeground"] boolValue], @"Existing playback reloads foreground choice");
        ScreenSaverView *deep = [[bundle.principalClass alloc] initWithFrame:fresh.bounds isPreview:NO];
        NSCAssert([[deep valueForKey:@"backgroundStyle"] integerValue] == 3 && [[deep valueForKey:@"effectInForeground"] boolValue], @"Deep and foreground persist after recreation");
        NSCAssert([[deep valueForKey:@"waterTileSize"] integerValue] == 120, @"Particle spacing persists");
        [owner configureSheet];
        [style selectItemAtIndex:4];
        [NSApp sendAction:style.action to:style.target from:style];
        [NSApp sendAction:NSSelectorFromString(@"saveSettings:") to:owner from:nil];
        ScreenSaverView *rain = [[bundle.principalClass alloc] initWithFrame:fresh.bounds isPreview:NO];
        NSCAssert([[rain valueForKey:@"backgroundStyle"] integerValue] == 4, @"Raining persists after recreation");
        [owner configureSheet];
        NSCAssert(style.indexOfSelectedItem == 4, @"Options reopens with saved Raining mode");
        [style selectItemAtIndex:5];
        [[owner valueForKey:@"waterTileSizeSlider"] setDoubleValue:64];
        [[owner valueForKey:@"countSlider"] setIntegerValue:11];
        [[owner valueForKey:@"speedSlider"] setDoubleValue:90];
        [[owner valueForKey:@"invertHorizontalButton"] setState:NSControlStateValueOn];
        [NSApp sendAction:style.action to:style.target from:style];
        [NSApp sendAction:NSSelectorFromString(@"saveSettings:") to:owner from:nil];
        [playback startAnimation];
        [playback stopAnimation];
        NSCAssert([[playback valueForKey:@"backgroundStyle"] integerValue] == 5, @"Playback reloads Snow");
        NSCAssert([[playback valueForKey:@"baseSquidCount"] integerValue] == 11 && [[playback valueForKey:@"speedPercent"] integerValue] == 90
            && [[playback valueForKey:@"invertHorizontal"] boolValue], @"All saved squid settings refresh in playback");
        ScreenSaverView *snow = [[bundle.principalClass alloc] initWithFrame:fresh.bounds isPreview:NO];
        NSCAssert([[snow valueForKey:@"backgroundStyle"] integerValue] == 5 && [[snow valueForKey:@"waterTileSize"] integerValue] == 64, @"Snow and density persist after recreation");
        [owner configureSheet];
        NSCAssert(style.indexOfSelectedItem == 5, @"Options reopens with saved Snowing mode");
        [style selectItemAtIndex:6];
        [NSApp sendAction:style.action to:style.target from:style];
        [[owner valueForKey:@"orbitPopup"] selectItemAtIndex:1];
        [[owner valueForKey:@"collisionPopup"] selectItemAtIndex:2];
        [[owner valueForKey:@"meteorButton"] setState:YES];
        NSButton *hide = [owner valueForKey:@"hideSquidsButton"];
        hide.state = NSControlStateValueOn;
        NSButton *random = [owner valueForKey:@"randomDirectionsButton"];
        random.state = NSControlStateValueOn;
        NSArray<NSSlider *> *controls = [owner valueForKey:@"spaceSliders"];
        NSArray *values = @[@61, @123, @4, @130, @800, @92, @37];
        for (NSUInteger i=0; i<values.count; i++) controls[i].integerValue = [values[i] integerValue];
        [[owner valueForKey:@"skyWell"] setColor:[NSColor colorWithSRGBRed:0.1 green:0.2 blue:0.3 alpha:1]];
        [[owner valueForKey:@"starWell"] setColor:[NSColor colorWithSRGBRed:1 green:0.7 blue:0.4 alpha:1]];
        [NSApp sendAction:NSSelectorFromString(@"saveSettings:") to:owner from:nil];
        [playback startAnimation];
        [playback stopAnimation];
        ScreenSaverView *space = [[bundle.principalClass alloc] initWithFrame:fresh.bounds isPreview:NO];
        for (ScreenSaverView *v in @[playback, space]) {
            NSDictionary *options = [v valueForKeyPath:@"spaceOptions.values"];
            NSCAssert([[v valueForKey:@"backgroundStyle"] integerValue] == 6, @"Planets survives restart");
            NSCAssert([[v valueForKey:@"randomDirections"] boolValue], @"Random directions survive restart");
            NSCAssert([options[@"HideSquids"] boolValue], @"Planets-only playback survives restart");
            NSCAssert([options[@"Motion"] integerValue] == 3 && [options[@"Meteors"] boolValue], @"Collision and meteor options persist");
            NSArray *keys = @[@"Opacity", @"Speed", @"Frequency", @"Scale", @"Stars", @"Brightness", @"ExplosionSpeed"];
            NSCAssert([[options objectsForKeys:keys notFoundMarker:NSNull.null] isEqual:values], @"All space sliders persist");
            NSCAssert(fabs([options[@"Sky"][0] doubleValue]-0.1)<0.001 && fabs([options[@"Starlight"][1] doubleValue]-0.7)<0.001, @"Both colors persist");
        }
        [owner configureSheet];
        [NSApp sendAction:NSSelectorFromString(@"restoreDefaults:") to:owner from:nil];
        NSCAssert(style.indexOfSelectedItem == 0 && !hide.state && !random.state && ![[owner valueForKey:@"meteorButton"] state] && controls[2].integerValue == 3 && controls[6].integerValue == 60, @"Reset includes space");
        [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:owner from:nil];
        [owner configureSheet];
        NSCAssert(style.indexOfSelectedItem == 6 && hide.state && random.state && controls[2].integerValue == 4 && controls[6].integerValue == 37, @"Cancel preserves planet settings");
        [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:owner from:nil];
        [owner configureSheet];
        [[owner valueForKey:@"collisionPopup"] selectItemAtIndex:1];
        [NSApp sendAction:NSSelectorFromString(@"saveSettings:") to:owner from:nil];
        ScreenSaverView *bounce = [[bundle.principalClass alloc] initWithFrame:fresh.bounds isPreview:NO];
        NSCAssert([[bounce valueForKeyPath:@"spaceOptions.motion"] integerValue]==2, @"Bounce saves separately from Explode");
        puts("PASS: rarity, live cross-process refresh, saved Planets/Rain/Snow/density/foreground, all squid controls");
    }
    return 0;
}
