#import <Cocoa/Cocoa.h>
#import "SpaceScene.h"
#import <QuartzCore/QuartzCore.h>
#import <ScreenSaver/ScreenSaver.h>

// Stable random samples keep particles smooth between frames, with a new
// position and brightness each time a particle finishes its fade cycle.
static CGFloat DeepRandom(uint64_t seed) {
    seed += 0x9e3779b97f4a7c15ULL;
    seed = (seed ^ (seed >> 30)) * 0xbf58476d1ce4e5b9ULL;
    seed = (seed ^ (seed >> 27)) * 0x94d049bb133111ebULL;
    seed ^= seed >> 31;
    return (CGFloat)(seed >> 11) / 9007199254740992.0;
}

// Accept grouped numbers without NSString's prefix-only integer conversion.
@interface GlowSquidChanceField : NSTextField
@property(nonatomic) NSInteger fallbackDenominator;
@end
@implementation GlowSquidChanceField
- (NSInteger)integerValue {
    NSString *text = self.stringValue;
    NSMutableString *digits = [NSMutableString string];
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if (c >= '0' && c <= '9') [digits appendFormat:@"%C", c];
        else if (c != ',' && c != '.' && ![[NSCharacterSet whitespaceAndNewlineCharacterSet] characterIsMember:c])
            return self.fallbackDenominator;
    }
    return digits.length && digits.longLongValue > 0 ? MIN(digits.longLongValue, 100000000) : self.fallbackDenominator;
}
@end

@interface GlowSquidParticle : NSObject
@property(nonatomic) CGFloat x;
@property(nonatomic) CGFloat y;
@property(nonatomic) CGFloat depth;
@property(nonatomic) CGFloat size;
@property(nonatomic) CGFloat speed;
@property(nonatomic) CGFloat headingX, headingY, rotation;
@property(nonatomic) BOOL crossesWidth;

@property(nonatomic) CGFloat phase;
@property(nonatomic) CGFloat wave;
@property(nonatomic) CGFloat animationRate;
@property(nonatomic) CGFloat strokeDistance;
@property(nonatomic) BOOL regular;
@property(nonatomic) BOOL rainbow;
@end

@implementation GlowSquidParticle
@end

typedef NS_ENUM(NSInteger, GlowSquidMotionStyle) {
    GlowSquidMotionStyleSmooth = 0,
    GlowSquidMotionStyleOriginal = 1,
};

typedef NS_ENUM(NSInteger, GlowSquidEnvironmentStyle) {
    GlowSquidEnvironmentSolid = 0,
    GlowSquidEnvironmentOldWater,
    GlowSquidEnvironmentNewWater,
    GlowSquidEnvironmentDeep,
    GlowSquidEnvironmentRain,
    GlowSquidEnvironmentSnow,
    GlowSquidEnvironmentPlanets,
};

@interface GoldenGateGlowSquidViewV301 : ScreenSaverView <NSWindowDelegate, NSTextFieldDelegate>
@property(nonatomic, strong) NSImage *atlas;
@property(nonatomic, strong) NSImage *rainbowAtlas;
@property(nonatomic, strong) NSMutableArray<GlowSquidParticle *> *squids;
@property(nonatomic) NSTimeInterval elapsed;
@property(nonatomic) NSTimeInterval lastFrameTime;
@property(nonatomic) NSTimeInterval lastPreferenceRefresh;
@property(nonatomic) NSInteger regularSquidChanceDenominator;
@property(nonatomic) NSInteger rainbowSquidChanceDenominator;
@property(nonatomic) BOOL rainbowEnabled;
@property(nonatomic) NSInteger baseSquidCount;
@property(nonatomic) CGFloat maximumSquidSizePercent;
@property(nonatomic) CGFloat speedPercent;
@property(nonatomic) GlowSquidMotionStyle motionStyle;
@property(nonatomic) BOOL angleEnabled;
@property(nonatomic) BOOL randomDirections;
@property(nonatomic) BOOL invertHorizontal;
@property(nonatomic) BOOL invertVertical;
@property(nonatomic, strong) NSWindow *settingsSheet;
@property(nonatomic, strong) NSViewController *settingsViewController;
@property(nonatomic, strong) ScreenSaverView *settingsPreview;
@property(nonatomic, strong) NSButton *smoothMotionButton;
@property(nonatomic, strong) NSButton *originalMotionButton;
@property(nonatomic, strong) NSButton *angleButton;
@property(nonatomic, strong) NSButton *randomDirectionsButton;
@property(nonatomic, strong) NSButton *invertHorizontalButton;
@property(nonatomic, strong) NSButton *invertVerticalButton;
@property(nonatomic, strong) NSSlider *countSlider;
@property(nonatomic, strong) NSTextField *countValueLabel;
@property(nonatomic, strong) NSSlider *sizeSlider;
@property(nonatomic, strong) NSTextField *sizeValueLabel;
@property(nonatomic, strong) NSSlider *speedSlider;
@property(nonatomic, strong) NSTextField *speedValueLabel;
@property(nonatomic, strong) NSTextField *chanceField;
@property(nonatomic, strong) NSStepper *chanceStepper;
@property(nonatomic, strong) NSTextField *rainbowChanceField;
@property(nonatomic, strong) NSStepper *rainbowChanceStepper;
@property(nonatomic, strong) NSButton *rainbowEnableButton;
@property(nonatomic) GlowSquidEnvironmentStyle backgroundStyle;
@property(nonatomic) BOOL needsDepthSort;
@property(nonatomic, strong) NSArray<GlowSquidParticle *> *drawOrder;
@property(nonatomic, strong) ScreenSaverDefaults *preferences;
@property(nonatomic) CGFloat backgroundOpacity;
@property(nonatomic) BOOL effectInForeground;
@property(nonatomic) uint64_t deepSeed;
@property(nonatomic) BOOL settingsPreviewOnly;
@property(nonatomic) CGFloat waterTileSize;
@property(nonatomic) CGFloat cachedWaterTileSize;
@property(nonatomic, strong) NSColor *backgroundColor;
@property(nonatomic, strong) NSArray<NSColor *> *waterPatterns;
@property(nonatomic, strong) NSArray<NSBitmapImageRep *> *waterFrames;
@property(nonatomic) NSInteger cachedWaterStyle;
@property(nonatomic, strong) NSColor *cachedWaterColor;
@property(nonatomic, strong) NSPopUpButton *backgroundStylePopup;
@property(nonatomic, strong) NSColorWell *backgroundColorWell;
@property(nonatomic, strong) NSSlider *backgroundOpacitySlider;
@property(nonatomic, strong) NSTextField *backgroundOpacityLabel;
@property(nonatomic, strong) NSSlider *waterTileSizeSlider;
@property(nonatomic, strong) NSTextField *waterTileSizeLabel;
@property(nonatomic, strong) NSTextField *waterTileSizeTitle;
@property(nonatomic, strong) NSButton *foregroundButton;
@property(nonatomic, strong) NSTextField *environmentHint;
@property(nonatomic, strong) GSSpaceOptions *spaceOptions;
@property(nonatomic, strong) GSSpaceScene *scene;
@property(nonatomic, strong) NSButton *previewImpactButton;
@property(nonatomic, strong) NSArray<NSView *> *squidControls, *standardControls, *spaceControls;
@property(nonatomic, strong) NSView *spacePanel;
@property(nonatomic, strong) NSSegmentedControl *spaceTabs;
@property(nonatomic, strong) NSColorWell *skyWell, *starWell;
@property(nonatomic, strong) NSButton *meteorButton, *hideSquidsButton;
@property(nonatomic, strong) NSPopUpButton *collisionPopup;
@property(nonatomic, strong) NSTextField *orbitHint;
@property(nonatomic, strong) NSTextField *explosionTitle;
@property(nonatomic, strong) NSPopUpButton *orbitPopup;
@property(nonatomic, strong) NSArray<NSSlider *> *spaceSliders;
@property(nonatomic, strong) NSArray<NSTextField *> *spaceLabels;
@end

@implementation GoldenGateGlowSquidViewV301

- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview {
    self = [super initWithFrame:frame isPreview:isPreview];
    if (self) {
        self.animationTimeInterval = 1.0 / 30.0;
        self.squids = [NSMutableArray array];
        self.deepSeed = ((uint64_t)arc4random() << 32) | arc4random();
        NSBundle *bundle = [NSBundle bundleForClass:self.class];
        ScreenSaverDefaults *defaults = [ScreenSaverDefaults defaultsForModuleWithName:bundle.bundleIdentifier];
        [defaults registerDefaults:@{
            @"RegularSquidChanceDenominator": @250,
            @"RainbowSquidChanceDenominator": @1000000,
            @"RainbowEnabled": @YES,
            @"SquidCount": @15,
            @"MaximumSquidSizePercent": @8.5,
            @"SpeedPercent": @80.0,
            @"MotionStyle": @(GlowSquidMotionStyleOriginal),
            @"AngleEnabled": @YES,
            @"InvertHorizontal": @NO,
            @"InvertVertical": @NO,
            @"RandomDirections": @NO,
            @"BackgroundStyle": @0,
            @"BackgroundOpacity": @0.0,
            @"EffectInForeground": @NO,
            @"WaterTileSize": @32.0,
            @"BackgroundRed": @0.15,
            @"BackgroundGreen": @0.40,
            @"BackgroundBlue": @0.85,
        }];
        self.preferences = defaults;
        [self readPreferences];
        self.atlas = [[NSImage alloc] initWithContentsOfURL:[bundle URLForResource:@"squids" withExtension:@"png"]];
        // The original PNG is tagged at 96 DPI. Normalize its AppKit point size
        // to its pixel dimensions so each 64x64 atlas cell crops exactly.
        self.atlas.size = NSMakeSize(128.0, 640.0);
        self.rainbowAtlas = [[NSImage alloc] initWithContentsOfURL:[bundle URLForResource:@"rainbow-squids" withExtension:@"png"]];
        self.rainbowAtlas.size = NSMakeSize(1536.0, 640.0);
        [self seedSquidsForSize:frame.size];
    }
    return self;
}

- (BOOL)isOpaque {
    return YES;
}

- (BOOL)hasConfigureSheet {
    return YES;
}

- (CGFloat)randomUnit {
    return (CGFloat)arc4random_uniform(UINT32_MAX) / (CGFloat)UINT32_MAX;
}

- (void)seedSquidsForSize:(NSSize)size {
    [self.squids removeAllObjects];
    [self reconcileSchool:size];
}

- (void)reconcileSchool:(NSSize)size {
    if (size.width <= 0 || size.height <= 0) return;
    CGFloat areaScale = MAX(0.65, MIN(1.65, sqrt(size.width * size.height / (1920.0 * 1080.0))));
    NSUInteger count = (NSUInteger)lrint(self.baseSquidCount * areaScale);
    while (self.squids.count > count) [self.squids removeLastObject];
    for (GlowSquidParticle *squid in self.squids) [self updateSize:squid forSize:size];
    while (self.squids.count < count) {
        GlowSquidParticle *squid = [[GlowSquidParticle alloc] init];
        [self randomizeSquid:squid forSize:size entering:NO];
        [self.squids addObject:squid];
    }
    self.needsDepthSort = YES;
}

