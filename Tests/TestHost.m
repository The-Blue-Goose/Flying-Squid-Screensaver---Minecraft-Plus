#import <Cocoa/Cocoa.h>
#import <ScreenSaver/ScreenSaver.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3 && argc != 4) {
            fprintf(stderr, "usage: TestHost path-to-saver output.png [all-regular|inverted]\n");
            return 2;
        }
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSString stringWithUTF8String:argv[1]]];
        NSError *loadError = nil;
        if (![bundle loadAndReturnError:&loadError]) {
            fprintf(stderr, "bundle load failed: %s\n", loadError.localizedDescription.UTF8String);
            return 3;
        }
        Class principal = bundle.principalClass;
        // Match Golden Gate's full-screen lifecycle: initialize at zero size,
        // then resize to the physical display after the view exists.
        ScreenSaverView *view = [[principal alloc] initWithFrame:NSZeroRect isPreview:NO];
        if (argc == 4 && strcmp(argv[3], "all-regular") == 0) {
            [view setValue:@1 forKey:@"regularSquidChanceDenominator"];
        }
        [view setFrameSize:NSMakeSize(1280, 720)];
        NSArray *particles = [view valueForKey:@"squids"];
        id first = particles.firstObject;
        CGFloat distance = [[first valueForKey:@"strokeDistance"] doubleValue];
        CGFloat originalSize = [[first valueForKey:@"size"] doubleValue];
        [view setFrameSize:NSMakeSize(720, 1280)];
        [view setFrameSize:NSMakeSize(1920, 1080)];
        NSCAssert(particles.count == 15 && [[first valueForKey:@"size"] doubleValue] >= originalSize,
                  @"Changing screens must rescale the population and sizes");
        [view setFrameSize:NSMakeSize(1280, 720)];
        NSCAssert(first == particles.firstObject && fabs(distance - [[first valueForKey:@"strokeDistance"] doubleValue]) < .001,
                  @"Rotation and resizing must preserve stroke length on return");
        CGFloat minimumRate = CGFLOAT_MAX;
        CGFloat maximumRate = 0.0;
        CGFloat minimumStroke = CGFLOAT_MAX;
        CGFloat maximumStroke = 0.0;
        for (id particle in particles) {
            CGFloat rate = [[particle valueForKey:@"animationRate"] doubleValue];
            CGFloat stroke = [[particle valueForKey:@"strokeDistance"] doubleValue];
            minimumRate = MIN(minimumRate, rate);
            maximumRate = MAX(maximumRate, rate);
            minimumStroke = MIN(minimumStroke, stroke);
            maximumStroke = MAX(maximumStroke, stroke);
        }
        printf("original variation check: %lu squids, rates %.3f-%.3f cycles/s, strokes %.1f-%.1f pt\n",
               (unsigned long)particles.count, minimumRate, maximumRate, minimumStroke, maximumStroke);
        CGFloat requiredMinimumStroke = MIN(view.bounds.size.width, view.bounds.size.height) * 0.040 - 0.01;
        NSInteger motionStyle = [[view valueForKey:@"motionStyle"] integerValue];
        NSInteger baseSquidCount = [[view valueForKey:@"baseSquidCount"] integerValue];
        CGFloat maximumSizePercent = [[view valueForKey:@"maximumSquidSizePercent"] doubleValue];
        CGFloat speedPercent = [[view valueForKey:@"speedPercent"] doubleValue];
        NSInteger regularSquidChanceDenominator = [[view valueForKey:@"regularSquidChanceDenominator"] integerValue];
        NSInteger rainbowSquidChanceDenominator = [[view valueForKey:@"rainbowSquidChanceDenominator"] integerValue];
        BOOL rainbowEnabled = [[view valueForKey:@"rainbowEnabled"] boolValue];
        BOOL angleEnabled = [[view valueForKey:@"angleEnabled"] boolValue];
        BOOL invertHorizontal = [[view valueForKey:@"invertHorizontal"] boolValue];
        BOOL invertVertical = [[view valueForKey:@"invertVertical"] boolValue];
        CGFloat speedScale = speedPercent / 100.0;
        printf("defaults check: motion=%ld, count=%ld, maximum-size=%.1f%%, speed=%.0f%%, regular=1-in-%ld, rainbow=%s/1-in-%ld, angle=%d, invert-x=%d, invert-y=%d, effective rates %.3f-%.3f cycles/s, minimum-stroke-required=%.1f pt\n",
               (long)motionStyle, (long)baseSquidCount, maximumSizePercent, speedPercent,
               (long)regularSquidChanceDenominator, rainbowEnabled ? "on" : "off",
               (long)rainbowSquidChanceDenominator,
               angleEnabled, invertHorizontal, invertVertical,
               minimumRate * speedScale, maximumRate * speedScale, requiredMinimumStroke);
        if (minimumRate < 0.45 || maximumRate > 1.35 || minimumStroke < requiredMinimumStroke) {
            fprintf(stderr, "original-mode speed or stroke fell outside its required bounds\n");
            return 4;
        }
        if (motionStyle != 1 || baseSquidCount != 15 || fabs(maximumSizePercent - 8.5) > 0.01
            || fabs(speedPercent - 80.0) > 0.01 || regularSquidChanceDenominator != (argc == 4 && strcmp(argv[3], "all-regular") == 0 ? 1 : 250)
            || rainbowSquidChanceDenominator != 1000000 || !rainbowEnabled
            || !angleEnabled || invertHorizontal || invertVertical) {
            fprintf(stderr, "Defaults do not match the requested settings\n");
            return 6;
        }
        // Keep the statistical depth audit deterministic; the forced-rainbow
        // path is exercised separately by RainbowHost.
        [view setValue:@2147483647 forKey:@"rainbowSquidChanceDenominator"];

        // Verify that default down-left diagonal passes can respawn from both
        // incoming edges (right and top), rather than the side alone.
        id sample = particles.firstObject;
        SEL randomizeSelector = NSSelectorFromString(@"randomizeSquid:forSize:entering:");
        NSMethodSignature *signature = [view methodSignatureForSelector:randomizeSelector];
        [view setValue:@1 forKey:@"rainbowSquidChanceDenominator"];
        [view setValue:@NO forKey:@"rainbowEnabled"];
        NSUInteger disabledRainbowCount = 0;
        for (NSUInteger i = 0; i < 100; i++) {
            NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
            invocation.selector = randomizeSelector;
            invocation.target = view;
            NSSize testSize = view.bounds.size;
            BOOL entering = YES;
            [invocation setArgument:&sample atIndex:2];
            [invocation setArgument:&testSize atIndex:3];
            [invocation setArgument:&entering atIndex:4];
            [invocation invoke];
            disabledRainbowCount += [[sample valueForKey:@"rainbow"] boolValue] ? 1 : 0;
        }
        printf("rainbow disable check: %lu special passes at 1-in-1 while disabled\n",
               (unsigned long)disabledRainbowCount);
        if (disabledRainbowCount != 0) {
            fprintf(stderr, "disabled rainbow squid still spawned\n");
            return 11;
        }
        [view setValue:@2147483647 forKey:@"rainbowSquidChanceDenominator"];
        NSUInteger sideEntries = 0;
        NSUInteger topEntries = 0;
        for (NSUInteger i = 0; i < 200; i++) {
            NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
            invocation.selector = randomizeSelector;
            invocation.target = view;
            NSSize testSize = view.bounds.size;
            BOOL entering = YES;
            [invocation setArgument:&sample atIndex:2];
            [invocation setArgument:&testSize atIndex:3];
            [invocation setArgument:&entering atIndex:4];
            [invocation invoke];
            CGFloat x = [[sample valueForKey:@"x"] doubleValue];
            CGFloat y = [[sample valueForKey:@"y"] doubleValue];
            if (x > testSize.width) sideEntries++;
            if (y > testSize.height) topEntries++;
        }
        printf("incoming-edge check: %lu side, %lu top\n", (unsigned long)sideEntries, (unsigned long)topEntries);
        if (sideEntries == 0 || topEntries == 0) {
            fprintf(stderr, "diagonal spawning did not use both incoming edges\n");
            return 7;
        }

        double sizeSum = 0.0;
        double strokeSum = 0.0;
        double sizeSquaredSum = 0.0;
        double strokeSquaredSum = 0.0;
        double productSum = 0.0;
        NSUInteger veryLargeSamples = 0;
        NSUInteger veryLargeFloorViolations = 0;
        NSUInteger sizeCurveViolations = 0;
        NSUInteger verySmallSamples = 0;
        double verySmallStrokeSum = 0.0;
        double veryLargeStrokeSum = 0.0;
        const NSUInteger depthSamples = 3000;
        double auditShortDimension = MIN(view.bounds.size.width, view.bounds.size.height);
        for (NSUInteger i = 0; i < depthSamples; i++) {
            NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
            invocation.selector = randomizeSelector;
            invocation.target = view;
            NSSize testSize = view.bounds.size;
            BOOL entering = YES;
            [invocation setArgument:&sample atIndex:2];
            [invocation setArgument:&testSize atIndex:3];
            [invocation setArgument:&entering atIndex:4];
            [invocation invoke];
            double sampleSize = [[sample valueForKey:@"size"] doubleValue];
            CGFloat rate = [[sample valueForKey:@"animationRate"] doubleValue];
            minimumRate = MIN(rate, minimumRate);
            maximumRate = MAX(rate, maximumRate);
            double sampleStroke = [[sample valueForKey:@"strokeDistance"] doubleValue];
            minimumStroke = MIN(sampleStroke, minimumStroke);
            maximumStroke = MAX(sampleStroke, maximumStroke);
            double depth = [[sample valueForKey:@"depth"] doubleValue];
            double shortDimension = auditShortDimension;
            double visualDepth = depth - 0.10 * pow(depth, 6.0);
            double expectedSize = 24.0 + visualDepth * shortDimension * (maximumSizePercent / 100.0);
            if (fabs(sampleSize - expectedSize) > 0.001) sizeCurveViolations++;
            if (depth <= 0.10) {
                verySmallSamples++;
                verySmallStrokeSum += sampleStroke;
            }
            if (depth >= 0.90) {
                veryLargeSamples++;
                veryLargeStrokeSum += sampleStroke;
                double requiredFraction = 0.040 + depth * 0.040 + pow(depth, 3.0) * 0.040
                    + pow(depth, 4.0) * 0.010;
                if (sampleStroke / shortDimension + 0.00001 < requiredFraction) {
                    veryLargeFloorViolations++;
                }
            }
            sizeSum += sampleSize;
            strokeSum += sampleStroke;
            sizeSquaredSum += sampleSize * sampleSize;
            strokeSquaredSum += sampleStroke * sampleStroke;
            productSum += sampleSize * sampleStroke;
        }
        double covariance = depthSamples * productSum - sizeSum * strokeSum;
        double sizeVariance = depthSamples * sizeSquaredSum - sizeSum * sizeSum;
        double strokeVariance = depthSamples * strokeSquaredSum - strokeSum * strokeSum;
        double sizeStrokeCorrelation = covariance / sqrt(sizeVariance * strokeVariance);
        double verySmallStrokeAverage = verySmallStrokeSum / verySmallSamples;
        double veryLargeStrokeAverage = veryLargeStrokeSum / veryLargeSamples;
        printf("depth-bias check: correlation %.3f, small average %.1f, large average %.1f, %lu size-curve violations, %lu large-floor violations\n",
               sizeStrokeCorrelation, verySmallStrokeAverage, veryLargeStrokeAverage,
               (unsigned long)sizeCurveViolations, (unsigned long)veryLargeFloorViolations);
        if (maximumRate - minimumRate < 0.80 || maximumStroke - minimumStroke < 30 ||
            sizeStrokeCorrelation < 0.70 || sizeStrokeCorrelation > 0.98
            || verySmallSamples < 200 || veryLargeSamples < 50
            || verySmallStrokeAverage + auditShortDimension * 0.05 >= veryLargeStrokeAverage
            || sizeCurveViolations != 0 || veryLargeFloorViolations != 0) {
            fprintf(stderr, "stroke distance is not loosely size-biased\n");
            return 9;
        }

        SEL strokeSelector = NSSelectorFromString(@"strokeDeltaForSquid:previousElapsed:currentElapsed:");
        NSMethodSignature *strokeSignature = [view methodSignatureForSelector:strokeSelector];
        NSInvocation *strokeInvocation = [NSInvocation invocationWithMethodSignature:strokeSignature];
        strokeInvocation.selector = strokeSelector;
        strokeInvocation.target = view;
        id motionSample = sample;
        CGFloat sampleRate = [[sample valueForKey:@"animationRate"] doubleValue];
        CGFloat cycleDuration = 1.0 / (sampleRate * speedScale);
        NSTimeInterval previousMotionTime = 0.137;
        NSTimeInterval currentMotionTime = previousMotionTime + cycleDuration;
        CGFloat measuredCycleDelta = 0.0;
        [strokeInvocation setArgument:&motionSample atIndex:2];
        [strokeInvocation setArgument:&previousMotionTime atIndex:3];
        [strokeInvocation setArgument:&currentMotionTime atIndex:4];
        [strokeInvocation invoke];
        [strokeInvocation getReturnValue:&measuredCycleDelta];
        CGFloat assignedStrokeDistance = [[sample valueForKey:@"strokeDistance"] doubleValue];
        printf("full-cycle displacement check: assigned %.3f, measured %.3f\n",
               assignedStrokeDistance, measuredCycleDelta);
        if (fabs(measuredCycleDelta - assignedStrokeDistance) > 0.001) {
            fprintf(stderr, "runtime displacement did not use the assigned depth-weighted stroke\n");
            return 10;
        }

        SEL frameSelector = NSSelectorFromString(@"animationFrameForCyclePhase:");
        NSMethodSignature *frameSignature = [view methodSignatureForSelector:frameSelector];
        NSInvocation *frameInvocation = [NSInvocation invocationWithMethodSignature:frameSignature];
        frameInvocation.selector = frameSelector;
        frameInvocation.target = view;
        NSUInteger frameCounts[10] = {0};
        for (NSUInteger sampleIndex = 0; sampleIndex < 9500; sampleIndex++) {
            CGFloat cyclePhase = ((CGFloat)sampleIndex + 0.5) / 9500.0;
            NSInteger frameIndex = -1;
            [frameInvocation setArgument:&cyclePhase atIndex:2];
            [frameInvocation invoke];
            [frameInvocation getReturnValue:&frameIndex];
            if (frameIndex >= 0 && frameIndex < 10) frameCounts[frameIndex]++;
        }
        printf("frame dwell check: normal=%lu, extended-a=%lu, extended-b=%lu, closing=%lu\n",
               (unsigned long)frameCounts[0], (unsigned long)frameCounts[7],
               (unsigned long)frameCounts[8], (unsigned long)frameCounts[9]);
        if (frameCounts[0] != 1000 || frameCounts[7] != 750
            || frameCounts[8] != 750 || frameCounts[9] != 1000) {
            fprintf(stderr, "extended-frame dwell timing is incorrect\n");
            return 8;
        }
        if (argc == 4 && strcmp(argv[3], "inverted") == 0) {
            [view setValue:@YES forKey:@"invertHorizontal"];
            [view setValue:@YES forKey:@"invertVertical"];
        }
        NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 1280, 720)
                                                       styleMask:NSWindowStyleMaskBorderless
                                                         backing:NSBackingStoreBuffered defer:NO];
        window.contentView = view;
        [window orderFront:nil];
        // Keep the requested render overrides active throughout this fixture.
        [view setValue:@YES forKey:@"settingsPreviewOnly"];
        [view startAnimation];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
            [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            [png writeToFile:[NSString stringWithUTF8String:argv[2]] atomically:YES];
            printf("native render check: %ldx%ld\n", (long)rep.pixelsWide, (long)rep.pixelsHigh);
            [NSApp terminate:nil];
        });
        [NSApp run];
    }
    return 0;
}
