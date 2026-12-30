#import "../Source/SpaceScene.h"

@interface GSSpaceScene (Test)
- (BOOL)demoActive;
- (double)demoAge;
- (double)demoCompression;
- (BOOL)bounceTest;
- (int)activeCount;
- (int)breakingCount;
- (uint64_t)totalSpawned;
- (double)firstRadius;
@end

int main(void) {
    @autoreleasepool {
        GSSpaceOptions *o=[[GSSpaceOptions alloc] initWithValues:@{@"Count":@4, @"Motion":@2}];
        NSCAssert(o.frequency==4 && o.motion==GSOrbitBounce, @"Legacy count becomes frequency");
        NSSize size=NSMakeSize(1920,1080);
        for (int rate=1;rate<=8;rate+=7) {
            o.frequency=rate;
            GSSpaceScene *scene=[[GSSpaceScene alloc] initWithSeed:902];
            [scene advance:0 size:size options:o];
            double normal=[scene firstRadius];
            o.scale=130;
            [scene advance:0 size:size options:o];
            NSCAssert(fabs([scene firstRadius]-normal*1.3)<1e-6, @"Rescaling preserves variation");
            o.scale=100;
            uint64_t initial=[scene totalSpawned];
            for (int i=0;i<36000;i++) [scene advance:0.1 size:size options:o];
            int arrivals=(int)([scene totalSpawned]-initial);
            printf("Arrival rate %d per five minutes, %d arrivals in one hour\n",rate,arrivals);
            NSCAssert(abs(arrivals-12*rate)<rate*2+1, @"Frequency controls arrivals");
        }
        o.frequency=3;
        for (NSInteger mode=0;mode<=3;mode++) @autoreleasepool {
            o.motion=mode;
            GSSpaceScene *scene=[[GSSpaceScene alloc] initWithSeed:303];
            int encounters=0, last=0, empty=0, maxEmpty=0;
            for (int frame=0;frame<30*3600;frame++) {
                [scene advance:1.0/30 size:size options:o];
                int count=[scene breakingCount];
                if (count>last) encounters++;
                last=count;
                NSCAssert(count%2==0 && [scene activeCount]+count<=12, @"Pairs removed atomically");
                empty=(count+[scene activeCount]) ? 0 : empty+1;
                maxEmpty=MAX(empty,maxEmpty);
            }
            printf("One hour, mode %ld: %d impacts, longest empty interval %.1fs\n",(long)mode,encounters,maxEmpty/30.0);
            NSCAssert((encounters>0)==(mode==GSOrbitExplode), @"Only enabled collisions explode");
            if (mode==GSOrbitBounce) {
                [scene previewImpact];
                [scene advance:0.8 size:size options:o];
                NSCAssert([scene demoCompression]==0, @"No squeeze before contact");
                for (int j=0;j<22;j++) [scene advance:1.0/30 size:size options:o];
                NSCAssert([scene demoCompression]>0.04 && [scene demoCompression]<0.11, @"Subtle squeeze");
                for (int j=0;j<34;j++) [scene advance:1.0/30 size:size options:o];
                NSCAssert([scene demoCompression]==0, @"Fully round on departure");
            }
            if (mode==GSOrbitExplode) {
                [scene previewImpact];
                NSCAssert([scene demoActive] && [scene bounceTest], @"Impact demo");
                o.speed=0;
                [scene advance:4 size:size options:o];
                NSCAssert([scene demoActive] && fabs([scene demoAge]-2.4)<1e-6, @"Slower default");
                o.explosionSpeed=25;
                [scene advance:0 size:size options:o];
                NSCAssert(fabs([scene demoAge]-2.4)<1e-6, @"Live edits keep explosion progress");
                for (int j=0;j<60;j++) [scene advance:1.0/30 size:size options:o];
                NSCAssert(fabs([scene demoAge]-2.9)<1e-6, @"Minimum speed advances independently of drift");
                o.explosionSpeed=150;
                [scene advance:0.6 size:size options:o];
                NSCAssert(![scene breakingCount] && ![scene demoActive], @"Debris fades completely");
            }
        }
    }
    return 0;
}