// Changing displays or dragging the size slider preserves each swimmer's depth.
- (void)updateSize:(GlowSquidParticle *)squid forSize:(NSSize)size {
    CGFloat shortSide = MIN(size.width, size.height);
    CGFloat depth = squid.depth;
    CGFloat visualDepth = depth - 0.10 * pow(depth, 6.0);
    CGFloat side = 24.0 + visualDepth * shortSide * self.maximumSquidSizePercent / 100.0;
    squid.size = squid.rainbow ? MAX(side * 1.15, shortSide * 0.065) : side;
}

- (void)orientSquid:(GlowSquidParticle *)squid dx:(CGFloat)dx dy:(CGFloat)dy {
    CGFloat length = hypot(dx, dy);
    squid.headingX = dx / length;
    squid.headingY = dy / length;
    // The head in the source atlas points down and to the left.
    squid.rotation = atan2(dy, dx) - atan2(-0.35, -1.0);
}

- (void)choosePath:(GlowSquidParticle *)squid size:(NSSize)size entering:(BOOL)entering {
    // Pick two points on opposite edges. Extend the line just far enough
    // that even a rotated sprite starts completely outside the view.
    uint32_t edge = arc4random_uniform(4);
    BOOL across = edge < 2;
    BOOL positive = (edge & 1) == 0;
    CGFloat span = across ? size.width : size.height;
    CGFloat breadth = across ? size.height : size.width;
    CGFloat start = (0.04 + 0.92 * [self randomUnit]) * breadth;
    CGFloat end = (0.04 + 0.92 * [self randomUnit]) * breadth;
    CGFloat delta = positive ? span : -span;
    squid.crossesWidth = across;
    [self orientSquid:squid dx:across ? delta : end-start dy:across ? end-start : delta];
    CGFloat t = entering ? -0.75 * squid.size / span : 0.07 + 0.86 * [self randomUnit];
    CGFloat along = (positive ? t : 1.0 - t) * span;
    CGFloat cross = start + t * (end - start);
    squid.x = (across ? along : cross) - squid.size * 0.5;
    squid.y = (across ? cross : along) - squid.size * 0.5;
}

- (void)randomizeSquid:(GlowSquidParticle *)squid forSize:(NSSize)size entering:(BOOL)entering {
    CGFloat depth = pow([self randomUnit], 1.55);
    squid.depth = depth;
    self.needsDepthSort = YES;
    squid.speed = 26.0 + depth * 94.0;
    squid.phase = [self randomUnit] * 10.0;
    squid.wave = [self randomUnit] * M_PI * 2.0;
    // Original mode keeps these values for the full pass. Animation timing
    // and stroke length are deliberately independent, as in a loose school
    // of swimmers rather than a synchronized loop.
    squid.animationRate = 0.45 + [self randomUnit] * 0.90;
    // Perspective-weight travel strongly enough to read relative to body
    // size: deepest-background squids sample about 4%-8%, foreground squids
    // approach 13%-17%, with random, smoothly blended ranges in between.
    // A small depth^4 addition shifts both bounds together only at the very
    // front, increasing large-squid averages without changing their random
    // spread or disturbing the now-correct background distances.
    CGFloat foregroundBoost = pow(depth, 4.0) * 0.010;
    CGFloat minimumStrokeFraction = 0.040 + depth * 0.040 + pow(depth, 3.0) * 0.040 + foregroundBoost;
    CGFloat maximumStrokeFraction = 0.080 + depth * 0.080 + foregroundBoost;
    squid.strokeDistance = MIN(size.width, size.height)
        * (minimumStrokeFraction + [self randomUnit] * (maximumStrokeFraction - minimumStrokeFraction));
    uint32_t rainbowDenominator = (uint32_t)MIN(MAX(self.rainbowSquidChanceDenominator, 1), UINT32_MAX);
    BOOL sample = self.settingsPreviewOnly && (self.squids.count == 0 || squid == self.squids.firstObject);
    squid.rainbow = self.rainbowEnabled && (sample || arc4random_uniform(rainbowDenominator) == 0);
    uint32_t regularDenominator = (uint32_t)MIN(MAX(self.regularSquidChanceDenominator, 1), UINT32_MAX);
    squid.regular = !squid.rainbow && arc4random_uniform(regularDenominator) == 0;
    if (squid.rainbow) {
        // The rare pass is intentionally easier to notice: its custom sprite
        // is wider, and both motion styles run it at 55% of normal speed.
        squid.speed *= 0.55;
        squid.animationRate *= 0.55;
    }
    [self updateSize:squid forSize:size];
    if (self.randomDirections) {
        [self choosePath:squid size:size entering:entering];
        return;
    }
    if (!entering && self.settingsPreviewOnly) {
        // The small preview should start with visible sprites, including its sample.
        squid.x = [self randomUnit] * MAX(0, size.width - squid.size);
        squid.y = [self randomUnit] * MAX(0, size.height - squid.size);
        return;
    }
    if (!entering) {
        squid.x = [self randomUnit] * (size.width + squid.size * 2.0) - squid.size;
        squid.y = [self randomUnit] * (size.height + squid.size * 0.7) - squid.size * 0.35;
        return;
    }

    // Diagonal swimmers enter from either incoming edge. This is especially
    // important on wide displays, where side-only spawning leaves the top
    // conspicuously empty. Reversing an axis also reverses its incoming edge.
    BOOL enterFromVerticalEdge = self.angleEnabled && [self randomUnit] < 0.45;
    CGFloat margin = squid.size * (0.3 + [self randomUnit]);
    if (enterFromVerticalEdge) {
        squid.x = [self randomUnit] * (size.width + squid.size) - squid.size * 0.5;
        squid.y = self.invertVertical ? -margin - squid.size : size.height + margin;
    } else {
        squid.x = self.invertHorizontal ? -margin - squid.size : size.width + margin;
        squid.y = [self randomUnit] * (size.height + squid.size * 0.7) - squid.size * 0.35;
    }
}

- (void)setFrameSize:(NSSize)newSize {
    NSSize oldSize = self.frame.size;
    [super setFrameSize:newSize];
    if (!self.squids || NSEqualSizes(newSize, oldSize) || newSize.width <= 0 || newSize.height <= 0) return;
    if (oldSize.width <= 0.0 || oldSize.height <= 0.0) {
        // Golden Gate's full-screen host initializes legacy savers at 0x0,
        // then supplies the display size. Spawn only after that real size exists.
        [self seedSquidsForSize:newSize];
    } else {
        CGFloat sx = newSize.width / oldSize.width;
        CGFloat sy = newSize.height / oldSize.height;
        CGFloat strokeScale = MIN(newSize.width, newSize.height) / MIN(oldSize.width, oldSize.height);
        for (GlowSquidParticle *squid in self.squids) {
            if (self.randomDirections) {
                CGFloat half = squid.size * 0.5;
                [self updateSize:squid forSize:newSize];
                squid.x = (squid.x + half) * sx - squid.size * 0.5;
                squid.y = (squid.y + half) * sy - squid.size * 0.5;
                [self orientSquid:squid dx:squid.headingX * sx dy:squid.headingY * sy];
            } else {
                squid.x *= sx;
                squid.y *= sy;
            }
            squid.strokeDistance *= strokeScale;
        }
        [self reconcileSchool:newSize];
    }
}

- (void)startAnimation {
    if (!self.settingsPreviewOnly) {
        [self reloadPlaybackPreferences];
        self.scene = nil;
        self.deepSeed = ((uint64_t)arc4random() << 32) | arc4random();
    }
    self.lastFrameTime = CACurrentMediaTime();
    [super startAnimation];
}

- (void)reloadPlaybackPreferences {
    self.lastPreferenceRefresh = CACurrentMediaTime();
    [self.preferences synchronize];
    [self readPreferences];
}

- (void)readPreferences {
    ScreenSaverDefaults *defaults = self.preferences;
    BOOL oldRainbow = self.rainbowEnabled;
    NSInteger oldRainbowChance = self.rainbowSquidChanceDenominator;
    NSInteger oldRegularChance = self.regularSquidChanceDenominator;
    self.spaceOptions = [[GSSpaceOptions alloc] initWithValues:[defaults dictionaryForKey:@"SpaceOptions"]];
    self.backgroundStyle = MIN(MAX([defaults integerForKey:@"BackgroundStyle"], 0), GlowSquidEnvironmentPlanets);
    self.effectInForeground = [defaults boolForKey:@"EffectInForeground"];
    self.backgroundOpacity = MIN(MAX([defaults doubleForKey:@"BackgroundOpacity"], 0), 1);
    self.waterTileSize = MIN(MAX([defaults doubleForKey:@"WaterTileSize"], 20), 240);
    self.backgroundColor = [NSColor colorWithSRGBRed:MIN(MAX([defaults doubleForKey:@"BackgroundRed"], 0), 1)
        green:MIN(MAX([defaults doubleForKey:@"BackgroundGreen"], 0), 1)
        blue:MIN(MAX([defaults doubleForKey:@"BackgroundBlue"], 0), 1) alpha:1];
    self.rainbowSquidChanceDenominator = MAX(1, [defaults integerForKey:@"RainbowSquidChanceDenominator"]);
    self.rainbowEnabled = [defaults boolForKey:@"RainbowEnabled"];
    NSInteger count = MIN(MAX([defaults integerForKey:@"SquidCount"], 4), 40);
    CGFloat maximumSize = MIN(MAX([defaults doubleForKey:@"MaximumSquidSizePercent"], 8), 18);
    BOOL rebuild = count != self.baseSquidCount || fabs(maximumSize - self.maximumSquidSizePercent) > 0.01;
    self.baseSquidCount = count;
    self.maximumSquidSizePercent = maximumSize;
    CGFloat oldSpeed = self.speedPercent;
    GlowSquidMotionStyle oldStyle = self.motionStyle;
    self.speedPercent = MIN(MAX([defaults doubleForKey:@"SpeedPercent"], 40), 160);
    self.motionStyle = [defaults integerForKey:@"MotionStyle"] == GlowSquidMotionStyleOriginal
        ? GlowSquidMotionStyleOriginal : GlowSquidMotionStyleSmooth;
    self.regularSquidChanceDenominator = MAX(1, [defaults integerForKey:@"RegularSquidChanceDenominator"]);
    self.angleEnabled = [defaults boolForKey:@"AngleEnabled"];
    self.invertHorizontal = [defaults boolForKey:@"InvertHorizontal"];
    self.invertVertical = [defaults boolForKey:@"InvertVertical"];
    BOOL oldRandomDirections = self.randomDirections;
    self.randomDirections = [defaults boolForKey:@"RandomDirections"];
    if (self.squids.count == 0) return;
    if (oldRandomDirections != self.randomDirections || oldRainbow != self.rainbowEnabled ||
        oldRegularChance != self.regularSquidChanceDenominator ||
        (self.rainbowEnabled && oldRainbowChance != self.rainbowSquidChanceDenominator)) {
        [self seedSquidsForSize:self.bounds.size];
    } else {
        [self preservePhaseFromSpeed:oldSpeed style:oldStyle];
        if (rebuild) [self reconcileSchool:self.bounds.size];
    }
}

