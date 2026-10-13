#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#import <ScreenSaver/ScreenSaver.h>

@interface GlowSquidParticle : NSObject
@property(nonatomic) CGFloat x;
@property(nonatomic) CGFloat y;
@property(nonatomic) CGFloat depth;
@property(nonatomic) CGFloat size;
@property(nonatomic) CGFloat speed;
@property(nonatomic) CGFloat drift;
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

@interface GoldenGateGlowSquidViewV28 : ScreenSaverView <NSWindowDelegate, NSTextFieldDelegate>
@property(nonatomic, strong) NSImage *atlas;
@property(nonatomic, strong) NSImage *rainbowAtlas;
@property(nonatomic, strong) NSMutableArray<GlowSquidParticle *> *squids;
@property(nonatomic) NSTimeInterval elapsed;
@property(nonatomic) NSTimeInterval lastFrameTime;
@property(nonatomic) NSInteger regularSquidChanceDenominator;
@property(nonatomic) NSInteger rainbowSquidChanceDenominator;
@property(nonatomic) BOOL rainbowEnabled;
@property(nonatomic) NSInteger baseSquidCount;
@property(nonatomic) CGFloat maximumSquidSizePercent;
@property(nonatomic) CGFloat speedPercent;
@property(nonatomic) GlowSquidMotionStyle motionStyle;
@property(nonatomic) BOOL angleEnabled;
@property(nonatomic) BOOL invertHorizontal;
@property(nonatomic) BOOL invertVertical;
@property(nonatomic, strong) NSWindow *settingsSheet;
@property(nonatomic, strong) NSViewController *settingsViewController;
@property(nonatomic, strong) ScreenSaverView *settingsPreview;
@property(nonatomic, strong) NSButton *smoothMotionButton;
@property(nonatomic, strong) NSButton *originalMotionButton;
@property(nonatomic, strong) NSButton *angleButton;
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
@property(nonatomic) NSInteger backgroundStyle;
@property(nonatomic) CGFloat backgroundOpacity;
@property(nonatomic, strong) NSColor *backgroundColor;
@property(nonatomic, strong) NSArray<NSColor *> *waterPatterns;
@property(nonatomic) NSInteger cachedWaterStyle;
@property(nonatomic, strong) NSColor *cachedWaterColor;
@property(nonatomic, strong) NSPopUpButton *backgroundStylePopup;
@property(nonatomic, strong) NSColorWell *backgroundColorWell;
@property(nonatomic, strong) NSSlider *backgroundOpacitySlider;
@property(nonatomic, strong) NSTextField *backgroundOpacityLabel;
@end

@implementation GoldenGateGlowSquidViewV28

- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview {
    self = [super initWithFrame:frame isPreview:isPreview];
    if (self) {
        self.animationTimeInterval = 1.0 / 30.0;
        self.squids = [NSMutableArray array];
        NSBundle *bundle = [NSBundle bundleForClass:self.class];
        ScreenSaverDefaults *defaults = [ScreenSaverDefaults defaultsForModuleWithName:bundle.bundleIdentifier];
        [defaults registerDefaults:@{
            @"RegularSquidChanceDenominator": @250,
            @"RainbowSquidChanceDenominator": @1000000,
            @"RainbowEnabled": @NO,
            @"SquidCount": @7,
            @"MaximumSquidSizePercent": @9.0,
            @"SpeedPercent": @70.0,
            @"MotionStyle": @(GlowSquidMotionStyleOriginal),
            @"AngleEnabled": @YES,
            @"InvertHorizontal": @NO,
            @"InvertVertical": @NO,
            @"BackgroundStyle": @0,
            @"BackgroundOpacity": @0.0,
            @"BackgroundRed": @0.15,
            @"BackgroundGreen": @0.40,
            @"BackgroundBlue": @0.85,
        }];
        self.backgroundStyle = MIN(MAX([defaults integerForKey:@"BackgroundStyle"], 0), 2);
        self.backgroundOpacity = MIN(MAX([defaults doubleForKey:@"BackgroundOpacity"], 0.0), 1.0);
        self.backgroundColor = [NSColor colorWithSRGBRed:MIN(MAX([defaults doubleForKey:@"BackgroundRed"], 0), 1)
            green:MIN(MAX([defaults doubleForKey:@"BackgroundGreen"], 0), 1)
            blue:MIN(MAX([defaults doubleForKey:@"BackgroundBlue"], 0), 1) alpha:1];
        self.regularSquidChanceDenominator = MAX(1, [defaults integerForKey:@"RegularSquidChanceDenominator"]);
        self.rainbowSquidChanceDenominator = MAX(1, [defaults integerForKey:@"RainbowSquidChanceDenominator"]);
        self.rainbowEnabled = [defaults boolForKey:@"RainbowEnabled"];
        self.baseSquidCount = MIN(MAX([defaults integerForKey:@"SquidCount"], 4), 40);
        self.maximumSquidSizePercent = MIN(MAX([defaults doubleForKey:@"MaximumSquidSizePercent"], 8.0), 18.0);
        self.speedPercent = MIN(MAX([defaults doubleForKey:@"SpeedPercent"], 40.0), 160.0);
        self.motionStyle = [defaults integerForKey:@"MotionStyle"] == GlowSquidMotionStyleOriginal
            ? GlowSquidMotionStyleOriginal
            : GlowSquidMotionStyleSmooth;
        self.angleEnabled = [defaults boolForKey:@"AngleEnabled"];
        self.invertHorizontal = [defaults boolForKey:@"InvertHorizontal"];
        self.invertVertical = [defaults boolForKey:@"InvertVertical"];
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
    CGFloat areaScale = MAX(0.65, MIN(1.65, sqrt((size.width * size.height) / (1920.0 * 1080.0))));
    NSUInteger count = (NSUInteger)lrint((CGFloat)self.baseSquidCount * areaScale);
    for (NSUInteger i = 0; i < count; i++) {
        GlowSquidParticle *squid = [[GlowSquidParticle alloc] init];
        [self randomizeSquid:squid forSize:size entering:NO];
        [self.squids addObject:squid];
    }
}

- (void)randomizeSquid:(GlowSquidParticle *)squid forSize:(NSSize)size entering:(BOOL)entering {
    CGFloat depth = pow([self randomUnit], 1.55);
    squid.depth = depth;
    // Compress only the extreme foreground end of the curve. Tiny and medium
    // squids are effectively unchanged; the largest possible variable-size
    // component is reduced by 10% (about 7% of total size at 720p).
    CGFloat visualDepth = depth - 0.10 * pow(depth, 6.0);
    squid.size = 24.0 + visualDepth * MIN(size.width, size.height) * (self.maximumSquidSizePercent / 100.0);
    squid.speed = 26.0 + depth * 94.0;
    squid.drift = ([self randomUnit] - 0.5) * (8.0 + depth * 18.0);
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
    squid.rainbow = self.rainbowEnabled && arc4random_uniform(rainbowDenominator) == 0;
    uint32_t regularDenominator = (uint32_t)MIN(MAX(self.regularSquidChanceDenominator, 1), UINT32_MAX);
    squid.regular = !squid.rainbow && arc4random_uniform(regularDenominator) == 0;
    if (squid.rainbow) {
        // The rare pass is intentionally easier to notice: its custom sprite
        // is wider, and both motion styles run it at 55% of normal speed.
        squid.speed *= 0.55;
        squid.animationRate *= 0.55;
        squid.size = MAX(squid.size * 1.15, MIN(size.width, size.height) * 0.065);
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
    if (oldSize.width <= 0.0 || oldSize.height <= 0.0) {
        // Golden Gate's full-screen host initializes legacy savers at 0x0,
        // then supplies the display size. Spawn only after that real size exists.
        [self seedSquidsForSize:newSize];
    } else {
        CGFloat sx = newSize.width / oldSize.width;
        CGFloat sy = newSize.height / oldSize.height;
        for (GlowSquidParticle *squid in self.squids) {
            squid.x *= sx;
            squid.y *= sy;
            squid.strokeDistance *= MIN(sx, sy);
        }
    }
}

- (void)startAnimation {
    self.lastFrameTime = CACurrentMediaTime();
    [super startAnimation];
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
    NSTimeInterval delta = self.lastFrameTime > 0.0 ? MIN(now - self.lastFrameTime, 0.1) : self.animationTimeInterval;
    self.lastFrameTime = now;
    NSTimeInterval previousElapsed = self.elapsed;
    self.elapsed += delta;

    NSSize size = self.bounds.size;
    CGFloat speedScale = self.speedPercent / 100.0;
    for (GlowSquidParticle *squid in self.squids) {
        CGFloat horizontalDelta = squid.speed * delta * speedScale;
        if (self.motionStyle == GlowSquidMotionStyleOriginal) {
            // Mojang's original shader advances position with phase^8: the
            // sprite animates almost in place, then makes a quick swim stroke.
            // Every completed animation cycle advances this squid by its own
            // fixed stroke distance, independent of how fast it animates.
            horizontalDelta = [self strokeDeltaForSquid:squid
                                         previousElapsed:previousElapsed
                                          currentElapsed:self.elapsed];
        }
        squid.x += (self.invertHorizontal ? 1.0 : -1.0) * horizontalDelta;
        if (self.angleEnabled) {
            squid.y += (self.invertVertical ? 1.0 : -1.0) * horizontalDelta * 0.35;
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
    [[NSColor blackColor] setFill];
    NSRectFill(dirtyRect);
    if (self.backgroundOpacity <= 0) return;
    if (self.backgroundStyle == 0) {
        [[self.backgroundColor colorWithAlphaComponent:self.backgroundOpacity] setFill];
        NSRectFillUsingOperation(dirtyRect, NSCompositingOperationSourceOver);
        return;
    }
    // Cache one tinted tile per animation frame; no pixel processing per tick.
    if (!self.waterPatterns || self.cachedWaterStyle != self.backgroundStyle
        || ![self.cachedWaterColor isEqual:self.backgroundColor]) {
        NSString *name = self.backgroundStyle == 1 ? @"OLD_WATER" : @"NEW_WATER";
        NSURL *url = [[NSBundle bundleForClass:self.class] URLForResource:name withExtension:@"png"];
        NSBitmapImageRep *source = url ? [NSBitmapImageRep imageRepWithData:[NSData dataWithContentsOfURL:url]] : nil;
        NSMutableArray *patterns = [NSMutableArray array];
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
            CGContextDrawImage(context, CGRectMake(0, 0, width, source.pixelsHigh), source.CGImage);
            CGContextRelease(context);
            CGColorSpaceRelease(space);
            source = decoded;
        }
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
            NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(80, 80)];
            [image addRepresentation:tile];
            [patterns addObject:[NSColor colorWithPatternImage:image]];
        }
        self.waterPatterns = patterns;
        self.cachedWaterStyle = self.backgroundStyle;
        self.cachedWaterColor = self.backgroundColor;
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
    [self drawBackground:dirtyRect];
    if (!self.atlas) {
        return;
    }

    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationNone;
    NSArray<GlowSquidParticle *> *backToFront = [self.squids sortedArrayUsingComparator:^NSComparisonResult(GlowSquidParticle *a, GlowSquidParticle *b) {
        if (a.size < b.size) return NSOrderedAscending;
        if (a.size > b.size) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    for (GlowSquidParticle *squid in backToFront) {
        CGFloat cyclesPerSecond = self.motionStyle == GlowSquidMotionStyleOriginal
            ? squid.animationRate * (self.speedPercent / 100.0)
            : 0.75 * (squid.rainbow ? 0.55 : 1.0);
        CGFloat cyclePhase = fmod(self.elapsed * cyclesPerSecond + squid.phase / 10.0, 1.0);
        NSInteger frame = [self animationFrameForCyclePhase:cyclePhase];
        CGFloat bob = self.motionStyle == GlowSquidMotionStyleSmooth && self.angleEnabled
            ? sin(self.elapsed * 0.65 + squid.wave) * squid.size * 0.08
            : 0.0;
        NSImage *spriteAtlas = squid.rainbow ? self.rainbowAtlas : self.atlas;
        CGFloat sourceWidth = 64.0;
        NSInteger rainbowPhase = ((NSInteger)floor(self.elapsed * 10.0)) % 24;
        CGFloat sourceX = squid.rainbow ? rainbowPhase * 64.0 : (squid.regular ? 64.0 : 0.0);
        NSRect source = NSMakeRect(sourceX, (9 - frame) * 64.0, sourceWidth, 64.0);
        NSRect destination = NSMakeRect(round(squid.x), round(squid.y + bob), round(squid.size), round(squid.size));
        [NSGraphicsContext saveGraphicsState];
        if (self.invertHorizontal || self.invertVertical) {
            NSAffineTransform *orientation = [NSAffineTransform transform];
            [orientation translateXBy:NSMidX(destination) yBy:NSMidY(destination)];
            [orientation scaleXBy:self.invertHorizontal ? -1.0 : 1.0
                              yBy:self.invertVertical ? -1.0 : 1.0];
            [orientation translateXBy:-NSMidX(destination) yBy:-NSMidY(destination)];
            [orientation concat];
        }
        [spriteAtlas drawInRect:destination
                     fromRect:source
                    operation:NSCompositingOperationSourceOver
                     fraction:1.0
               respectFlipped:YES
                        hints:@{NSImageHintInterpolation: @(NSImageInterpolationNone)}];
        [NSGraphicsContext restoreGraphicsState];
    }
}

- (NSWindow *)configureSheet {
    if (self.settingsSheet) {
        [self loadSettingsControlsFromSavedValues];
        [self.settingsPreview startAnimation];
        return self.settingsSheet;
    }

    NSView *content = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 900, 680)];
    content.wantsLayer = YES;
    content.layer.backgroundColor = [NSColor colorWithWhite:0.145 alpha:1.0].CGColor;
    self.settingsViewController = [[NSViewController alloc] init];
    self.settingsViewController.view = content;
    self.settingsSheet = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 900, 680)
                                                    styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                      backing:NSBackingStoreBuffered
                                                        defer:NO];
    self.settingsSheet.contentViewController = self.settingsViewController;
    self.settingsSheet.delegate = self;
    self.settingsSheet.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    self.settingsSheet.title = @"Glow Squids";
    self.settingsSheet.styleMask = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable;
    self.settingsSheet.releasedWhenClosed = NO;
    self.settingsSheet.level = NSFloatingWindowLevel;
    [self.settingsSheet setContentSize:NSMakeSize(900, 680)];
    [self.settingsSheet center];

    NSTextField *brandTitle = [NSTextField labelWithString:@"Glow Squids"];
    brandTitle.frame = NSMakeRect(26, 630, 390, 30);
    brandTitle.font = [NSFont boldSystemFontOfSize:21.0];
    [content addSubview:brandTitle];

    NSTextField *brandSubtitle = [NSTextField labelWithString:@"Classic Minecraft Plus! motion, rebuilt for macOS."];
    brandSubtitle.frame = NSMakeRect(26, 606, 390, 20);
    brandSubtitle.font = [NSFont systemFontOfSize:12.0 weight:NSFontWeightMedium];
    brandSubtitle.textColor = NSColor.secondaryLabelColor;
    [content addSubview:brandSubtitle];

    NSView *previewFrame = [[NSView alloc] initWithFrame:NSMakeRect(26, 373, 390, 219)];
    previewFrame.wantsLayer = YES;
    previewFrame.layer.backgroundColor = NSColor.blackColor.CGColor;
    previewFrame.layer.borderColor = NSColor.separatorColor.CGColor;
    previewFrame.layer.borderWidth = 1.0;
    previewFrame.layer.cornerRadius = 3.0;
    previewFrame.layer.masksToBounds = YES;
    [content addSubview:previewFrame];

    GoldenGateGlowSquidViewV28 *preview = [[GoldenGateGlowSquidViewV28 alloc]
        initWithFrame:NSMakeRect(1, 1, 388, 217) isPreview:YES];
    preview.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [previewFrame addSubview:preview];
    self.settingsPreview = preview;
    [preview startAnimation];

    NSTextField *previewCaption = [NSTextField labelWithString:@"Live preview  •  changes apply when saved"];
    previewCaption.frame = NSMakeRect(26, 346, 390, 20);
    previewCaption.font = [NSFont systemFontOfSize:11.0];
    previewCaption.textColor = NSColor.secondaryLabelColor;
    [content addSubview:previewCaption];

    NSTextField *motionTitle = [NSTextField labelWithString:@"Movement"];
    motionTitle.frame = NSMakeRect(26, 318, 390, 24);
    motionTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:motionTitle];

    self.smoothMotionButton = [NSButton radioButtonWithTitle:@"Smooth" target:self action:@selector(motionButtonChanged:)];
    self.smoothMotionButton.tag = GlowSquidMotionStyleSmooth;
    self.smoothMotionButton.frame = NSMakeRect(26, 291, 116, 28);
    [content addSubview:self.smoothMotionButton];

    self.originalMotionButton = [NSButton radioButtonWithTitle:@"Original" target:self action:@selector(motionButtonChanged:)];
    self.originalMotionButton.tag = GlowSquidMotionStyleOriginal;
    self.originalMotionButton.frame = NSMakeRect(156, 291, 116, 28);
    [content addSubview:self.originalMotionButton];
    [self updateMotionButtons:self.motionStyle];

    NSTextField *motionHint = [NSTextField labelWithString:@"Original pauses while animating, then makes a quick swim stroke."];
    motionHint.frame = NSMakeRect(26, 270, 390, 20);
    motionHint.textColor = NSColor.secondaryLabelColor;
    motionHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:motionHint];

    NSTextField *directionTitle = [NSTextField labelWithString:@"Direction"];
    directionTitle.frame = NSMakeRect(26, 243, 390, 24);
    directionTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:directionTitle];

    self.angleButton = [NSButton checkboxWithTitle:@"Move diagonally down-left" target:self action:@selector(settingsControlChanged:)];
    self.angleButton.frame = NSMakeRect(26, 216, 260, 28);
    self.angleButton.state = self.angleEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.angleButton];

    self.invertHorizontalButton = [NSButton checkboxWithTitle:@"Invert left/right" target:self action:@selector(settingsControlChanged:)];
    self.invertHorizontalButton.frame = NSMakeRect(26, 189, 170, 28);
    self.invertHorizontalButton.state = self.invertHorizontal ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.invertHorizontalButton];

    self.invertVerticalButton = [NSButton checkboxWithTitle:@"Invert up/down" target:self action:@selector(settingsControlChanged:)];
    self.invertVerticalButton.frame = NSMakeRect(215, 189, 170, 28);
    self.invertVerticalButton.state = self.invertVertical ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.invertVerticalButton];

    NSBox *divider = [[NSBox alloc] initWithFrame:NSMakeRect(432, 70, 1, 590)];
    divider.boxType = NSBoxSeparator;
    [content addSubview:divider];

    NSTextField *appearanceTitle = [NSTextField labelWithString:@"Appearance & Motion"];
    appearanceTitle.frame = NSMakeRect(458, 630, 416, 24);
    appearanceTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:appearanceTitle];

    NSTextField *countTitle = [NSTextField labelWithString:@"Number of squids"];
    countTitle.frame = NSMakeRect(458, 594, 320, 22);
    countTitle.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:countTitle];

    self.countSlider = [[NSSlider alloc] initWithFrame:NSMakeRect(458, 561, 352, 26)];
    self.countSlider.minValue = 4;
    self.countSlider.maxValue = 40;
    self.countSlider.integerValue = self.baseSquidCount;
    self.countSlider.continuous = YES;
    self.countSlider.target = self;
    self.countSlider.action = @selector(countSliderChanged:);
    self.countSlider.toolTip = @"Number of squids at 1920 by 1080";
    [content addSubview:self.countSlider];

    self.countValueLabel = [NSTextField labelWithString:@""];
    self.countValueLabel.frame = NSMakeRect(820, 563, 54, 22);
    self.countValueLabel.alignment = NSTextAlignmentRight;
    self.countValueLabel.font = [NSFont monospacedDigitSystemFontOfSize:13.0 weight:NSFontWeightMedium];
    self.countValueLabel.integerValue = self.baseSquidCount;
    [content addSubview:self.countValueLabel];

    NSTextField *countHint = [NSTextField labelWithString:@"Default: 7. The count scales automatically for the display size."];
    countHint.frame = NSMakeRect(458, 538, 416, 18);
    countHint.textColor = NSColor.secondaryLabelColor;
    countHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:countHint];

    NSTextField *sizeTitle = [NSTextField labelWithString:@"Maximum squid size"];
    sizeTitle.frame = NSMakeRect(458, 501, 320, 22);
    sizeTitle.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:sizeTitle];

    self.sizeSlider = [[NSSlider alloc] initWithFrame:NSMakeRect(458, 468, 352, 26)];
    self.sizeSlider.minValue = 8.0;
    self.sizeSlider.maxValue = 18.0;
    self.sizeSlider.doubleValue = self.maximumSquidSizePercent;
    self.sizeSlider.continuous = YES;
    self.sizeSlider.target = self;
    self.sizeSlider.action = @selector(sizeSliderChanged:);
    [content addSubview:self.sizeSlider];

    self.sizeValueLabel = [NSTextField labelWithString:@""];
    self.sizeValueLabel.frame = NSMakeRect(812, 470, 62, 22);
    self.sizeValueLabel.alignment = NSTextAlignmentRight;
    self.sizeValueLabel.font = [NSFont monospacedDigitSystemFontOfSize:13.0 weight:NSFontWeightMedium];
    [self updateSizeValueLabel:self.maximumSquidSizePercent];
    [content addSubview:self.sizeValueLabel];

    NSTextField *sizeHint = [NSTextField labelWithString:@"Default: 9.0%."];
    sizeHint.frame = NSMakeRect(458, 445, 416, 18);
    sizeHint.textColor = NSColor.secondaryLabelColor;
    sizeHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:sizeHint];

    NSTextField *speedTitle = [NSTextField labelWithString:@"Speed"];
    speedTitle.frame = NSMakeRect(458, 408, 320, 22);
    speedTitle.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:speedTitle];

    self.speedSlider = [[NSSlider alloc] initWithFrame:NSMakeRect(458, 375, 352, 26)];
    self.speedSlider.minValue = 40.0;
    self.speedSlider.maxValue = 160.0;
    self.speedSlider.doubleValue = self.speedPercent;
    self.speedSlider.continuous = YES;
    self.speedSlider.target = self;
    self.speedSlider.action = @selector(speedSliderChanged:);
    [content addSubview:self.speedSlider];

    self.speedValueLabel = [NSTextField labelWithString:@""];
    self.speedValueLabel.frame = NSMakeRect(812, 377, 62, 22);
    self.speedValueLabel.alignment = NSTextAlignmentRight;
    self.speedValueLabel.font = [NSFont monospacedDigitSystemFontOfSize:13.0 weight:NSFontWeightMedium];
    [self updateSpeedValueLabel:self.speedPercent];
    [content addSubview:self.speedValueLabel];

    NSTextField *speedHint = [NSTextField labelWithString:@"Default: 70%. Controls Original cadence and Smooth travel speed."];
    speedHint.frame = NSMakeRect(458, 352, 416, 18);
    speedHint.textColor = NSColor.secondaryLabelColor;
    speedHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:speedHint];

    NSBox *specialDivider = [[NSBox alloc] initWithFrame:NSMakeRect(458, 328, 416, 1)];
    specialDivider.boxType = NSBoxSeparator;
    [content addSubview:specialDivider];

    NSTextField *specialTitle = [NSTextField labelWithString:@"Special Encounters"];
    specialTitle.frame = NSMakeRect(458, 296, 416, 24);
    specialTitle.font = [NSFont boldSystemFontOfSize:14.0];
    [content addSubview:specialTitle];

    self.rainbowEnableButton = [NSButton checkboxWithTitle:@"Enable rainbow squid" target:self action:@selector(rainbowEnableChanged:)];
    self.rainbowEnableButton.frame = NSMakeRect(458, 263, 250, 28);
    self.rainbowEnableButton.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    self.rainbowEnableButton.state = self.rainbowEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:self.rainbowEnableButton];

    NSTextField *rainbowPrefix = [NSTextField labelWithString:@"Approximately 1 in"];
    rainbowPrefix.frame = NSMakeRect(458, 230, 126, 24);
    [content addSubview:rainbowPrefix];

    self.rainbowChanceField = [[NSTextField alloc] initWithFrame:NSMakeRect(584, 228, 112, 26)];
    self.rainbowChanceField.integerValue = self.rainbowSquidChanceDenominator;
    self.rainbowChanceField.alignment = NSTextAlignmentRight;
    self.rainbowChanceField.target = self;
    self.rainbowChanceField.delegate = self;
    self.rainbowChanceField.action = @selector(settingsControlChanged:);
    [content addSubview:self.rainbowChanceField];

    self.rainbowChanceStepper = [[NSStepper alloc] initWithFrame:NSMakeRect(701, 228, 20, 26)];
    self.rainbowChanceStepper.minValue = 1;
    self.rainbowChanceStepper.maxValue = 100000000;
    self.rainbowChanceStepper.increment = 100000;
    self.rainbowChanceStepper.integerValue = self.rainbowSquidChanceDenominator;
    self.rainbowChanceStepper.target = self;
    self.rainbowChanceStepper.action = @selector(rainbowStepperChanged:);
    [content addSubview:self.rainbowChanceStepper];

    NSTextField *rainbowSuffix = [NSTextField labelWithString:@"passes is rainbow."];
    rainbowSuffix.frame = NSMakeRect(729, 230, 145, 24);
    [content addSubview:rainbowSuffix];

    NSTextField *rainbowHint = [NSTextField labelWithString:@"Default: off, 1 in 1,000,000. Enabled previews show one rainbow squid."];
    rainbowHint.frame = NSMakeRect(458, 204, 416, 18);
    rainbowHint.textColor = NSColor.secondaryLabelColor;
    rainbowHint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:rainbowHint];
    [self updateRainbowControls];

    NSTextField *title = [NSTextField labelWithString:@"Chance of a regular squid"];
    title.frame = NSMakeRect(458, 166, 416, 22);
    title.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightSemibold];
    [content addSubview:title];

    NSTextField *prefix = [NSTextField labelWithString:@"Approximately 1 in"];
    prefix.frame = NSMakeRect(458, 133, 126, 24);
    [content addSubview:prefix];

    self.chanceField = [[NSTextField alloc] initWithFrame:NSMakeRect(584, 131, 92, 26)];
    self.chanceField.integerValue = self.regularSquidChanceDenominator;
    self.chanceField.alignment = NSTextAlignmentRight;
    self.chanceField.target = self;
    self.chanceField.delegate = self;
    self.chanceField.action = @selector(settingsControlChanged:);
    [content addSubview:self.chanceField];

    self.chanceStepper = [[NSStepper alloc] initWithFrame:NSMakeRect(681, 131, 20, 26)];
    self.chanceStepper.minValue = 1;
    self.chanceStepper.maxValue = 1000000;
    self.chanceStepper.increment = 50;
    self.chanceStepper.integerValue = self.regularSquidChanceDenominator;
    self.chanceStepper.target = self;
    self.chanceStepper.action = @selector(stepperChanged:);
    [content addSubview:self.chanceStepper];

    NSTextField *suffix = [NSTextField labelWithString:@"squid passes is regular."];
    suffix.frame = NSMakeRect(709, 133, 165, 24);
    [content addSubview:suffix];

    NSTextField *hint = [NSTextField labelWithString:@"Default: 250. Higher numbers make regular squids rarer."];
    hint.frame = NSMakeRect(458, 107, 416, 18);
    hint.textColor = NSColor.secondaryLabelColor;
    hint.font = [NSFont systemFontOfSize:11.0];
    [content addSubview:hint];

    NSTextField *backgroundTitle = [NSTextField labelWithString:@"Background"];
    backgroundTitle.frame = NSMakeRect(26, 158, 200, 22);
    backgroundTitle.font = [NSFont boldSystemFontOfSize:14];
    [content addSubview:backgroundTitle];
    self.backgroundStylePopup = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(24, 124, 225, 28) pullsDown:NO];
    [self.backgroundStylePopup addItemsWithTitles:@[@"Solid Color", @"Old Water", @"New Water"]];
    self.backgroundStylePopup.target = self;
    self.backgroundStylePopup.action = @selector(backgroundChanged:);
    [self.backgroundStylePopup setAccessibilityLabel:@"Background style"];
    [content addSubview:self.backgroundStylePopup];
    NSTextField *colorTitle = [NSTextField labelWithString:@"Color"];
    colorTitle.frame = NSMakeRect(268, 128, 65, 22);
    [content addSubview:colorTitle];
    self.backgroundColorWell = [[NSColorWell alloc] initWithFrame:NSMakeRect(338, 124, 78, 28)];
    self.backgroundColorWell.target = self;
    self.backgroundColorWell.action = @selector(backgroundChanged:);
    [self.backgroundColorWell setAccessibilityLabel:@"Background color"];
    [content addSubview:self.backgroundColorWell];
    NSTextField *opacityTitle = [NSTextField labelWithString:@"Opacity"];
    opacityTitle.frame = NSMakeRect(26, 91, 70, 22);
    [content addSubview:opacityTitle];
    self.backgroundOpacitySlider = [NSSlider sliderWithValue:0 minValue:0 maxValue:100 target:self action:@selector(backgroundChanged:)];
    self.backgroundOpacitySlider.frame = NSMakeRect(100, 90, 253, 26);
    self.backgroundOpacitySlider.continuous = YES;
    [self.backgroundOpacitySlider setAccessibilityLabel:@"Background opacity"];
    [content addSubview:self.backgroundOpacitySlider];
    self.backgroundOpacityLabel = [NSTextField labelWithString:@"0%"];
    self.backgroundOpacityLabel.frame = NSMakeRect(361, 92, 55, 22);
    self.backgroundOpacityLabel.alignment = NSTextAlignmentRight;
    [content addSubview:self.backgroundOpacityLabel];

    NSButton *restore = [NSButton buttonWithTitle:@"Restore Defaults" target:self action:@selector(restoreDefaults:)];
    restore.frame = NSMakeRect(22, 17, 154, 32);
    restore.toolTip = @"Load the original recommended values into this sheet";
    [content addSubview:restore];

    NSString *version = [[NSBundle bundleForClass:self.class] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSTextField *versionLabel = [NSTextField labelWithString:[NSString stringWithFormat:@"Version %@", version ?: @"—"]];
    versionLabel.frame = NSMakeRect(192, 23, 180, 18);
    versionLabel.font = [NSFont systemFontOfSize:11.0];
    versionLabel.textColor = NSColor.secondaryLabelColor;
    [content addSubview:versionLabel];

    NSButton *cancel = [NSButton buttonWithTitle:@"Cancel" target:self action:@selector(cancelSettings:)];
    cancel.frame = NSMakeRect(704, 17, 82, 32);
    cancel.keyEquivalent = @"\e";
    [content addSubview:cancel];

    NSButton *save = [NSButton buttonWithTitle:@"Save" target:self action:@selector(saveSettings:)];
    save.frame = NSMakeRect(792, 17, 84, 32);
    save.keyEquivalent = @"\r";
    [content addSubview:save];
    [self loadSettingsControlsFromSavedValues];
    return self.settingsSheet;
}

