#import <ScreenSaver/ScreenSaver.h>
#import "../Source/SpaceScene.h"

static NSData *Render(NSView *view) {
    NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
    [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
    return [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}

static void Change(NSControl *control) {
    NSCAssert([NSApp sendAction:control.action to:control.target from:control], @"Control is connected");
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:@(argv[1])];
        NSCAssert([bundle load], @"Bundle loads");
        NSString *output = @(argv[2]);
        ScreenSaverView *view = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0,0,1920,1080) isPreview:NO];
        NSWindow *window = [[NSWindow alloc] initWithContentRect:view.bounds styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
        window.contentView = view;
        NSWindow *sheet = view.configureSheet;
        NSPopUpButton *style = [view valueForKey:@"backgroundStylePopup"];
        [style selectItemAtIndex:6];
        Change(style);
        NSPopUpButton *collide = [view valueForKey:@"collisionPopup"];
        NSButton *meteor = [view valueForKey:@"meteorButton"];
        NSSegmentedControl *tabs = [view valueForKey:@"spaceTabs"];
        NSView *panel = [view valueForKey:@"spacePanel"];
        NSCAssert(!panel.hidden && !tabs.hidden && tabs.selectedSegment == 1, @"Planets opens its controls");
        NSCAssert(!collide.enabled && collide.indexOfSelectedItem==0 && !meteor.state, @"Meteors and collisions default off");
        [sheet orderFront:nil];
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.35]];
        [Render(sheet.contentView) writeToFile:[output stringByAppendingPathComponent:@"planet-settings.png"] atomically:YES];
        NSButton *hide = [view valueForKey:@"hideSquidsButton"];
        NSCAssert(hide.superview == panel && !hide.state, @"Hide squids is opt-in on Planets");
        ScreenSaverView *preview = [view valueForKey:@"settingsPreview"];
        NSData *visible = Render(preview);
        hide.state = NSControlStateValueOn;
        Change(hide);
        NSCAssert([[preview valueForKeyPath:@"spaceOptions.hideSquids"] boolValue] &&
                  ![[view valueForKeyPath:@"spaceOptions.hideSquids"] boolValue], @"Hide only affects the draft until Save");
        NSCAssert(![visible isEqual:Render(preview)], @"Preview hides the squid layer immediately");
        [Render(sheet.contentView) writeToFile:[output stringByAppendingPathComponent:@"hide-squids.png"] atomically:YES];
        hide.state = NSControlStateValueOff;
        Change(hide);
        NSCAssert([visible isEqual:Render(preview)], @"Showing squids again preserves the scene");
        NSButton *random = [view valueForKey:@"randomDirectionsButton"];
        NSButton *angle = [view valueForKey:@"angleButton"];
        NSCAssert(!random.state && angle.enabled && angle.state, @"Shared directions by default");
        random.state = YES;
        Change(random);
        NSCAssert(!angle.enabled && ![[view valueForKey:@"invertHorizontalButton"] isEnabled]
                  && ![[view valueForKey:@"invertVerticalButton"] isEnabled], @"Random overrides shared controls");
        NSCAssert([[preview valueForKey:@"randomDirections"] boolValue] && ![[view valueForKey:@"randomDirections"] boolValue],
                  @"Direction changes stay in the preview");
        [Render(sheet.contentView) writeToFile:[output stringByAppendingPathComponent:@"random-directions.png"] atomically:YES];
        random.state = NO;
        Change(random);
        NSCAssert(angle.enabled && angle.state, @"Diagonal preference retained");
        tabs.selectedSegment = 0;
        Change(tabs);
        NSCAssert(panel.hidden && ![[view valueForKey:@"countSlider"] isHidden], @"Squid controls still available");
        tabs.selectedSegment = 1;
        Change(tabs);
        NSPopUpButton *direction = [view valueForKey:@"orbitPopup"];
        [direction selectItemAtIndex:1];
        Change(direction);
        GSSpaceOptions *draft = [view valueForKeyPath:@"settingsPreview.spaceOptions"];
        GSSpaceOptions *options = [view valueForKey:@"spaceOptions"];
        NSCAssert(collide.enabled && draft.motion == GSOrbitIndependent, @"Random drift without contact");
        [collide selectItemAtIndex:1];
        Change(collide);
        NSCAssert(draft.motion==GSOrbitBounce, @"Bounce is still available");
        NSSlider *rate = [view valueForKey:@"spaceSliders"][6];
        NSButton *demoButton = [view valueForKey:@"previewImpactButton"];
        NSCAssert(rate.hidden && !demoButton.hidden, @"Bounce has a preview without the speed slider");
        Change(demoButton);
        [collide selectItemAtIndex:2];
        meteor.state = YES;
        Change(collide);
        NSCAssert(draft.motion == GSOrbitExplode && draft.meteors && !options.meteors, @"Draft is isolated");
        NSCAssert(!demoButton.hidden && !rate.hidden && rate.integerValue==60, @"Explosion speed default");
        rate.integerValue=25;
        Change(rate);
        NSCAssert(draft.explosionSpeed==25 && options.explosionSpeed==60, @"Only preview changes");
        rate.integerValue=60;
        Change(rate);
        [Render(sheet.contentView) writeToFile:[output stringByAppendingPathComponent:@"collisions.png"] atomically:YES];
        Change(demoButton);
        [direction selectItemAtIndex:0];
        Change(direction);
        NSCAssert(collide.indexOfSelectedItem==0 && !collide.enabled && draft.motion == GSOrbitTogether, @"Shared direction clears collisions");
        [NSApp sendAction:NSSelectorFromString(@"cancelSettings:") to:view from:nil];

        [view setValue:@6 forKey:@"backgroundStyle"];
        [view setValue:@303 forKey:@"deepSeed"];
        NSData *school = Render(view);
        [school writeToFile:[output stringByAppendingPathComponent:@"planets.png"] atomically:YES];
        options.hideSquids = YES;
        NSData *spaceOnly = Render(view);
        NSCAssert(![spaceOnly isEqual:school], @"Playback hides squids");
        [spaceOnly writeToFile:[output stringByAppendingPathComponent:@"planets-only.png"] atomically:YES];
        [view setValue:@0 forKey:@"backgroundStyle"];
        NSData *solid = Render(view);
        options.hideSquids = NO;
        NSCAssert([solid isEqual:Render(view)], @"Other environments ignore Hide squids");
        [view setValue:@6 forKey:@"backgroundStyle"];
        NSCAssert([school isEqual:Render(view)], @"Toggling preserves the school");
        NSMutableArray *swimmers = [view valueForKey:@"squids"];
        NSArray *saved = [swimmers copy];
        [swimmers removeAllObjects];
        NSCAssert([spaceOnly isEqual:Render(view)], @"Hidden playback matches a scene with no squids");
        [swimmers addObjectsFromArray:saved];
        options.meteors = YES;
        GSSpaceScene *scene = [view valueForKey:@"scene"];
        [scene advance:0 size:view.bounds.size options:options];
        [scene advance:6 size:view.bounds.size options:options];
        [Render(view) writeToFile:[output stringByAppendingPathComponent:@"meteor.png"] atomically:YES];
        options.meteors = NO;
        [[view valueForKey:@"squids"] removeAllObjects];
        [view setFrameSize:NSMakeSize(640,360)];
        NSData *sky = Render(view);
        options.opacity = 0;
        NSData *stars = Render(view);
        NSCAssert(![sky isEqual:stars], @"Planets visible over zero-opacity environment");
        [scene advance:1 size:view.bounds.size options:options];
        NSCAssert(![stars isEqual:Render(view)], @"Stars twinkle");
        options.stars = 0;
        NSData *blank = Render(view);
        options.stars = 100;
        options.brightness = 0;
        NSCAssert([blank isEqual:Render(view)], @"Star count and brightness independently reach zero");
        options.meteors = YES;
        Render(view);
        [scene advance:5 size:view.bounds.size options:options];
        NSCAssert(![blank isEqual:Render(view)], @"Meteor crosses empty sky");
        [scene advance:8 size:view.bounds.size options:options];
        NSCAssert([blank isEqual:Render(view)], @"Meteor clears");
        options.meteors = NO;
        options.opacity = 100;
        options.speed = 0;
        NSData *still = Render(view);
        [scene advance:2 size:view.bounds.size options:options];
        NSCAssert([still isEqual:Render(view)], @"Paused drift stays still");
        options.speed = 100;
        [scene advance:2 size:view.bounds.size options:options];
        NSCAssert(![still isEqual:Render(view)], @"Worlds drift");
        options.motion=GSOrbitExplode;
        options.stars=0;
        [view setValue:nil forKey:@"scene"];
        [view setValue:@2467 forKey:@"deepSeed"];
        NSData *before=Render(view);
        NSCAssert(![before isEqual:still], @"A fresh seed changes the visible planets");
        scene=[view valueForKey:@"scene"];
        for (int i=0;i<311;i++) [scene advance:1.0/30 size:view.bounds.size options:options];
        NSData *impact=Render(view);
        [impact writeToFile:[output stringByAppendingPathComponent:@"impact.png"] atomically:YES];
        [scene advance:1 size:view.bounds.size options:options];
        NSCAssert(![impact isEqual:Render(view)], @"Fractures move during an impact");
        [scene previewImpact];
        [scene advance:0.49*100/options.explosionSpeed size:view.bounds.size options:options];
        NSBitmapImageRep *hot=[NSBitmapImageRep imageRepWithData:Render(view)];
        int fire=0;
        for (int y=hot.pixelsHigh/3;y<hot.pixelsHigh*2/3;y+=4)
            for (int x=hot.pixelsWide/3;x<hot.pixelsWide*2/3;x+=4) {
                NSColor *c=[[hot colorAtX:x y:y] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
                if (c.redComponent>0.75 && c.redComponent>c.greenComponent*1.35 && c.blueComponent<0.3) fire++;
            }
        NSCAssert(fire>80, @"Visible red and orange heat reaches planet interiors");
        puts("PASS: planet settings, motion choices, twinkling, meteor timing, opacity and drift");
    }
    return 0;
}