- (void)preservePhaseFromSpeed:(CGFloat)oldSpeed style:(GlowSquidMotionStyle)oldStyle {
    if (oldSpeed != self.speedPercent || oldStyle != self.motionStyle) {
        for (GlowSquidParticle *squid in self.squids) {
            CGFloat oldRate = oldStyle == GlowSquidMotionStyleOriginal ? squid.animationRate * oldSpeed / 100 : 0.75 * (squid.rainbow ? 0.55 : 1);
            CGFloat newRate = self.motionStyle == GlowSquidMotionStyleOriginal ? squid.animationRate * self.speedPercent / 100 : 0.75 * (squid.rainbow ? 0.55 : 1);
            CGFloat phase = fmod(squid.phase / 10 + self.elapsed * (oldRate - newRate), 1);
            squid.phase = (phase < 0 ? phase + 1 : phase) * 10;
        }
    }
}

- (CGFloat)strokeDeltaForSquid:(GlowSquidParticle *)squid
               previousElapsed:(NSTimeInterval)previousElapsed
                currentElapsed:(NSTimeInterval)currentElapsed {
    CGFloat cyclesPerSecond = squid.animationRate * (self.speedPercent / 100.0);
    CGFloat phaseOffset = squid.phase / 10.0;
    CGFloat previousCycle = previousElapsed * cyclesPerSecond + phaseOffset;
    CGFloat currentCycle = currentElapsed * cyclesPerSecond + phaseOffset;
    CGFloat previousFraction = previousCycle - floor(previousCycle);
    CGFloat currentFraction = currentCycle - floor(currentCycle);
    CGFloat easedCycles = floor(currentCycle) - floor(previousCycle)
        + pow(currentFraction, 8.0) - pow(previousFraction, 8.0);
    return squid.strokeDistance * easedCycles;
}

- (void)animateOneFrame {
    NSTimeInterval now = CACurrentMediaTime();
    // Apple's miniature preview can stay alive after the Options sheet closes.
    // Also refresh running playback, since another host may save preferences.
    if (!self.settingsPreviewOnly && now - self.lastPreferenceRefresh >= 1.0) {
        [self reloadPlaybackPreferences];
    }
    NSTimeInterval delta = self.lastFrameTime > 0.0 ? MIN(now - self.lastFrameTime, 0.1) : self.animationTimeInterval;
    self.lastFrameTime = now;
    NSTimeInterval previousElapsed = self.elapsed;
    self.elapsed += delta;
    if (self.backgroundStyle == GlowSquidEnvironmentPlanets) {
        [self.scene advance:delta size:self.bounds.size options:self.spaceOptions];
        if (self.spaceOptions.hideSquids) {
            [self setNeedsDisplay:YES];
            return;
        }
    }

    NSSize size = self.bounds.size;
    CGFloat speedScale = self.speedPercent / 100.0;
    for (GlowSquidParticle *squid in self.squids) {
        CGFloat travelDistance = squid.speed * delta * speedScale;
        if (self.motionStyle == GlowSquidMotionStyleOriginal) {
            // Mojang's original shader advances position with phase^8: the
            // sprite animates almost in place, then makes a quick swim stroke.
            // Every completed animation cycle advances this squid by its own
            // fixed stroke distance, independent of how fast it animates.
            travelDistance = [self strokeDeltaForSquid:squid
                                         previousElapsed:previousElapsed
                                          currentElapsed:self.elapsed];
        }
        if (self.randomDirections) {
            squid.x += squid.headingX * travelDistance;
            squid.y += squid.headingY * travelDistance;
            CGFloat center = (squid.crossesWidth ? squid.x : squid.y) + squid.size * 0.5;
            CGFloat span = squid.crossesWidth ? size.width : size.height;
            CGFloat direction = squid.crossesWidth ? squid.headingX : squid.headingY;
            CGFloat margin = squid.size * 0.75;
            if (direction > 0 ? center > span + margin : center < -margin)
                [self randomizeSquid:squid forSize:size entering:YES];
            continue;
        }
        squid.x += (self.invertHorizontal ? 1.0 : -1.0) * travelDistance;
        if (self.angleEnabled) {
            squid.y += (self.invertVertical ? 1.0 : -1.0) * travelDistance * 0.35;
        }
        BOOL exitedHorizontally = self.invertHorizontal
            ? squid.x > size.width + squid.size * 0.25
            : squid.x < -squid.size * 1.25;
        BOOL exitedVertically = self.angleEnabled && (self.invertVertical
            ? squid.y > size.height + squid.size
            : squid.y < -squid.size);
        if (exitedHorizontally || exitedVertically) {
            [self randomizeSquid:squid forSize:size entering:YES];
        }
    }
    [self setNeedsDisplay:YES];
}

- (NSInteger)animationFrameForCyclePhase:(CGFloat)cyclePhase {
    if (cyclePhase < 0.0) cyclePhase += 1.0;
    // The two fully extended poses immediately before the closing pose
    // have 75% of a normal frame's dwell time. The remaining time is
    // redistributed across the cycle, preserving each squid's cadence.
    static const CGFloat frameWeights[10] = {1, 1, 1, 1, 1, 1, 1, 0.75, 0.75, 1};
    CGFloat weightedPhase = cyclePhase * 9.5;
    CGFloat boundary = 0.0;
    for (NSInteger candidate = 0; candidate < 10; candidate++) {
        boundary += frameWeights[candidate];
        if (weightedPhase < boundary) return candidate;
    }
    return 9;
}