- (void)loadSettingsControlsFromSavedValues {
    [self.backgroundStylePopup selectItemAtIndex:self.backgroundStyle];
    self.backgroundColorWell.color = self.backgroundColor;
    self.backgroundOpacitySlider.doubleValue = self.backgroundOpacity * 100.0;
    [self updateMotionButtons:self.motionStyle];
    self.angleButton.state = self.angleEnabled ? NSControlStateValueOn : NSControlStateValueOff;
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
    GoldenGateGlowSquidViewV28 *preview = (GoldenGateGlowSquidViewV28 *)self.settingsPreview;
    if (!preview || !self.countSlider) return;
    preview.backgroundStyle = self.backgroundStylePopup.indexOfSelectedItem;
    preview.backgroundColor = [self.backgroundColorWell.color colorWithAlphaComponent:1.0];
    preview.backgroundOpacity = self.backgroundOpacitySlider.doubleValue / 100.0;
    self.backgroundOpacityLabel.stringValue = [NSString stringWithFormat:@"%.0f%%", self.backgroundOpacitySlider.doubleValue];

    BOOL rebuild = preview.baseSquidCount != self.countSlider.integerValue
        || fabs(preview.maximumSquidSizePercent - self.sizeSlider.doubleValue) > 0.01
        || preview.rainbowEnabled != (self.rainbowEnableButton.state == NSControlStateValueOn)
        || preview.regularSquidChanceDenominator != self.chanceField.integerValue
        || preview.rainbowSquidChanceDenominator != self.rainbowChanceField.integerValue;
    CGFloat oldSpeed = preview.speedPercent;
    GlowSquidMotionStyle oldStyle = preview.motionStyle;
    preview.baseSquidCount = MIN(MAX(self.countSlider.integerValue, 4), 40);
    preview.maximumSquidSizePercent = MIN(MAX(self.sizeSlider.doubleValue, 8.0), 18.0);
    preview.speedPercent = MIN(MAX(self.speedSlider.doubleValue, 40.0), 160.0);
    preview.motionStyle = self.originalMotionButton.state == NSControlStateValueOn
        ? GlowSquidMotionStyleOriginal
        : GlowSquidMotionStyleSmooth;
    preview.angleEnabled = self.angleButton.state == NSControlStateValueOn;
    preview.invertHorizontal = self.invertHorizontalButton.state == NSControlStateValueOn;
    preview.invertVertical = self.invertVerticalButton.state == NSControlStateValueOn;
    preview.regularSquidChanceDenominator = MIN(MAX(self.chanceField.integerValue, 1), 1000000);
    preview.rainbowSquidChanceDenominator = MIN(MAX(self.rainbowChanceField.integerValue, 1), 100000000);
    preview.rainbowEnabled = self.rainbowEnableButton.state == NSControlStateValueOn;
    if (rebuild) {
        [preview seedSquidsForSize:preview.bounds.size];
    } else {
        // Preserve position and animation phase while changing cadence/style.
        for (GlowSquidParticle *squid in preview.squids) {
            CGFloat oldRate = oldStyle == GlowSquidMotionStyleOriginal
                ? squid.animationRate * oldSpeed / 100.0 : 0.75 * (squid.rainbow ? 0.55 : 1.0);
            CGFloat newRate = preview.motionStyle == GlowSquidMotionStyleOriginal
                ? squid.animationRate * preview.speedPercent / 100.0 : 0.75 * (squid.rainbow ? 0.55 : 1.0);
            CGFloat phase = fmod(squid.phase / 10.0 + preview.elapsed * (oldRate - newRate), 1.0);
            squid.phase = (phase < 0.0 ? phase + 1.0 : phase) * 10.0;
        }
    }

    // A one-in-a-million event would almost never appear in a small settings
    // preview. Show one representative rainbow squid when the feature is
    // enabled, without changing the saved probability used by the saver.
    if (preview.rainbowEnabled && preview.squids.count > 0) {
        GlowSquidParticle *sample = preview.squids.firstObject;
        if (!sample.rainbow) {
            sample.rainbow = YES;
            sample.regular = NO;
            sample.speed *= 0.55;
            sample.animationRate *= 0.55;
            sample.size = MAX(sample.size * 1.15, preview.bounds.size.height * 0.065);
        }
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
    [self syncSettingsPreview];
}

- (void)controlTextDidEndEditing:(NSNotification *)notification {
    [self settingsControlChanged:notification.object];
}

- (void)windowWillClose:(NSNotification *)notification {
    if (notification.object == self.settingsSheet) {
        [self.backgroundColorWell deactivate];
        [self.settingsPreview stopAnimation];
    }
}

- (void)restoreDefaults:(id)sender {
    [self.backgroundStylePopup selectItemAtIndex:0];
    self.backgroundColorWell.color = [NSColor colorWithSRGBRed:0.15 green:0.40 blue:0.85 alpha:1];
    self.backgroundOpacitySlider.doubleValue = 0;
    [self.settingsSheet makeFirstResponder:nil];
    [self updateMotionButtons:GlowSquidMotionStyleOriginal];
    self.angleButton.state = NSControlStateValueOn;
    self.invertHorizontalButton.state = NSControlStateValueOff;
    self.invertVerticalButton.state = NSControlStateValueOff;
    self.countSlider.integerValue = 7;
    self.countValueLabel.integerValue = 7;
    self.sizeSlider.doubleValue = 9.0;
    [self updateSizeValueLabel:9.0];
    self.speedSlider.doubleValue = 70.0;
    [self updateSpeedValueLabel:70.0];
    self.rainbowEnableButton.state = NSControlStateValueOff;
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
    [self.backgroundColorWell deactivate];
    [self loadSettingsControlsFromSavedValues];
    [self.settingsPreview stopAnimation];
    if (self.settingsSheet.sheetParent) {
        [self.settingsSheet.sheetParent endSheet:self.settingsSheet returnCode:NSModalResponseCancel];
    } else {
        [self.settingsSheet close];
    }
}

- (void)saveSettings:(id)sender {
    [self.backgroundColorWell deactivate];
    self.backgroundStyle = self.backgroundStylePopup.indexOfSelectedItem;
    self.backgroundOpacity = self.backgroundOpacitySlider.doubleValue / 100.0;
    self.backgroundColor = [[self.backgroundColorWell.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace] colorWithAlphaComponent:1];
    [self.settingsSheet makeFirstResponder:nil];
    NSInteger value = MIN(MAX(self.chanceField.integerValue, 1), 1000000);
    NSInteger rainbowValue = MIN(MAX(self.rainbowChanceField.integerValue, 1), 100000000);
    NSInteger newSquidCount = MIN(MAX(self.countSlider.integerValue, 4), 40);
    BOOL squidCountChanged = newSquidCount != self.baseSquidCount;
    self.baseSquidCount = newSquidCount;
    CGFloat newMaximumSizePercent = MIN(MAX(round(self.sizeSlider.doubleValue * 2.0) / 2.0, 8.0), 18.0);
    BOOL squidSizeChanged = fabs(newMaximumSizePercent - self.maximumSquidSizePercent) > 0.01;
    self.maximumSquidSizePercent = newMaximumSizePercent;
    self.speedPercent = MIN(MAX(round(self.speedSlider.doubleValue / 5.0) * 5.0, 40.0), 160.0);
    self.motionStyle = self.originalMotionButton.state == NSControlStateValueOn
        ? GlowSquidMotionStyleOriginal
        : GlowSquidMotionStyleSmooth;
    self.angleEnabled = self.angleButton.state == NSControlStateValueOn;
    self.invertHorizontal = self.invertHorizontalButton.state == NSControlStateValueOn;
    self.invertVertical = self.invertVerticalButton.state == NSControlStateValueOn;
    self.regularSquidChanceDenominator = value;
    self.rainbowSquidChanceDenominator = rainbowValue;
    self.rainbowEnabled = self.rainbowEnableButton.state == NSControlStateValueOn;
    self.chanceField.integerValue = value;
    self.chanceStepper.integerValue = value;
    self.rainbowChanceField.integerValue = rainbowValue;
    self.rainbowChanceStepper.integerValue = rainbowValue;
    NSBundle *bundle = [NSBundle bundleForClass:self.class];
    ScreenSaverDefaults *defaults = [ScreenSaverDefaults defaultsForModuleWithName:bundle.bundleIdentifier];
    [defaults setInteger:value forKey:@"RegularSquidChanceDenominator"];
    [defaults setInteger:self.backgroundStyle forKey:@"BackgroundStyle"];
    [defaults setDouble:self.backgroundOpacity forKey:@"BackgroundOpacity"];
    [defaults setDouble:self.backgroundColor.redComponent forKey:@"BackgroundRed"];
    [defaults setDouble:self.backgroundColor.greenComponent forKey:@"BackgroundGreen"];
    [defaults setDouble:self.backgroundColor.blueComponent forKey:@"BackgroundBlue"];
    [self setNeedsDisplay:YES];
    [defaults setInteger:rainbowValue forKey:@"RainbowSquidChanceDenominator"];
    [defaults setBool:self.rainbowEnabled forKey:@"RainbowEnabled"];
    [defaults setInteger:self.baseSquidCount forKey:@"SquidCount"];
    [defaults setDouble:self.maximumSquidSizePercent forKey:@"MaximumSquidSizePercent"];
    [defaults setDouble:self.speedPercent forKey:@"SpeedPercent"];
    [defaults setInteger:self.motionStyle forKey:@"MotionStyle"];
    [defaults setBool:self.angleEnabled forKey:@"AngleEnabled"];
    [defaults setBool:self.invertHorizontal forKey:@"InvertHorizontal"];
    [defaults setBool:self.invertVertical forKey:@"InvertVertical"];
    [defaults synchronize];
    if (squidCountChanged || squidSizeChanged) {
        [self seedSquidsForSize:self.bounds.size];
        [self setNeedsDisplay:YES];
    }
    [self.settingsPreview stopAnimation];
    if (self.settingsSheet.sheetParent) {
        [self.settingsSheet.sheetParent endSheet:self.settingsSheet returnCode:NSModalResponseOK];
    } else {
        [self.settingsSheet close];
    }
}

@end
