#import <Cocoa/Cocoa.h>

typedef NS_ENUM(NSInteger, GSOrbitMode) {
    GSOrbitTogether, GSOrbitIndependent, GSOrbitBounce, GSOrbitExplode
};

@interface GSSpaceOptions : NSObject
@property(nonatomic) GSOrbitMode motion;
@property(nonatomic) BOOL meteors, hideSquids;
@property(nonatomic) NSInteger frequency, scale, speed, explosionSpeed, opacity, stars, brightness;
@property(nonatomic, strong) NSColor *skyColor, *starColor;
- (instancetype)initWithValues:(NSDictionary *)values;
- (NSDictionary *)values;
@end

@interface GSSpaceScene : NSObject
- (instancetype)initWithSeed:(uint64_t)seed;
- (void)advance:(NSTimeInterval)dt size:(NSSize)size options:(GSSpaceOptions *)options;
- (void)drawInBounds:(NSRect)bounds options:(GSSpaceOptions *)options;
- (void)previewImpact;
@end