- (void)drawBackground:(NSRect)dirtyRect {
    if (self.backgroundStyle == GlowSquidEnvironmentSolid && self.backgroundOpacity > 0) {
        // A solid color over opaque black can be composited once per frame.
        NSColor *color = [self.backgroundColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
        CGFloat alpha = self.backgroundOpacity;
        [[NSColor colorWithSRGBRed:color.redComponent * alpha green:color.greenComponent * alpha
                              blue:color.blueComponent * alpha alpha:1] setFill];
        NSRectFill(dirtyRect);
        return;
    }
    [[NSColor blackColor] setFill];
    NSRectFill(dirtyRect);
    if (!self.effectInForeground && self.backgroundOpacity > 0) [self drawEnvironment:dirtyRect];
}

- (void)drawDeepParticles:(NSRect)dirtyRect {
    NSSize size = self.bounds.size;
    NSUInteger count = [self environmentParticleCount];
    CGFloat pointScale = MAX(0.6, MIN(1.5, MIN(size.width, size.height) / 720.0));
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(context);
    CGContextSetFillColorWithColor(context, self.backgroundColor.CGColor);
    CGContextSetBlendMode(context, kCGBlendModeNormal);
    for (NSUInteger i = 0; i < count; i++) {
        uint64_t slot = self.deepSeed + i * 23;
        NSTimeInterval lifetime = 4.0 + DeepRandom(slot) * 5.0;
        NSTimeInterval time = self.elapsed + DeepRandom(slot + 1) * lifetime;
        uint64_t generation = (uint64_t)floor(time / lifetime);
        CGFloat phase = fmod(time, lifetime) / lifetime;
        uint64_t seed = slot + generation * 997;
        CGFloat fade = sin(phase * M_PI);
        CGFloat alpha = fade * fade * (0.25 + DeepRandom(seed + 2) * 0.65) * self.backgroundOpacity;
        CGFloat side = (1.0 + DeepRandom(seed + 3) * 1.7) * pointScale;
        CGFloat x = DeepRandom(seed + 4) * size.width;
        CGFloat y = DeepRandom(seed + 5) * size.height + (phase - 0.5) * 5 * pointScale;
        NSRect particle = NSMakeRect(round(x), round(y), side, side);
        if (!NSIntersectsRect(NSInsetRect(particle, -side, -side), dirtyRect)) continue;
        CGContextSetAlpha(context, alpha * 0.10);
        CGContextFillRect(context, NSRectToCGRect(NSInsetRect(particle, -side, -side)));
        CGContextSetAlpha(context, alpha);
        CGContextFillRect(context, NSRectToCGRect(particle));
    }
    CGContextRestoreGState(context);
}

- (NSUInteger)environmentParticleCount {
    CGFloat spacing = MAX(20, self.waterTileSize);
    // Ease into the drawing budget so dense settings still differ on large screens.
    CGFloat requested = self.bounds.size.width * self.bounds.size.height * 0.65 / (spacing * spacing);
    if (requested > 1200) requested = 2400 - 1440000 / requested;
    return (NSUInteger)MAX(1, ceil(requested));
}

- (void)drawRain:(NSRect)dirtyRect {
    NSSize size = self.bounds.size;
    CGFloat pointScale = MAX(0.6, MIN(1.5, MIN(size.width, size.height) / 720.0));
    NSUInteger count = [self environmentParticleCount];
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(context);
    CGContextSetFillColorWithColor(context, self.backgroundColor.CGColor);
    CGContextSetBlendMode(context, kCGBlendModeNormal);
    for (NSUInteger i = 0; i < count; i++) {
        uint64_t slot = self.deepSeed + i * 31;
        CGFloat length = (7 + DeepRandom(slot + 1) * 12) * pointScale;
        CGFloat speed = (110 + DeepRandom(slot + 2) * 150) * pointScale;
        CGFloat fallDistance = size.height + length;
        CGFloat traveled = self.elapsed * speed + DeepRandom(slot + 3) * fallDistance;
        uint64_t generation = (uint64_t)floor(traveled / fallDistance);
        CGFloat y = size.height - fmod(traveled, fallDistance);
        CGFloat x = DeepRandom(slot + generation * 997 + 4) * size.width;
        CGFloat alpha = self.backgroundOpacity * (0.30 + DeepRandom(slot + 5) * 0.55);
        NSRect streak = NSMakeRect(round(x), round(y), MAX(1, pointScale), length);
        if (!NSIntersectsRect(streak, dirtyRect)) continue;
        CGContextSetAlpha(context, alpha * 0.20);
        CGContextFillRect(context, NSRectToCGRect(streak));
        CGContextSetAlpha(context, alpha);
        CGContextFillRect(context, CGRectMake(streak.origin.x, streak.origin.y, streak.size.width, length * 0.3));
    }
    CGContextRestoreGState(context);
}

- (void)drawSnow:(NSRect)dirtyRect {
    NSSize size = self.bounds.size;
    if (size.width <= 0 || size.height <= 0) return;
    CGFloat pointScale = MAX(0.6, MIN(1.5, MIN(size.width, size.height) / 720.0));
    NSUInteger count = [self environmentParticleCount];
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(context);
    CGContextSetFillColorWithColor(context, self.backgroundColor.CGColor);
    CGContextSetBlendMode(context, kCGBlendModeNormal);
    for (NSUInteger i = 0; i < count; i++) {
        uint64_t slot = self.deepSeed + i * 43;
        CGFloat depth = DeepRandom(slot + 1);
        CGFloat side = MAX(1, round((1.5 + depth * 3.0) * pointScale));
        CGFloat speed = (15 + depth * 33) * pointScale;
        CGFloat fallDistance = size.height + side * 2;
        CGFloat traveled = self.elapsed * speed + DeepRandom(slot + 2) * fallDistance;
        uint64_t generation = (uint64_t)floor(traveled / fallDistance);
        CGFloat y = size.height + side - fmod(traveled, fallDistance);
        CGFloat sway = sin(self.elapsed * (0.4 + DeepRandom(slot + 3) * 0.5) + DeepRandom(slot + 4) * M_PI * 2);
        CGFloat x = DeepRandom(slot + generation * 997 + 5) * size.width + sway * (6 + depth * 14) * pointScale;
        NSRect flake = NSMakeRect(round(x), round(y), side, side);
        if (!NSIntersectsRect(NSInsetRect(flake, -1, -1), dirtyRect)) continue;
        CGFloat alpha = self.backgroundOpacity * (0.35 + depth * 0.55);
        CGContextSetAlpha(context, alpha);
        if (side >= 4) {
            // Tiny crosses give the larger, nearer flakes a pixel-art shape.
            CGContextFillRect(context, CGRectMake(flake.origin.x + floor(side / 2), flake.origin.y, 1, side));
            CGContextFillRect(context, CGRectMake(flake.origin.x, flake.origin.y + floor(side / 2), side, 1));
        } else {
            CGContextFillRect(context, NSRectToCGRect(flake));
        }
    }
    CGContextRestoreGState(context);
}

- (void)drawEnvironment:(NSRect)dirtyRect {
    if (self.backgroundOpacity <= 0) return;
    if (self.backgroundStyle == GlowSquidEnvironmentDeep) {
        [self drawDeepParticles:dirtyRect];
        return;
    }
    if (self.backgroundStyle == GlowSquidEnvironmentRain) {
        [self drawRain:dirtyRect];
        return;
    }
    if (self.backgroundStyle == GlowSquidEnvironmentSnow) {
        [self drawSnow:dirtyRect];
        return;
    }
    // Only the two water modes can use a cached texture.
    if (self.backgroundStyle != GlowSquidEnvironmentOldWater && self.backgroundStyle != GlowSquidEnvironmentNewWater) return;
    // Cache one tinted tile per animation frame; no pixel processing per tick.
    if (!self.waterFrames || self.cachedWaterStyle != self.backgroundStyle
        || ![self.cachedWaterColor isEqual:self.backgroundColor]) {
        NSString *name = self.backgroundStyle == GlowSquidEnvironmentOldWater ? @"OLD_WATER" : @"NEW_WATER";
        NSURL *url = [[NSBundle bundleForClass:self.class] URLForResource:name withExtension:@"png"];
        NSBitmapImageRep *source = url ? [NSBitmapImageRep imageRepWithData:[NSData dataWithContentsOfURL:url]] : nil;
        NSMutableArray *frames = [NSMutableArray array];
        NSInteger width = source.pixelsWide;
        // Decode indexed/grayscale PNGs into an explicit RGB bitmap first.
        // AppKit's per-pixel color accessor does not handle every PNG palette.
        NSBitmapImageRep *decoded = width > 0 ? [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
            pixelsWide:width pixelsHigh:source.pixelsHigh bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
            isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0] : nil;
        if (decoded) {
            CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
            CGContextRef context = CGBitmapContextCreate(decoded.bitmapData, width, source.pixelsHigh,
                8, decoded.bytesPerRow, space, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
            if (!context) {
                CGColorSpaceRelease(space);
                return;
            }
            CGContextDrawImage(context, CGRectMake(0, 0, width, source.pixelsHigh), source.CGImage);
            CGContextRelease(context);
            CGColorSpaceRelease(space);
            source = decoded;
        }
        if (!decoded) return;
        NSColor *tint = [self.backgroundColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
        for (NSInteger frame = 0; width > 0 && frame < source.pixelsHigh / width; frame++) {
            NSBitmapImageRep *tile = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                pixelsWide:width pixelsHigh:width bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
                isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            for (NSInteger y = 0; y < width; y++) {
                for (NSInteger x = 0; x < width; x++) {
                    unsigned char *pixel = source.bitmapData + (frame * width + y) * source.bytesPerRow + x * 4;
                    unsigned char *out = tile.bitmapData + y * tile.bytesPerRow + x * 4;
                    out[0] = (unsigned char)lrint(tint.redComponent * pixel[0]);
                    out[1] = (unsigned char)lrint(tint.greenComponent * pixel[0]);
                    out[2] = (unsigned char)lrint(tint.blueComponent * pixel[0]);
                    out[3] = pixel[3];
                }
            }
            [frames addObject:tile];
        }
        self.waterFrames = frames;
        self.waterPatterns = nil;
        self.cachedWaterStyle = self.backgroundStyle;
        self.cachedWaterColor = self.backgroundColor;
    }
    // Rescaling tiles reuses the tinted pixels instead of decoding and tinting
    // the whole animation again on every slider movement.
    if (!self.waterPatterns || self.cachedWaterTileSize != self.waterTileSize) {
        NSMutableArray *patterns = [NSMutableArray arrayWithCapacity:self.waterFrames.count];
        for (NSBitmapImageRep *tile in self.waterFrames) {
            NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(self.waterTileSize, self.waterTileSize)];
            [image addRepresentation:tile];
            [patterns addObject:[NSColor colorWithPatternImage:image]];
        }
        self.waterPatterns = patterns;
        self.cachedWaterTileSize = self.waterTileSize;
    }
    if (self.waterPatterns.count == 0) return;
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationNone;
    CGContextSetAlpha(NSGraphicsContext.currentContext.CGContext, self.backgroundOpacity);
    [self.waterPatterns[(NSUInteger)(self.elapsed * 8.0) % self.waterPatterns.count] setFill];
    NSRectFillUsingOperation(dirtyRect, NSCompositingOperationSourceOver);
    [NSGraphicsContext restoreGraphicsState];
}

- (void)drawRect:(NSRect)dirtyRect {
    if (self.backgroundStyle == GlowSquidEnvironmentPlanets) {
        if (!self.scene) self.scene = [[GSSpaceScene alloc] initWithSeed:self.deepSeed];
        [self.scene advance:0 size:self.bounds.size options:self.spaceOptions];
        [self.scene drawInBounds:self.bounds options:self.spaceOptions];
        if (self.atlas && !self.spaceOptions.hideSquids) [self drawSquids:dirtyRect];
        return;
    }
    [self drawBackground:dirtyRect];
    if (self.atlas) [self drawSquids:dirtyRect];
    if (self.effectInForeground && self.backgroundStyle != GlowSquidEnvironmentSolid) [self drawEnvironment:dirtyRect];
}

- (void)drawSquids:(NSRect)dirtyRect {

    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationNone;
    if (self.needsDepthSort || self.drawOrder.count != self.squids.count) {
        self.drawOrder = [self.squids sortedArrayUsingComparator:^NSComparisonResult(GlowSquidParticle *a, GlowSquidParticle *b) {
            if (a.size < b.size) return NSOrderedAscending;
            if (a.size > b.size) return NSOrderedDescending;
            return NSOrderedSame;
        }];
        self.needsDepthSort = NO;
    }
    NSInteger rainbowPhase = ((NSInteger)floor(self.elapsed * 10.0)) % 24;
    NSDictionary *hints = @{NSImageHintInterpolation: @(NSImageInterpolationNone)};
    for (GlowSquidParticle *squid in self.drawOrder) {
        CGFloat cyclesPerSecond = self.motionStyle == GlowSquidMotionStyleOriginal
            ? squid.animationRate * (self.speedPercent / 100.0)
            : 0.75 * (squid.rainbow ? 0.55 : 1.0);
        CGFloat cyclePhase = fmod(self.elapsed * cyclesPerSecond + squid.phase / 10.0, 1.0);
        NSInteger frame = [self animationFrameForCyclePhase:cyclePhase];
        CGFloat bob = self.motionStyle == GlowSquidMotionStyleSmooth && self.angleEnabled && !self.randomDirections
            ? sin(self.elapsed * 0.65 + squid.wave) * squid.size * 0.08
            : 0.0;
        NSImage *spriteAtlas = squid.rainbow ? self.rainbowAtlas : self.atlas;
        CGFloat sourceWidth = 64.0;
        CGFloat sourceX = squid.rainbow ? rainbowPhase * 64.0 : (squid.regular ? 64.0 : 0.0);
        NSRect source = NSMakeRect(sourceX, (9 - frame) * 64.0, sourceWidth, 64.0);
        NSRect destination = NSMakeRect(round(squid.x), round(squid.y + bob), round(squid.size), round(squid.size));
        CGFloat padding = self.randomDirections ? squid.size * 0.21 : 0;
        if (!NSIntersectsRect(NSInsetRect(destination, -padding, -padding), dirtyRect)) continue;
        BOOL transform = self.randomDirections || self.invertHorizontal || self.invertVertical;
        if (transform) {
            [NSGraphicsContext saveGraphicsState];
            NSAffineTransform *orientation = [NSAffineTransform transform];
            [orientation translateXBy:NSMidX(destination) yBy:NSMidY(destination)];
            if (self.randomDirections) {
                [orientation rotateByRadians:squid.rotation];
            } else {
                [orientation scaleXBy:self.invertHorizontal ? -1.0 : 1.0
                                  yBy:self.invertVertical ? -1.0 : 1.0];
            }
            [orientation translateXBy:-NSMidX(destination) yBy:-NSMidY(destination)];
            [orientation concat];
        }
        [spriteAtlas drawInRect:destination
                     fromRect:source
                    operation:NSCompositingOperationSourceOver
                     fraction:1.0
               respectFlipped:YES
                        hints:hints];
        if (transform) [NSGraphicsContext restoreGraphicsState];
    }
}

- (void)showSpaceControls:(id)sender {
    BOOL planets = self.backgroundStylePopup.indexOfSelectedItem == GlowSquidEnvironmentPlanets;
    BOOL spaceTab = planets && self.spaceTabs.selectedSegment == 1;
    self.spaceTabs.hidden = !planets;
    self.spacePanel.hidden = !spaceTab;
    for (NSView *control in self.squidControls) control.hidden = spaceTab;
    for (NSView *control in self.standardControls) control.hidden = planets;
    for (NSView *control in self.spaceControls) control.hidden = !planets;
    if (!spaceTab) [self.starWell deactivate];
    if (!planets) [self.skyWell deactivate];
    if (planets) [self.backgroundColorWell deactivate];
}

- (void)previewImpact:(id)sender {
    GoldenGateGlowSquidViewV301 *preview=(GoldenGateGlowSquidViewV301 *)self.settingsPreview;
    if (!preview.scene) preview.scene = [[GSSpaceScene alloc] initWithSeed:preview.deepSeed];
    [preview.scene advance:0 size:preview.bounds.size options:preview.spaceOptions];
    [preview.scene previewImpact];
    [preview setNeedsDisplay:YES];
}

- (void)buildSpaceControls:(NSView *)content {
    self.spaceTabs = [NSSegmentedControl segmentedControlWithLabels:@[@"Squids", @"Planets"]
        trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(showSpaceControls:)];
    self.spaceTabs.frame = NSMakeRect(654, 615, 220, 30);
    [self.spaceTabs setAccessibilityLabel:@"Customize squids or planets"];
    self.spacePanel = [[NSView alloc] initWithFrame:NSMakeRect(458, 60, 416, 584)];
    [content addSubview:self.spacePanel];
    [content addSubview:self.spaceTabs];
    NSView *panel = self.spacePanel;
    NSTextField *(^label)(NSView *, NSString *, CGFloat, CGFloat, CGFloat) =
        ^NSTextField *(NSView *parent, NSString *text, CGFloat x, CGFloat y, CGFloat width) {
        NSTextField *l = [NSTextField labelWithString:text];
        l.frame = NSMakeRect(x,y,width,22);
        [parent addSubview:l];
        return l;
    };
    NSFont *heading = [NSFont boldSystemFontOfSize:14];
    label(panel, @"Planets", 0, 557, 160).font = heading;
    label(panel, @"Direction", 0, 504, 120);
    self.orbitPopup = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(138,500,278,30) pullsDown:NO];
    [self.orbitPopup addItemsWithTitles:@[@"Drift together", @"Random directions"]];
    self.orbitPopup.target = self;
    self.orbitPopup.action = @selector(backgroundChanged:);
    [self.orbitPopup setAccessibilityLabel:@"Planet direction"];
    [panel addSubview:self.orbitPopup];
    label(panel, @"On collision", 0, 464, 120);
    self.collisionPopup = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(138,460,150,30) pullsDown:NO];
    [self.collisionPopup addItemsWithTitles:@[@"Pass through", @"Bounce", @"Explode"]];
    self.collisionPopup.target = self;
    self.collisionPopup.action = @selector(backgroundChanged:);
    [self.collisionPopup setAccessibilityLabel:@"On collision"];
    [panel addSubview:self.collisionPopup];
    self.previewImpactButton = [NSButton buttonWithTitle:@"Preview impact" target:self action:@selector(previewImpact:)];
    self.previewImpactButton.frame = NSMakeRect(292,459,124,31);
    [panel addSubview:self.previewImpactButton];
    self.orbitHint = label(panel, @"", 0, 433, 416);
    self.orbitHint.textColor = NSColor.secondaryLabelColor;
    self.orbitHint.font = [NSFont systemFontOfSize:11];
    NSBox *line = [[NSBox alloc] initWithFrame:NSMakeRect(0,294,416,1)];
    line.boxType=NSBoxSeparator;
    [panel addSubview:line];
    label(panel, @"Stars", 0, 252, 180).font = heading;
    label(panel, @"Star color", 0, 125, 123);
    self.starWell = [[NSColorWell alloc] initWithFrame:NSMakeRect(338,122,78,28)];
    self.starWell.target=self;
    self.starWell.action=@selector(backgroundChanged:);
    [self.starWell setAccessibilityLabel:@"Star color"];
    [panel addSubview:self.starWell];
    self.meteorButton=[NSButton checkboxWithTitle:@"Occasional meteors" target:self action:@selector(backgroundChanged:)];
    self.meteorButton.frame=NSMakeRect(0,65,416,26);
    [panel addSubview:self.meteorButton];
    NSTextField *note=label(panel, @"Small streaks of light cross the sky about once a minute.",0,39,416);
    note.textColor=NSColor.secondaryLabelColor;
    note.font=[NSFont systemFontOfSize:11];

    self.hideSquidsButton = [NSButton checkboxWithTitle:@"Hide squids" target:self action:@selector(backgroundChanged:)];
    self.hideSquidsButton.frame = NSMakeRect(0, 2, 180, 26);
    self.hideSquidsButton.toolTip = @"Hide all squids in Planets only. Other environments keep your squid settings.";
    [panel addSubview:self.hideSquidsButton];

    NSTextField *sky=label(content, @"Sky",268,166,65);
    self.skyWell=[[NSColorWell alloc] initWithFrame:self.backgroundColorWell.frame];
    self.skyWell.target=self;
    self.skyWell.action=@selector(backgroundChanged:);
    [self.skyWell setAccessibilityLabel:@"Sky color"];
    [content addSubview:self.skyWell];
    NSMutableArray *left=[NSMutableArray arrayWithObjects:sky,self.skyWell,nil];
    NSMutableArray *sliders=[NSMutableArray array], *values=[NSMutableArray array];
    NSArray *titles=@[@"Planet opacity",@"Drift speed",@"Planet frequency",@"Average size",@"Star count",@"Brightness",@"Explosion speed"];
    CGFloat rows[]={130,96,389,344,212,167,428};
    NSInteger lo[]={0,0,1,60,0,0,25}, hi[]={100,300,8,140,1600,100,150};
    for (NSUInteger i=0;i<titles.count;i++) {
        NSView *parent=i<2 ? content : panel;
        CGFloat x=i<2 ? 26 : 0, y=rows[i];
        NSTextField *title=label(parent,titles[i],x,y+1,135);
        NSSlider *slider=[NSSlider sliderWithValue:lo[i] minValue:lo[i] maxValue:hi[i] target:self action:@selector(backgroundChanged:)];
        slider.frame=NSMakeRect(i<2 ? 145 : 140,y,i<2 ? 206 : 211,26);
        slider.continuous=YES;
        if (i==6) {
            self.explosionTitle=title;
            slider.toolTip=@"Adjust the heat, breakup and fade together. 100% matches version 30.0.";
        }
        [slider setAccessibilityLabel:titles[i]];
        [parent addSubview:slider];
        NSTextField *value=label(parent,@"",355,y+2,61);
        value.alignment=NSTextAlignmentRight;
        value.font=[NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightMedium];
        [sliders addObject:slider];
        [values addObject:value];
        if (i<2) [left addObjectsFromArray:@[title,slider,value]];
    }
    NSTextField *rateHint=label(panel, @"Approximate arrivals per five minutes. Pausing drift pauses arrivals.",0,310,416);
    rateHint.font=[NSFont systemFontOfSize:11];
    rateHint.textColor=NSColor.secondaryLabelColor;
    self.spaceSliders=sliders;
    self.spaceLabels=values;
    self.spaceControls=left;
}

