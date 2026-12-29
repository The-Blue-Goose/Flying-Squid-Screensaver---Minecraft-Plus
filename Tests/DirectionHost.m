#import <ScreenSaver/ScreenSaver.h>

@interface ScreenSaverView (Routes)
- (void)randomizeSquid:(id)squid forSize:(NSSize)size entering:(BOOL)entering;
@end

static double Number(id object, NSString *key) {
    return [[object valueForKey:key] doubleValue];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:@(argv[1])];
        NSCAssert([bundle load], @"Bundle loads");
        ScreenSaverView *view = [[bundle.principalClass alloc] initWithFrame:NSZeroRect isPreview:NO];
        NSCAssert(!Number(view, @"randomDirections"), @"Random directions default off");
        [view setValue:@YES forKey:@"randomDirections"];
        [view setValue:@YES forKey:@"settingsPreviewOnly"];
        [view setValue:@NO forKey:@"rainbowEnabled"];
        [view setFrameSize:NSMakeSize(2560, 1080)];
        id squid = [[view valueForKey:@"squids"] firstObject];
        int edges[4]={0};
        for (int mode=0;mode<2;mode++) {
            [view setValue:@(mode) forKey:@"motionStyle"];
            [view setFrameSize:mode ? NSMakeSize(1080, 1920) : NSMakeSize(2560, 1080)];
            NSSize size=view.bounds.size;
            for (int i=0;i<400;i++) @autoreleasepool {
                [view randomizeSquid:squid forSize:size entering:YES];
                BOOL across=[[squid valueForKey:@"crossesWidth"] boolValue];
                double half=Number(squid,@"size")/2;
                double x=Number(squid,@"x")+half, y=Number(squid,@"y")+half;
                double dx=Number(squid,@"headingX"), dy=Number(squid,@"headingY");
                NSCAssert(fabs(hypot(dx,dy)-1)<1e-8, @"Unit direction preserves stroke distance");
                double along=across ? x : y, cross=across ? y : x;
                double span=across ? size.width : size.height, breadth=across ? size.height : size.width;
                double direction=across ? dx : dy, slope=(across ? dy : dx)/direction;
                NSCAssert(direction>0 ? along<0 : along>span, @"Start outside the incoming edge");
                edges[(across ? 0 : 2)+(direction<0)]++;
                double left=cross-along*slope, right=cross+(span-along)*slope;
                NSCAssert(left>0 && left<breadth && right>0 && right<breadth, @"Cross opposite edges within bounds");
                [view setValue:@0 forKey:@"lastFrameTime"];
                [view animateOneFrame];
                double tx=Number(squid,@"x")+half-x, ty=Number(squid,@"y")+half-y;
                NSCAssert(fabs(tx*dy-ty*dx)<1e-7 && tx*dx+ty*dy>=-1e-8, @"Movement follows the selected heading");
                [squid setValue:@(direction>0 ? span+200 : -200) forKey:across ? @"x" : @"y"];
                [view animateOneFrame];
                NSCAssert(Number(squid,@"headingX")!=dx || Number(squid,@"headingY")!=dy, @"New heading after exit");
            }
        }
        for (int i=0;i<4;i++) NSCAssert(edges[i]>0, @"Every edge supplies new passes");
        printf("PASS: 800 opposite-edge routes in Smooth and Original, entries %d/%d/%d/%d\n",
               edges[0],edges[1],edges[2],edges[3]);
    }
    return 0;
}
