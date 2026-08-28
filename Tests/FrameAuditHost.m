#import <Cocoa/Cocoa.h>
#import <ScreenSaver/ScreenSaver.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3) return 2;
        [NSApplication sharedApplication];
        NSBundle *bundle = [NSBundle bundleWithPath:[NSString stringWithUTF8String:argv[1]]];
        NSError *error = nil;
        if (![bundle loadAndReturnError:&error]) return 3;
        ScreenSaverView *view = [[bundle.principalClass alloc] initWithFrame:NSMakeRect(0, 0, 64, 64)
                                                                   isPreview:YES];
        id squid = [[view valueForKey:@"squids"] firstObject];
        [squid setValue:@0.0 forKey:@"x"];
        [squid setValue:@0.0 forKey:@"y"];
        [squid setValue:@64.0 forKey:@"size"];
        [squid setValue:@1.0 forKey:@"animationRate"];
        [squid setValue:@0.0 forKey:@"phase"];
        [squid setValue:@NO forKey:@"regular"];
        [view setValue:[NSMutableArray arrayWithObject:squid] forKey:@"squids"];
        [view setValue:@100.0 forKey:@"speedPercent"];
        [view setValue:@1 forKey:@"motionStyle"];

        NSString *directory = [NSString stringWithUTF8String:argv[2]];
        for (NSInteger frame = 0; frame < 10; frame++) {
            [view setValue:@((frame + 0.25) / 10.0) forKey:@"elapsed"];
            NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
            [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            NSString *path = [directory stringByAppendingPathComponent:
                [NSString stringWithFormat:@"rendered-frame-%ld.png", (long)frame]];
            [png writeToFile:path atomically:YES];
            printf("frame %ld: %ldx%ld\n", (long)frame, (long)rep.pixelsWide, (long)rep.pixelsHigh);
        }
    }
    return 0;
}