- (void)loadSpaceOptions:(GSSpaceOptions *)o {
    self.skyWell.color=o.skyColor;
    self.starWell.color=o.starColor;
    [self.orbitPopup selectItemAtIndex:o.motion==GSOrbitTogether ? 0 : 1];
    [self.collisionPopup selectItemAtIndex:MAX(0,o.motion-GSOrbitIndependent)];
    self.meteorButton.state=o.meteors;
    self.hideSquidsButton.state = o.hideSquids ? NSControlStateValueOn : NSControlStateValueOff;
    NSInteger values[]={o.opacity,o.speed,o.frequency,o.scale,o.stars,o.brightness,o.explosionSpeed};
    for (NSUInteger i=0;i<self.spaceSliders.count;i++) self.spaceSliders[i].integerValue=values[i];
    self.spaceTabs.selectedSegment=self.backgroundStylePopup.indexOfSelectedItem==GlowSquidEnvironmentPlanets ? 1 : 0;
}

- (void)updateSpaceOptions:(GSSpaceOptions *)o {
    BOOL random=self.orbitPopup.indexOfSelectedItem==1;
    self.collisionPopup.enabled=random;
    if (!random) [self.collisionPopup selectItemAtIndex:0];
    o.motion=random ? GSOrbitIndependent+self.collisionPopup.indexOfSelectedItem : GSOrbitTogether;
    BOOL exploding = o.motion==GSOrbitExplode;
    self.previewImpactButton.hidden = !exploding && o.motion!=GSOrbitBounce;
    self.orbitHint.hidden = exploding;
    self.explosionTitle.hidden = !exploding;
    self.spaceSliders[6].hidden = !exploding;
    self.spaceLabels[6].hidden = !exploding;
    self.orbitHint.stringValue=!random ? @"Choose random directions to enable collisions." :
        o.motion==GSOrbitBounce ? @"Planets compress gently before they rebound. Rings pass through." :
        @"Planets pass each other without changing course.";
    o.meteors=self.meteorButton.state==NSControlStateValueOn;
    o.hideSquids = self.hideSquidsButton.state == NSControlStateValueOn;
    o.skyColor=[[self.skyWell.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace] colorWithAlphaComponent:1];
    o.starColor=[[self.starWell.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace] colorWithAlphaComponent:1];
    for (NSUInteger i=0;i<self.spaceSliders.count;i++) {
        NSInteger v=lrint(self.spaceSliders[i].doubleValue);
        self.spaceLabels[i].stringValue=[NSString stringWithFormat:@"%ld%@",(long)v,(i==2 || i==4) ? @"" : @"%"];
    }
    o.opacity=lrint(self.spaceSliders[0].doubleValue);
    o.speed=lrint(self.spaceSliders[1].doubleValue);
    o.frequency=lrint(self.spaceSliders[2].doubleValue);
    o.scale=lrint(self.spaceSliders[3].doubleValue);
    o.stars=lrint(self.spaceSliders[4].doubleValue);
    o.brightness=lrint(self.spaceSliders[5].doubleValue);
    o.explosionSpeed=lrint(self.spaceSliders[6].doubleValue);
    [self showSpaceControls:nil];
}

- (void)closeColorWells {
    [self.backgroundColorWell deactivate];
    [self.skyWell deactivate];
    [self.starWell deactivate];
}

- (NSWindow *)configureSheet {
    if (self.settingsSheet) {
        [self loadSettingsControlsFromSavedValues];
        [self.settingsPreview startAnimation];
        return self.settingsSheet;
    }

    NSView *content = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 900, 668)];
    content.wantsLayer = YES;
    content.layer.backgroundColor = [NSColor colorWithWhite:0.145 alpha:1.0].CGColor;
    self.settingsViewController = [[NSViewController alloc] init];
    self.settingsViewController.view = content;
    self.settingsSheet = [[NSWindow alloc] initWithContentRect:content.bounds
                                                    styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                      backing:NSBackingStoreBuffered
                                                        defer:NO];
    self.settingsSheet.contentViewController = self.settingsViewController;
    self.settingsSheet.delegate = self;
    self.settingsSheet.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    self.settingsSheet.title = @"Glow Squids";
    self.settingsSheet.releasedWhenClosed = NO;
    [self.settingsSheet center];

    NSTextField *brandTitle = [NSTextField labelWithString:@"Glow Squids"];
    brandTitle.frame = NSMakeRect(26, 618, 390, 30);
    brandTitle.font = [NSFont boldSystemFontOfSize:21.0];
    [content addSubview:brandTitle];

    NSTextField *brandSubtitle = [NSTextField labelWithString:@"Live preview  ·  Save to apply your changes"];
    brandSubtitle.frame = NSMakeRect(26, 596, 390, 20);
    brandSubtitle.font = [NSFont systemFontOfSize:12.0 weight:NSFontWeightMedium];
    brandSubtitle.textColor = NSColor.secondaryLabelColor;
    [content addSubview:brandSubtitle];

    NSView *previewFrame = [[NSView alloc] initWithFrame:NSMakeRect(26, 390, 390, 196)];
    previewFrame.wantsLayer = YES;
    previewFrame.layer.backgroundColor = NSColor.blackColor.CGColor;
    previewFrame.layer.borderColor = NSColor.separatorColor.CGColor;
    previewFrame.layer.borderWidth = 1.0;
    previewFrame.layer.cornerRadius = 8.0;
    previewFrame.layer.masksToBounds = YES;
    [content addSubview:previewFrame];

    GoldenGateGlowSquidViewV301 *preview = [[GoldenGateGlowSquidViewV301 alloc]
        initWithFrame:NSMakeRect(1, 1, 388, 194) isPreview:YES];
    preview.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [previewFrame addSubview:preview];
    self.settingsPreview = preview;
    preview.settingsPreviewOnly = YES;
    [preview seedSquidsForSize:preview.bounds.size];
    [preview startAnimation];

    NSTextField *motionTitle = [NSTextField labelWithString:@"Movement"];
    motionTitle.frame = NSMakeRect(26, 355, 390, 24);
    motionTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:motionTitle];

    self.smoothMotionButton = [NSButton radioButtonWithTitle:@"Smooth" target:self action:@selector(motionButtonChanged:)];
    self.smoothMotionButton.tag = GlowSquidMotionStyleSmooth;
    self.smoothMotionButton.frame = NSMakeRect(26, 330, 116, 28);
    [content addSubview:self.smoothMotionButton];

    self.originalMotionButton = [NSButton radioButtonWithTitle:@"Original" target:self action:@selector(motionButtonChanged:)];
    self.originalMotionButton.tag = GlowSquidMotionStyleOriginal;
    self.originalMotionButton.frame = NSMakeRect(156, 330, 116, 28);
    [content addSubview:self.originalMotionButton];
    [self updateMotionButtons:self.motionStyle];

    NSTextField *motionHint = [NSTextField labelWithString:@"Original moves in bursts. Smooth glides continuously."];
    motionHint.frame = NSMakeRect(26, 309, 390, 20);
    motionHint.textColor = NSColor.secondaryLabelColor;
    motionHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:motionHint];

    NSTextField *directionTitle = [NSTextField labelWithString:@"Direction"];
    directionTitle.frame = NSMakeRect(26, 278, 390, 24);
    directionTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:directionTitle];

    self.angleButton = [NSButton checkboxWithTitle:@"Move diagonally" target:self action:@selector(settingsControlChanged:)];
    self.angleButton.toolTip = @"Adds vertical travel. The invert controls choose left/right and up/down.";
    self.angleButton.frame = NSMakeRect(26, 253, 170, 28);
    self.angleButton.state = self.angleEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.angleButton];

    self.randomDirectionsButton = [NSButton checkboxWithTitle:@"Random directions" target:self action:@selector(settingsControlChanged:)];
    self.randomDirectionsButton.frame = NSMakeRect(215, 253, 196, 28);
    self.randomDirectionsButton.toolTip = @"Each squid swims from a random edge toward a point on the opposite edge.";
    [content addSubview:self.randomDirectionsButton];

    self.invertHorizontalButton = [NSButton checkboxWithTitle:@"Invert left/right" target:self action:@selector(settingsControlChanged:)];
    self.invertHorizontalButton.frame = NSMakeRect(26, 226, 170, 28);
    self.invertHorizontalButton.state = self.invertHorizontal ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.invertHorizontalButton];

    self.invertVerticalButton = [NSButton checkboxWithTitle:@"Invert up/down" target:self action:@selector(settingsControlChanged:)];
    self.invertVerticalButton.frame = NSMakeRect(215, 226, 170, 28);
    self.invertVerticalButton.state = self.invertVertical ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.invertVerticalButton];

    NSBox *divider = [[NSBox alloc] initWithFrame:NSMakeRect(436, 64, 1, 581)];
    divider.boxType = NSBoxSeparator;
    [content addSubview:divider];

    NSUInteger squidStart = content.subviews.count;
    NSTextField *appearanceTitle = [NSTextField labelWithString:@"Squids"];
    appearanceTitle.frame = NSMakeRect(458, 617, 160, 24);
    appearanceTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:appearanceTitle];

    NSTextField *countTitle = [NSTextField labelWithString:@"Number of squids"];
    countTitle.frame = NSMakeRect(458, 580, 320, 22);
    countTitle.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:countTitle];

    self.countSlider = [[NSSlider alloc] initWithFrame:NSMakeRect(458, 551, 352, 26)];
    self.countSlider.minValue = 4;
    self.countSlider.maxValue = 40;
    self.countSlider.integerValue = self.baseSquidCount;
    self.countSlider.continuous = YES;
    self.countSlider.target = self;
    self.countSlider.action = @selector(countSliderChanged:);
    self.countSlider.toolTip = @"Number of squids at 1920 by 1080";
    [self.countSlider setAccessibilityLabel:@"Number of squids"];
    [content addSubview:self.countSlider];

    self.countValueLabel = [NSTextField labelWithString:@""];
    self.countValueLabel.frame = NSMakeRect(820, 553, 54, 22);
    self.countValueLabel.alignment = NSTextAlignmentRight;
    self.countValueLabel.font = [NSFont monospacedDigitSystemFontOfSize:13.0 weight:NSFontWeightMedium];
    self.countValueLabel.integerValue = self.baseSquidCount;
    [content addSubview:self.countValueLabel];

    NSTextField *countHint = [NSTextField labelWithString:@"The count scales with your display. The default is 15 at 1080p."];
    countHint.frame = NSMakeRect(458, 529, 416, 18);
    countHint.textColor = NSColor.secondaryLabelColor;
    countHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:countHint];

    NSTextField *sizeTitle = [NSTextField labelWithString:@"Maximum squid size"];
    sizeTitle.frame = NSMakeRect(458, 493, 320, 22);
    sizeTitle.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:sizeTitle];

    self.sizeSlider = [[NSSlider alloc] initWithFrame:NSMakeRect(458, 464, 352, 26)];
    self.sizeSlider.minValue = 8.0;
    self.sizeSlider.maxValue = 18.0;
    self.sizeSlider.doubleValue = self.maximumSquidSizePercent;
    self.sizeSlider.continuous = YES;
    self.sizeSlider.target = self;
    self.sizeSlider.action = @selector(sizeSliderChanged:);
    [self.sizeSlider setAccessibilityLabel:@"Maximum squid size in percent"];
    [content addSubview:self.sizeSlider];

    self.sizeValueLabel = [NSTextField labelWithString:@""];
    self.sizeValueLabel.frame = NSMakeRect(812, 466, 62, 22);
    self.sizeValueLabel.alignment = NSTextAlignmentRight;
    self.sizeValueLabel.font = [NSFont monospacedDigitSystemFontOfSize:13.0 weight:NSFontWeightMedium];
    [self updateSizeValueLabel:self.maximumSquidSizePercent];
    [content addSubview:self.sizeValueLabel];

    NSTextField *sizeHint = [NSTextField labelWithString:@"Adjust the largest squids while keeping distant ones small."];
    sizeHint.frame = NSMakeRect(458, 442, 416, 18);
    sizeHint.textColor = NSColor.secondaryLabelColor;
    sizeHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:sizeHint];

    NSTextField *speedTitle = [NSTextField labelWithString:@"Speed"];
    speedTitle.frame = NSMakeRect(458, 406, 320, 22);
    speedTitle.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:speedTitle];

    self.speedSlider = [[NSSlider alloc] initWithFrame:NSMakeRect(458, 377, 352, 26)];
    self.speedSlider.minValue = 40.0;
    self.speedSlider.maxValue = 160.0;
    self.speedSlider.doubleValue = self.speedPercent;
    self.speedSlider.continuous = YES;
    self.speedSlider.target = self;
    self.speedSlider.action = @selector(speedSliderChanged:);
    [self.speedSlider setAccessibilityLabel:@"Swim speed in percent"];
    [content addSubview:self.speedSlider];

    self.speedValueLabel = [NSTextField labelWithString:@""];
    self.speedValueLabel.frame = NSMakeRect(812, 379, 62, 22);
    self.speedValueLabel.alignment = NSTextAlignmentRight;
    self.speedValueLabel.font = [NSFont monospacedDigitSystemFontOfSize:13.0 weight:NSFontWeightMedium];
    [self updateSpeedValueLabel:self.speedPercent];
    [content addSubview:self.speedValueLabel];

    NSTextField *speedHint = [NSTextField labelWithString:@"Controls stroke timing in Original and travel speed in Smooth."];
    speedHint.frame = NSMakeRect(458, 355, 416, 18);
    speedHint.textColor = NSColor.secondaryLabelColor;
    speedHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:speedHint];

    NSBox *specialDivider = [[NSBox alloc] initWithFrame:NSMakeRect(458, 333, 416, 1)];
    specialDivider.boxType = NSBoxSeparator;
    [content addSubview:specialDivider];

    NSTextField *specialTitle = [NSTextField labelWithString:@"Special Encounters"];
    specialTitle.frame = NSMakeRect(458, 295, 416, 24);
    specialTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:specialTitle];

    self.rainbowEnableButton = [NSButton checkboxWithTitle:@"Enable rainbow squid" target:self action:@selector(rainbowEnableChanged:)];
    self.rainbowEnableButton.frame = NSMakeRect(458, 259, 250, 28);
    self.rainbowEnableButton.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    self.rainbowEnableButton.state = self.rainbowEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.rainbowEnableButton];

    NSTextField *rainbowPrefix = [NSTextField labelWithString:@"About 1 in"];
    rainbowPrefix.frame = NSMakeRect(458, 224, 126, 24);
    [content addSubview:rainbowPrefix];

    self.rainbowChanceField = [[GlowSquidChanceField alloc] initWithFrame:NSMakeRect(584, 222, 112, 26)];
    ((GlowSquidChanceField *)self.rainbowChanceField).fallbackDenominator = 1000000;
    self.rainbowChanceField.integerValue = self.rainbowSquidChanceDenominator;
    self.rainbowChanceField.alignment = NSTextAlignmentRight;
    self.rainbowChanceField.target = self;
    self.rainbowChanceField.delegate = self;
    self.rainbowChanceField.action = @selector(settingsControlChanged:);
    [self.rainbowChanceField setAccessibilityLabel:@"Rainbow squid chance, one in"];
    [content addSubview:self.rainbowChanceField];

    self.rainbowChanceStepper = [[NSStepper alloc] initWithFrame:NSMakeRect(701, 222, 20, 26)];
    self.rainbowChanceStepper.minValue = 1;
    self.rainbowChanceStepper.maxValue = 100000000;
    self.rainbowChanceStepper.valueWraps = NO;
    self.rainbowChanceStepper.increment = 100000;
    self.rainbowChanceStepper.integerValue = self.rainbowSquidChanceDenominator;
    self.rainbowChanceStepper.target = self;
    self.rainbowChanceStepper.action = @selector(rainbowStepperChanged:);
    [self.rainbowChanceStepper setAccessibilityLabel:@"Adjust rainbow squid chance"];
    [content addSubview:self.rainbowChanceStepper];

    NSTextField *rainbowSuffix = [NSTextField labelWithString:@"squid passes"];
    rainbowSuffix.frame = NSMakeRect(729, 224, 145, 24);
    [content addSubview:rainbowSuffix];

    NSTextField *rainbowHint = [NSTextField labelWithString:@"Enable to preview a rainbow squid. The default is 1 in 1,000,000."];
    rainbowHint.frame = NSMakeRect(458, 197, 416, 18);
    rainbowHint.textColor = NSColor.secondaryLabelColor;
    rainbowHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:rainbowHint];
    [self updateRainbowControls];

    NSTextField *title = [NSTextField labelWithString:@"Regular squid"];
    title.frame = NSMakeRect(458, 157, 416, 22);
    title.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:title];

    NSTextField *prefix = [NSTextField labelWithString:@"About 1 in"];
    prefix.frame = NSMakeRect(458, 122, 126, 24);
    [content addSubview:prefix];

    self.chanceField = [[GlowSquidChanceField alloc] initWithFrame:NSMakeRect(584, 120, 112, 26)];
    ((GlowSquidChanceField *)self.chanceField).fallbackDenominator = 250;
    self.chanceField.integerValue = self.regularSquidChanceDenominator;
    self.chanceField.alignment = NSTextAlignmentRight;
    self.chanceField.target = self;
    self.chanceField.delegate = self;
    self.chanceField.action = @selector(settingsControlChanged:);
    [self.chanceField setAccessibilityLabel:@"Regular squid chance, one in"];
    [content addSubview:self.chanceField];

    self.chanceStepper = [[NSStepper alloc] initWithFrame:NSMakeRect(701, 120, 20, 26)];
    self.chanceStepper.minValue = 1;
    self.chanceStepper.maxValue = 1000000;
    self.chanceStepper.valueWraps = NO;
    self.chanceStepper.increment = 50;
    self.chanceStepper.integerValue = self.regularSquidChanceDenominator;
    self.chanceStepper.target = self;
    self.chanceStepper.action = @selector(stepperChanged:);
    [self.chanceStepper setAccessibilityLabel:@"Adjust regular squid chance"];
    [content addSubview:self.chanceStepper];

    NSTextField *suffix = [NSTextField labelWithString:@"squid passes"];
    suffix.frame = NSMakeRect(729, 122, 145, 24);
    [content addSubview:suffix];

    NSTextField *hint = [NSTextField labelWithString:@"Higher numbers make regular squids rarer. The default is 1 in 250."];
    hint.frame = NSMakeRect(458, 95, 416, 18);
    hint.textColor = NSColor.secondaryLabelColor;
    hint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:hint];

    self.squidControls = [content.subviews subarrayWithRange:NSMakeRange(squidStart, content.subviews.count-squidStart)];
    NSTextField *backgroundTitle = [NSTextField labelWithString:@"Environment"];
    backgroundTitle.frame = NSMakeRect(26, 195, 200, 22);
    backgroundTitle.font = [NSFont boldSystemFontOfSize:14];
    [content addSubview:backgroundTitle];
    self.backgroundStylePopup = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(24, 162, 225, 28) pullsDown:NO];
    [self.backgroundStylePopup addItemsWithTitles:@[@"Solid Color", @"Old Water", @"New Water", @"Deep", @"Raining", @"Snowing", @"Planets"]];
    self.backgroundStylePopup.target = self;
    self.backgroundStylePopup.action = @selector(backgroundChanged:);
    [self.backgroundStylePopup setAccessibilityLabel:@"Environment style"];
    [content addSubview:self.backgroundStylePopup];
    NSUInteger environmentStart = content.subviews.count;
    NSTextField *colorTitle = [NSTextField labelWithString:@"Color"];
    colorTitle.frame = NSMakeRect(268, 166, 65, 22);
    [content addSubview:colorTitle];
    self.backgroundColorWell = [[NSColorWell alloc] initWithFrame:NSMakeRect(338, 162, 78, 28)];
    self.backgroundColorWell.target = self;
    self.backgroundColorWell.action = @selector(backgroundChanged:);
    [self.backgroundColorWell setAccessibilityLabel:@"Background color"];
    [content addSubview:self.backgroundColorWell];
    NSTextField *opacityTitle = [NSTextField labelWithString:@"Opacity"];
    opacityTitle.frame = NSMakeRect(26, 131, 70, 22);
    [content addSubview:opacityTitle];
    self.backgroundOpacitySlider = [NSSlider sliderWithValue:0 minValue:0 maxValue:100 target:self action:@selector(backgroundChanged:)];
    self.backgroundOpacitySlider.frame = NSMakeRect(100, 130, 253, 26);
    self.backgroundOpacitySlider.continuous = YES;
    [self.backgroundOpacitySlider setAccessibilityLabel:@"Background opacity"];
    [content addSubview:self.backgroundOpacitySlider];
    self.backgroundOpacityLabel = [NSTextField labelWithString:@"0%"];
    self.backgroundOpacityLabel.frame = NSMakeRect(361, 132, 55, 22);
    self.backgroundOpacityLabel.alignment = NSTextAlignmentRight;
    [content addSubview:self.backgroundOpacityLabel];

    NSTextField *tileTitle = [NSTextField labelWithString:@"Tile size"];
    self.waterTileSizeTitle = tileTitle;
    tileTitle.frame = NSMakeRect(26, 100, 70, 22);
    [content addSubview:tileTitle];
    self.waterTileSizeSlider = [NSSlider sliderWithValue:32 minValue:20 maxValue:240 target:self action:@selector(backgroundChanged:)];
    self.waterTileSizeSlider.frame = NSMakeRect(100, 99, 253, 26);
    self.waterTileSizeSlider.continuous = YES;
    [self.waterTileSizeSlider setAccessibilityLabel:@"Water tile size"];
    [content addSubview:self.waterTileSizeSlider];
    self.waterTileSizeLabel = [NSTextField labelWithString:@"32 pt"];
    self.waterTileSizeLabel.frame = NSMakeRect(361, 101, 55, 22);
    self.waterTileSizeLabel.alignment = NSTextAlignmentRight;
    [content addSubview:self.waterTileSizeLabel];

    self.foregroundButton = [NSButton checkboxWithTitle:@"Show in front of squids" target:self action:@selector(backgroundChanged:)];
    self.foregroundButton.frame = NSMakeRect(26, 73, 390, 24);
    self.foregroundButton.toolTip = @"Place water, Deep particles, rain, or snow over the squids. Lower opacity keeps the squids more visible.";
    [content addSubview:self.foregroundButton];
    self.standardControls = [content.subviews subarrayWithRange:NSMakeRange(environmentStart, content.subviews.count-environmentStart)];
    [self buildSpaceControls:content];
    self.environmentHint = [NSTextField labelWithString:@""];
    self.environmentHint.frame = NSMakeRect(26, 53, 390, 18);
    self.environmentHint.font = [NSFont systemFontOfSize:11];
    self.environmentHint.textColor = NSColor.secondaryLabelColor;
    [content addSubview:self.environmentHint];

    NSBox *footerRule = [[NSBox alloc] initWithFrame:NSMakeRect(26, 47, 848, 1)];
    footerRule.boxType = NSBoxSeparator;
    [content addSubview:footerRule];

    NSButton *restore = [NSButton buttonWithTitle:@"Restore Defaults" target:self action:@selector(restoreDefaults:)];
    restore.frame = NSMakeRect(22, 9, 154, 32);
    restore.toolTip = @"Load the original recommended values into this sheet";
    [content addSubview:restore];

    NSString *version = [[NSBundle bundleForClass:self.class] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSTextField *versionLabel = [NSTextField labelWithString:[NSString stringWithFormat:@"Version %@", version ?: @"—"]];
    versionLabel.frame = NSMakeRect(192, 15, 180, 18);
    versionLabel.font = [NSFont systemFontOfSize:11.0];
    versionLabel.textColor = NSColor.secondaryLabelColor;
    [content addSubview:versionLabel];

    NSButton *cancel = [NSButton buttonWithTitle:@"Cancel" target:self action:@selector(cancelSettings:)];
    cancel.frame = NSMakeRect(704, 9, 82, 32);
    cancel.keyEquivalent = @"\e";
    [content addSubview:cancel];

    NSButton *save = [NSButton buttonWithTitle:@"Save" target:self action:@selector(saveSettings:)];
    save.frame = NSMakeRect(792, 9, 84, 32);
    save.keyEquivalent = @"\r";
    [content addSubview:save];
    [self loadSettingsControlsFromSavedValues];
    return self.settingsSheet;
}

- (void)loadSettingsControlsFromSavedValues {
    [self.backgroundStylePopup selectItemAtIndex:self.backgroundStyle];
    [self loadSpaceOptions:self.spaceOptions];
    self.backgroundColorWell.color = self.backgroundColor;
    self.backgroundOpacitySlider.doubleValue = self.backgroundOpacity * 100.0;
    self.waterTileSizeSlider.doubleValue = self.waterTileSize;
    self.foregroundButton.state = self.effectInForeground ? NSControlStateValueOn : NSControlStateValueOff;
    [self updateMotionButtons:self.motionStyle];
    self.angleButton.state = self.angleEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.randomDirectionsButton.state = self.randomDirections ? NSControlStateValueOn : NSControlStateValueOff;
    self.invertHorizontalButton.state = self.invertHorizontal ? NSControlStateValueOn : NSControlStateValueOff;
    self.invertVerticalButton.state = self.invertVertical ? NSControlStateValueOn : NSControlStateValueOff;
    self.countSlider.integerValue = self.baseSquidCount;
    self.countValueLabel.integerValue = self.baseSquidCount;
    self.sizeSlider.doubleValue = self.maximumSquidSizePercent;
    [self updateSizeValueLabel:self.maximumSquidSizePercent];
    self.speedSlider.doubleValue = self.speedPercent;
    [self updateSpeedValueLabel:self.speedPercent];
    self.chanceField.integerValue = self.regularSquidChanceDenominator;
    self.chanceStepper.integerValue = self.regularSquidChanceDenominator;
    self.rainbowChanceField.integerValue = self.rainbowSquidChanceDenominator;
    self.rainbowChanceStepper.integerValue = self.rainbowSquidChanceDenominator;
    self.rainbowEnableButton.state = self.rainbowEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [self updateRainbowControls];
    [self syncSettingsPreview];
}

- (void)syncSettingsPreview {
    GoldenGateGlowSquidViewV301 *preview = (GoldenGateGlowSquidViewV301 *)self.settingsPreview;
    if (!preview || !self.countSlider) return;
    preview.backgroundStyle = self.backgroundStylePopup.indexOfSelectedItem;
    preview.backgroundColor = [[self.backgroundColorWell.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace] colorWithAlphaComponent:1.0];
    preview.backgroundOpacity = self.backgroundOpacitySlider.doubleValue / 100.0;
    preview.waterTileSize = round(self.waterTileSizeSlider.doubleValue);
    preview.effectInForeground = self.foregroundButton.state == NSControlStateValueOn;
    self.foregroundButton.enabled = preview.backgroundStyle != 0;
    BOOL particleStyle = preview.backgroundStyle >= GlowSquidEnvironmentDeep;
    self.waterTileSizeTitle.stringValue = particleStyle ? @"Spacing" : @"Tile size";
    [self.waterTileSizeSlider setAccessibilityLabel:particleStyle ? @"Particle spacing" : @"Water tile size"];
    self.waterTileSizeSlider.toolTip = particleStyle
        ? @"Reduce spacing to increase density."
        : @"Smaller tiles make water denser. Larger tiles give a closer view.";
    self.waterTileSizeSlider.enabled = preview.backgroundStyle != 0;
    self.waterTileSizeLabel.stringValue = [NSString stringWithFormat:@"%.0f pt", preview.waterTileSize];
    self.waterTileSizeLabel.textColor = self.waterTileSizeSlider.enabled ? NSColor.labelColor : NSColor.secondaryLabelColor;
    self.waterTileSizeTitle.textColor = self.waterTileSizeLabel.textColor;
    self.backgroundOpacityLabel.stringValue = [NSString stringWithFormat:@"%.0f%%", self.backgroundOpacitySlider.doubleValue];
    self.backgroundColorWell.toolTip = preview.backgroundStyle == GlowSquidEnvironmentSnow
        ? @"Choose white for classic snow, or any color for a different atmosphere."
        : @"Choose the color used by the selected environment style.";
    [self updateSpaceOptions:preview.spaceOptions];
    if (preview.backgroundStyle == GlowSquidEnvironmentPlanets)
        self.environmentHint.stringValue = preview.spaceOptions.hideSquids
            ? @"To show squids, uncheck Hide squids in the Planets tab."
            : @"Use the Planets tab for motion, stars and meteors.";
    else if (preview.backgroundOpacity <= 0) self.environmentHint.stringValue = @"Raise opacity above 0% to see the selected color or effect.";
    else if (preview.backgroundStyle == GlowSquidEnvironmentSnow) self.environmentHint.stringValue = @"Reduce spacing for heavier snow. Choose white for classic flakes.";
    else if (preview.backgroundStyle == GlowSquidEnvironmentRain) self.environmentHint.stringValue = @"Reduce spacing for heavier rain. Increase it for a drizzle.";
    else if (particleStyle) self.environmentHint.stringValue = @"Reduce spacing for more particles. Increase it for fewer.";
    else if (preview.backgroundStyle == GlowSquidEnvironmentSolid) self.environmentHint.stringValue = @"The color fills the background behind the squids.";
    else self.environmentHint.stringValue = @"Smaller tiles look denser. Larger tiles look closer.";

    BOOL resize = preview.baseSquidCount != self.countSlider.integerValue
        || fabs(preview.maximumSquidSizePercent - self.sizeSlider.doubleValue) > 0.01;
    BOOL randomDirections = self.randomDirectionsButton.state == NSControlStateValueOn;
    self.angleButton.enabled = !randomDirections;
    self.invertHorizontalButton.enabled = !randomDirections;
    self.invertVerticalButton.enabled = !randomDirections;
    BOOL rebuild = preview.randomDirections != randomDirections
        || preview.rainbowEnabled != (self.rainbowEnableButton.state == NSControlStateValueOn)
        || preview.regularSquidChanceDenominator != self.chanceField.integerValue
        || preview.rainbowSquidChanceDenominator != self.rainbowChanceField.integerValue;
    CGFloat oldSpeed = preview.speedPercent;
    GlowSquidMotionStyle oldStyle = preview.motionStyle;
    preview.baseSquidCount = MIN(MAX(self.countSlider.integerValue, 4), 40);
    preview.maximumSquidSizePercent = round(self.sizeSlider.doubleValue * 2) / 2;
    preview.speedPercent = round(self.speedSlider.doubleValue / 5) * 5;
    preview.motionStyle = self.originalMotionButton.state == NSControlStateValueOn
        ? GlowSquidMotionStyleOriginal
        : GlowSquidMotionStyleSmooth;
    preview.angleEnabled = self.angleButton.state == NSControlStateValueOn;
    preview.randomDirections = randomDirections;
    preview.invertHorizontal = self.invertHorizontalButton.state == NSControlStateValueOn;
    preview.invertVertical = self.invertVerticalButton.state == NSControlStateValueOn;
    preview.regularSquidChanceDenominator = MIN(MAX(self.chanceField.integerValue, 1), 1000000);
    preview.rainbowSquidChanceDenominator = MIN(MAX(self.rainbowChanceField.integerValue, 1), 100000000);
    preview.rainbowEnabled = self.rainbowEnableButton.state == NSControlStateValueOn;
    if (rebuild) {
        [preview seedSquidsForSize:preview.bounds.size];
    } else {
        [preview preservePhaseFromSpeed:oldSpeed style:oldStyle];
        if (resize) [preview reconcileSchool:preview.bounds.size];
    }
    [preview setNeedsDisplay:YES];
}

- (void)settingsControlChanged:(id)sender {
    self.chanceField.integerValue = MIN(MAX(self.chanceField.integerValue, 1), 1000000);
    self.rainbowChanceField.integerValue = MIN(MAX(self.rainbowChanceField.integerValue, 1), 100000000);
    self.chanceStepper.integerValue = self.chanceField.integerValue;
    self.rainbowChanceStepper.integerValue = self.rainbowChanceField.integerValue;
    [self syncSettingsPreview];
}

- (void)backgroundChanged:(id)sender {
    if (sender == self.backgroundStylePopup)
        self.spaceTabs.selectedSegment = self.backgroundStylePopup.indexOfSelectedItem == GlowSquidEnvironmentPlanets ? 1 : 0;
    if (sender == self.backgroundOpacitySlider || sender == self.waterTileSizeSlider) {
        NSSlider *slider = sender;
        slider.doubleValue = round(slider.doubleValue);
    }
    [self syncSettingsPreview];
}

- (void)controlTextDidEndEditing:(NSNotification *)notification {
    [self settingsControlChanged:notification.object];
}

- (void)windowWillClose:(NSNotification *)notification {
    if (notification.object == self.settingsSheet) {
        [self closeColorWells];
        [self.settingsPreview stopAnimation];
    }
}

- (void)restoreDefaults:(id)sender {
    [self closeColorWells];
    [self.backgroundStylePopup selectItemAtIndex:0];
    [self loadSpaceOptions:[[GSSpaceOptions alloc] initWithValues:nil]];
    self.backgroundColorWell.color = [NSColor colorWithSRGBRed:0.15 green:0.40 blue:0.85 alpha:1];
    self.backgroundOpacitySlider.doubleValue = 0;
    self.waterTileSizeSlider.doubleValue = 32;
    self.foregroundButton.state = NSControlStateValueOff;
    [self.settingsSheet makeFirstResponder:nil];
    [self updateMotionButtons:GlowSquidMotionStyleOriginal];
    self.angleButton.state = NSControlStateValueOn;
    self.randomDirectionsButton.state = NSControlStateValueOff;
    self.invertHorizontalButton.state = NSControlStateValueOff;
    self.invertVerticalButton.state = NSControlStateValueOff;
    self.countSlider.integerValue = 15;
    self.countValueLabel.integerValue = 15;
    self.sizeSlider.doubleValue = 8.5;
    [self updateSizeValueLabel:8.5];
    self.speedSlider.doubleValue = 80.0;
    [self updateSpeedValueLabel:80.0];
    self.rainbowEnableButton.state = NSControlStateValueOn;
    self.rainbowChanceField.integerValue = 1000000;
    self.rainbowChanceStepper.integerValue = 1000000;
    self.chanceField.integerValue = 250;
    self.chanceStepper.integerValue = 250;
    [self updateRainbowControls];
    [self syncSettingsPreview];
}

- (void)stepperChanged:(NSStepper *)sender {
    self.chanceField.integerValue = sender.integerValue;
    [self syncSettingsPreview];
}

- (void)rainbowStepperChanged:(NSStepper *)sender {
    self.rainbowChanceField.integerValue = sender.integerValue;
    [self syncSettingsPreview];
}

- (void)updateRainbowControls {
    self.rainbowChanceField.enabled = self.rainbowEnableButton.state == NSControlStateValueOn;
    self.rainbowChanceStepper.enabled = self.rainbowEnableButton.state == NSControlStateValueOn;
}

- (void)rainbowEnableChanged:(NSButton *)sender {
    [self updateRainbowControls];
    [self syncSettingsPreview];
}

- (void)countSliderChanged:(NSSlider *)sender {
    NSInteger value = MIN(MAX((NSInteger)lrint(sender.doubleValue), 4), 40);
    sender.integerValue = value;
    self.countValueLabel.integerValue = value;
    [self syncSettingsPreview];
}

- (void)updateSizeValueLabel:(CGFloat)value {
    self.sizeValueLabel.stringValue = [NSString stringWithFormat:@"%.1f%%", value];
}

- (void)sizeSliderChanged:(NSSlider *)sender {
    CGFloat value = MIN(MAX(round(sender.doubleValue * 2.0) / 2.0, 8.0), 18.0);
    sender.doubleValue = value;
    [self updateSizeValueLabel:value];
    [self syncSettingsPreview];
}

- (void)updateSpeedValueLabel:(CGFloat)value {
    self.speedValueLabel.stringValue = [NSString stringWithFormat:@"%.0f%%", value];
}

- (void)speedSliderChanged:(NSSlider *)sender {
    CGFloat value = MIN(MAX(round(sender.doubleValue / 5.0) * 5.0, 40.0), 160.0);
    sender.doubleValue = value;
    [self updateSpeedValueLabel:value];
    [self syncSettingsPreview];
}

- (void)updateMotionButtons:(GlowSquidMotionStyle)style {
    self.smoothMotionButton.state = style == GlowSquidMotionStyleSmooth ? NSControlStateValueOn : NSControlStateValueOff;
    self.originalMotionButton.state = style == GlowSquidMotionStyleOriginal ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)motionButtonChanged:(NSButton *)sender {
    [self updateMotionButtons:(GlowSquidMotionStyle)sender.tag];
    [self syncSettingsPreview];
}

- (void)cancelSettings:(id)sender {
    [self closeColorWells];
    [self.settingsSheet makeFirstResponder:nil];
    [self loadSettingsControlsFromSavedValues];
    [self.settingsPreview stopAnimation];
    if (self.settingsSheet.sheetParent) {
        [self.settingsSheet.sheetParent endSheet:self.settingsSheet returnCode:NSModalResponseCancel];
    } else {
        [self.settingsSheet close];
    }
}

- (void)saveSettings:(id)sender {
    [self closeColorWells];
    [self.settingsSheet makeFirstResponder:nil];
    [self syncSettingsPreview];
    GoldenGateGlowSquidViewV301 *draft = (GoldenGateGlowSquidViewV301 *)self.settingsPreview;
    ScreenSaverDefaults *defaults = self.preferences;
    [defaults setInteger:draft.regularSquidChanceDenominator forKey:@"RegularSquidChanceDenominator"];
    [defaults setObject:draft.spaceOptions.values forKey:@"SpaceOptions"];
    [defaults setInteger:draft.backgroundStyle forKey:@"BackgroundStyle"];
    [defaults setDouble:draft.backgroundOpacity forKey:@"BackgroundOpacity"];
    [defaults setDouble:draft.waterTileSize forKey:@"WaterTileSize"];
    [defaults setBool:draft.effectInForeground forKey:@"EffectInForeground"];
    [defaults setDouble:draft.backgroundColor.redComponent forKey:@"BackgroundRed"];
    [defaults setDouble:draft.backgroundColor.greenComponent forKey:@"BackgroundGreen"];
    [defaults setDouble:draft.backgroundColor.blueComponent forKey:@"BackgroundBlue"];
    [defaults setInteger:draft.rainbowSquidChanceDenominator forKey:@"RainbowSquidChanceDenominator"];
    [defaults setBool:draft.rainbowEnabled forKey:@"RainbowEnabled"];
    [defaults setInteger:draft.baseSquidCount forKey:@"SquidCount"];
    [defaults setDouble:draft.maximumSquidSizePercent forKey:@"MaximumSquidSizePercent"];
    [defaults setDouble:draft.speedPercent forKey:@"SpeedPercent"];
    [defaults setInteger:draft.motionStyle forKey:@"MotionStyle"];
    [defaults setBool:draft.angleEnabled forKey:@"AngleEnabled"];
    [defaults setBool:draft.randomDirections forKey:@"RandomDirections"];
    [defaults setBool:draft.invertHorizontal forKey:@"InvertHorizontal"];
    [defaults setBool:draft.invertVertical forKey:@"InvertVertical"];
    [self reloadPlaybackPreferences];
    [self setNeedsDisplay:YES];
    [self.settingsPreview stopAnimation];
    if (self.settingsSheet.sheetParent) {
        [self.settingsSheet.sheetParent endSheet:self.settingsSheet returnCode:NSModalResponseOK];
    } else {
        [self.settingsSheet close];
    }
}

@end
