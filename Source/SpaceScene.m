#import "SpaceScene.h"

static NSColor *ReadColor(NSDictionary *values, NSString *key, NSColor *fallback) {
    NSArray *rgb = values[key];
    if (![rgb isKindOfClass:NSArray.class] || rgb.count != 3) return fallback;
    for (id v in rgb) if (![v isKindOfClass:NSNumber.class]) return fallback;
    return [NSColor colorWithSRGBRed:[rgb[0] doubleValue] green:[rgb[1] doubleValue]
                               blue:[rgb[2] doubleValue] alpha:1];
}

static NSArray *RGB(NSColor *color) {
    NSColor *c = [color colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
    return @[@(c.redComponent), @(c.greenComponent), @(c.blueComponent)];
}

static NSInteger Setting(NSDictionary *v, NSString *key, NSInteger initial, NSInteger low, NSInteger high) {
    NSNumber *n = v[key];
    return [n isKindOfClass:NSNumber.class] ? MIN(high, MAX(low, n.integerValue)) : initial;
}

@implementation GSSpaceOptions
- (instancetype)initWithValues:(NSDictionary *)v {
    if ((self = [super init])) {
        _motion = Setting(v, @"Motion", GSOrbitTogether, 0, GSOrbitExplode);
        _meteors = Setting(v, @"Meteors", 0, 0, 1);
        _hideSquids = Setting(v, @"HideSquids", 0, 0, 1);
        _frequency = Setting(v, @"Frequency", Setting(v, @"Count", 3, 1, 6), 1, 8);
        _scale = Setting(v, @"Scale", 100, 60, 140);
        _speed = Setting(v, @"Speed", 100, 0, 300);
        _explosionSpeed = Setting(v, @"ExplosionSpeed", 60, 25, 150);
        _opacity = Setting(v, @"Opacity", 82, 0, 100);
        _stars = Setting(v, @"Stars", 360, 0, 1600);
        _brightness = Setting(v, @"Brightness", 76, 0, 100);
        _skyColor = ReadColor(v, @"Sky", [NSColor colorWithSRGBRed:0.014 green:0.021 blue:0.066 alpha:1]);
        _starColor = ReadColor(v, @"Starlight", [NSColor colorWithSRGBRed:0.82 green:0.90 blue:1 alpha:1]);
    }
    return self;
}
- (NSDictionary *)values {
    return @{@"Motion":@(_motion), @"Meteors":@(_meteors), @"HideSquids":@(_hideSquids),
             @"Frequency":@(_frequency), @"ExplosionSpeed":@(_explosionSpeed),
             @"Scale":@(_scale), @"Speed":@(_speed), @"Opacity":@(_opacity),
             @"Stars":@(_stars), @"Brightness":@(_brightness),
             @"Sky":RGB(_skyColor), @"Starlight":RGB(_starColor)};
}
@end

static double Random01(uint64_t i) {
    i += 0x9e3779b97f4a7c15ULL;
    i = (i ^ (i >> 30)) * 0xbf58476d1ce4e5b9ULL;
    i = (i ^ (i >> 27)) * 0x94d049bb133111ebULL;
    return (i ^ (i >> 31)) * 0x1p-64;
}

// Render once on a coarse grid. Quantized light and stepped cloud bands
// keep the silhouette and surface details crisp at large display sizes.
typedef NS_ENUM(int, Surface) { Gas, Ringed, Ocean, Rocky };
typedef struct {
    double x,y,vx,vy,radius,baseRadius;
    double nx,ny,contactAge,squeeze,departure;
    uint64_t seed;
    Surface surface;
    int palette;
    BOOL active;
} GSBody;

static NSBitmapImageRep *World(GSBody body) {
    static const unsigned palette[][6] = {
        {0x492451,0x9b445f,0xd26956,0xf39b62,0xffce8c,0xffe5bf},
        {0x28245a,0x463a91,0x6655ba,0x9382e3,0xc9b2ff,0xffdfef},
        {0x0e3055,0x125388,0x127a99,0x30b7ac,0x92ddc5,0xe2fff1},
        {0x47213e,0x912858,0xb73f71,0xe86387,0xffaa9d,0xffecce},
        {0x173a56,0x26699b,0x448ed0,0x70b9e9,0xb7ebff,0xf5ffff},
        {0x443045,0x915257,0xbd794a,0xe8b064,0xffd78f,0xfff0cf},
        {0x243344,0x246055,0x478558,0x83b76c,0xbfe897,0xfff8cb},
        {0x461833,0x832339,0xbe423b,0xee6550,0xffab72,0xffe1b6},
        {0x281b46,0x502672,0x8251a4,0xb071c9,0xedafe5,0xffede3}
    };
    uint64_t seed=body.seed;
    // Interpolate a whole tonal ramp, keeping highlights and shadows related.
    double blend=body.surface==Ocean ? 0 : 0.32*Random01(seed+2);
    int secondary=(int)(Random01(seed+3)*9);
    unsigned char ramp[6][3];
    for (int j=0;j<6;j++) for (int c=0;c<3;c++) {
        int shift=16-c*8;
        double a=(palette[body.palette][j]>>shift)&255;
        double b=(palette[secondary][j]>>shift)&255;
        ramp[j][c]=lrint(a+(b-a)*blend);
    }
    const double radius = 48;
    BOOL rings = body.surface==Ringed;
    const int width = rings ? 180 : 96;
    const int height = 96;
    BOOL storm = body.surface==Gas;
    double angle = (Random01(seed)<0.5 ? -1 : 1)*(0.12+Random01(seed+4)*0.32);
    double tilt=0.17+0.12*Random01(seed+5);
    double eyeX=Random01(seed+6)*0.92-0.46, eyeY=Random01(seed+7)*0.86-0.43;
    double eyeScale=0.78+0.49*Random01(seed+8);
    double bands=11+Random01(seed+9)*11, coast=4+Random01(seed+10)*5;
    double gap=1.47+Random01(seed+11)*0.23;
    double ca = cos(angle), sa = sin(angle), offset = 6.28*Random01(seed+1);
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
        pixelsWide:width pixelsHigh:height bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
        isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    if (!rep) return nil;
    memset(rep.bitmapData, 0, height*rep.bytesPerRow);
    for (int row=0; row<height; row++) for (int col=0; col<width; col++) {
        double u=(col+0.5-width/2)/radius, v=(row+0.5-height/2)/radius;
        double x=u*ca+v*sa, y=v*ca-u*sa, r2=x*x+y*y;
        double orbit=hypot(x,y/tilt);
        BOOL belt = rings && (r2>1 || y>0) &&
            ((orbit>1.18 && orbit<1.32) || (orbit>1.37 && orbit<gap) || (orbit>gap+0.05 && orbit<1.84));
        if (!belt && r2>1) continue;
        int tone;
        double light;
        if (belt) {
            tone = orbit<1.32 ? 2 : orbit<1.44 ? 5 : orbit<1.59 ? 4 : orbit<gap ? 3 : 5;
            light = (y<0 && x>0 && x<1.28) ? 0.38 : (y>0 ? 1.02 : 0.78);
        } else {
            double z=sqrt(MAX(0,1-r2));
            double lon=atan2(x,z), lat=asin(y);
            double band=lat+0.034*sin(5*lon+offset+lat*8)+0.017*sin(lon*11+lat*24);
            double eye=hypot((x-eyeX)*0.87,(y-eyeY)*1.68)/eyeScale;
            if (storm) band+=0.095*sin(eye*29+lon*3)*exp(-eye*3);
            double swirls=sin(band*bands+offset)+0.45*sin(band*33)+0.32*cos(band*68-lon);
            tone = 3 + (int)round(swirls);
            if (storm && eye<0.245) tone = eye<0.077 ? 1 : eye<0.12 ? 2 : eye<0.16 ? 3 : eye<0.215 ? 5 : 4;
            if (!rings && !storm) {
                double land=sin(lon*coast+offset+sin(lat*8))+cos(lat*8+lon*2)+0.45*sin(21*lon-12*lat)+0.22*sin(36*lat+lon*15);
                tone = land>1.25 ? 4 : land>0.46 ? 3 : land>0.22 ? 2 : 1;
                if (fabs(y)>0.83+0.045*sin(lon*9) || swirls>1.39) tone=5;
            }
            double diffuse=-0.62*u-0.56*v+0.55*z;
            light=0.17+0.86*floor(7*MAX(0,diffuse)+0.35)/7;
            if (rings && y>0 && hypot(x,(y-0.08)/tilt)>1.18 && hypot(x,(y-0.08)/tilt)<1.72) light*=0.50;
            if (z<0.2) { tone=5; light=diffuse>0 ? 1 : 0.30; }
        }
        tone=MIN(5,MAX(0,tone));
        unsigned char *p=rep.bitmapData+row*rep.bytesPerRow+col*4;
        for (int c=0; c<3; c++) p[c]=MIN(255,lrint(ramp[tone][c]*light));
        p[3]=255;
    }
    return rep;
}

// Each impact uses the actual planet pixels. A jittered Voronoi partition
// gives the fragments jagged boundaries that line up before they separate.
enum { MaxWorlds=12, GridX=16, GridY=9 };
static double Unit(double v) { return MIN(1.0,MAX(0.0,v)); }
static double Smooth(double t) { t=Unit(t); return t*t*(3-2*t); }
static const double BreakupDuration=3.6;

typedef struct {
    double x,y,vx,vy,spin,delay,life;
    double angle,tx,ty,heat,fade;
    int left,top,right,bottom;
    BOOL occupied;
    unsigned char *data;
} Fragment;
typedef struct {
    short x,y;
    unsigned char rgb[3],piece;
    float core,arrival,seam;
} CrustPixel;

@interface GSBreakup : NSObject
- (instancetype)initWithBody:(GSBody)p toward:(GSBody)other artwork:(NSBitmapImageRep *)art;
- (void)drawAtAge:(double)t context:(CGContextRef)context side:(double)side;
@end

@implementation GSBreakup {
    GSBody _body;
    Fragment _parts[GridX*GridY];
    NSMutableData *_pixels;
    int _length;
    NSBitmapImageRep *_tiles[GridX*GridY];
    double _nx,_ny;
}

- (instancetype)initWithBody:(GSBody)p toward:(GSBody)other artwork:(NSBitmapImageRep *)art {
    if (!(self=[super init])) return nil;
    _body=p;
    double d=MAX(0.00001,hypot(other.x-p.x,other.y-p.y));
    _nx=(other.x-p.x)/d;
    _ny=(p.y-other.y)/d; // Bitmap rows run downwards.
    if (!art) return nil;
    for (int i=0;i<GridX*GridY;i++) {
        uint64_t s=p.seed+1000+i*19;
        Fragment *f=&_parts[i];
        f->x=(i%GridX-GridX/2.0+0.12+0.76*Random01(s))*12;
        f->y=(i/GridX-GridY/2.0+0.12+0.76*Random01(s+1))*12;
        double direction=atan2(f->y-_ny*19,f->x-_nx*19)+0.84*(Random01(s+2)-0.5);
        double speed=18+Random01(s+3)*44;
        f->vx=cos(direction)*speed-_nx*7;
        f->vy=sin(direction)*speed-_ny*7;
        f->spin=Random01(s+4)*3.8-1.9;
        f->delay=0.18+0.005*hypot(f->x-48*_nx,f->y-48*_ny)+0.12*Random01(s+5);
        f->life=1.0+Random01(s+6)*1.65;
    }
    _pixels=[NSMutableData dataWithLength:art.pixelsWide*art.pixelsHigh*sizeof(CrustPixel)];
    CrustPixel *pixels=_pixels.mutableBytes;
    for (int row=0;row<art.pixelsHigh;row++) for (int col=0;col<art.pixelsWide;col++) {
        unsigned char *source=art.bitmapData+row*art.bytesPerRow+4*col;
        if (!source[3]) continue;
        CrustPixel *v=&pixels[_length++];
        memcpy(v->rgb,source,3);
        v->x=col-art.pixelsWide/2;
        v->y=row-art.pixelsHigh/2;
        double nearest=1e6, second=1e6;
        for (int i=0;i<GridX*GridY;i++) {
            double x=v->x-_parts[i].x, y=v->y-_parts[i].y;
            double dist=x*x+y*y;
            if (dist<nearest) {
                second=nearest; nearest=dist; v->piece=i;
            } else if (dist<second) second=dist;
        }
        Fragment *f=&_parts[v->piece];
        if (!f->occupied) {
            f->left=f->right=v->x;
            f->top=f->bottom=v->y;
            f->occupied=YES;
        } else {
            f->left=MIN(f->left,v->x); f->right=MAX(f->right,v->x);
            f->top=MIN(f->top,v->y); f->bottom=MAX(f->bottom,v->y);
        }
        double noise=Random01(p.seed+row*256+col);
        v->seam=Unit(1-(sqrt(second)-sqrt(nearest))/3.8);
        v->core=Unit(1-hypot(v->x,v->y)/39+noise*0.17);
        double fromImpact=hypot(v->x-48*_nx,v->y-48*_ny);
        v->arrival=fromImpact*0.0055+noise*0.048;
        if (fromImpact<23) v->core=MAX(v->core,1-fromImpact/26);
    }
    // Build tight textures once. The original colors and fracture edges
    // stay fixed in local coordinates as each piece moves through the sky.
    for (int i=0;i<GridX*GridY;i++) {
        Fragment *f=&_parts[i];
        if (!f->occupied) continue;
        int width=f->right-f->left+1, height=f->bottom-f->top+1;
        _tiles[i]=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:width pixelsHigh:height
            bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace
            bytesPerRow:width*4 bitsPerPixel:0];
        if (!_tiles[i]) return nil;
        memset(_tiles[i].bitmapData,0,height*width*4);
    }
    return self;
}

- (void)drawAtAge:(double)t context:(CGContextRef)context side:(double)side {
    for (int i=0;i<GridX*GridY;i++) {
        Fragment *f=&_parts[i];
        if (!f->occupied) continue;
        double age=MAX(0,t-f->delay);
        // Reacquire the writable storage after the previous CGImage snapshot.
        f->data=_tiles[i].bitmapData;
        // A short ease-in releases each shard from the crust, followed by
        // gentle deceleration. Transforms remain fractional until rasterized.
        double travel=log1p((age-0.08*(-expm1(-age/0.08)))*1.4)/1.4;
        f->angle=f->spin*travel;
        f->tx=f->x+travel*f->vx; f->ty=f->y+travel*f->vy;
        f->heat=Unit(1-age/f->life);
        f->fade=Smooth((f->life-age)*1.6);
    }
    CrustPixel *pixels=_pixels.mutableBytes;
    for (int i=0;i<_length;i++) {
        CrustPixel v=pixels[i];
        Fragment *f=&_parts[v.piece];
        if (f->fade<=0) continue;
        double wave=Smooth((t-v.arrival)*6);
        double heat=wave*Unit(0.14+v.seam*0.76+v.core*1.55)*f->heat;
        double crust=(1-wave*0.78)*f->heat;
        int offset=(v.y-f->top)*(f->right-f->left+1)+(v.x-f->left);
        unsigned char *out=f->data+4*offset;
        out[0]=lrint(f->fade*MIN(255,crust*v.rgb[0]+heat*415));
        out[1]=lrint(f->fade*MIN(255,crust*v.rgb[1]+heat*heat*(94+125*v.core)));
        out[2]=lrint(f->fade*MIN(255,crust*v.rgb[2]+heat*heat*heat*(12+70*v.core)));
        out[3]=lrint(255*f->fade);
    }
    CGContextSaveGState(context);
    double scale=_body.radius*side/48;
    CGContextTranslateCTM(context,(_body.x+_body.vx*t)*side,(_body.y+_body.vy*t)*side);
    CGContextScaleCTM(context,scale,scale);
    for (int i=0;i<GridX*GridY;i++) {
        Fragment *f=&_parts[i];
        if (!f->occupied || f->fade<=0) continue;
        CGContextSaveGState(context);
        CGContextTranslateCTM(context,f->tx,-f->ty);
        CGContextRotateCTM(context,-f->angle);
        CGRect dst=CGRectMake(f->left-f->x,f->y-f->bottom-1,f->right-f->left+1,f->bottom-f->top+1);
        CGContextDrawImage(context,dst,_tiles[i].CGImage);
        CGContextRestoreGState(context);
    }
    // Keep sparks on the same clock and coordinate system as the debris.
    for (int i=0;i<145;i++) {
        uint64_t seed=_body.seed+16000+i*7;
        double age=t-Random01(seed)*0.42;
        if (age<=0) continue;
        double heat=Unit(1-age/(0.6+1.6*Random01(seed+1)));
        if (heat<=0) continue;
        double angle=Random01(seed+2)*M_PI*2;
        double dist=(35+125*Random01(seed+3))*log1p(age);
        double x=_nx*48+dist*cos(angle), y=_ny*48+dist*sin(angle);
        CGContextSetRGBFillColor(context,1,0.745*heat,0.29*heat,heat);
        CGContextFillRect(context,CGRectMake(x-0.5,-y-0.5,1,1));
    }
    CGContextRestoreGState(context);
}
@end

// Keep the elastic impulse for the trajectory. During contact, ease the
// visible surfaces inward along their shared normal, then release them.
static const double ContactTime=1.55;
static double Compression(GSBody p) {
    double phase=p.contactAge/ContactTime;
    if (!p.squeeze || phase>=1) return 0;
    return p.squeeze*(phase<0.43 ? Smooth(phase/0.43) : Smooth((1-phase)/0.57));
}

static void DrawWorld(CGContextRef context, NSRect bounds, double side, GSBody p, NSBitmapImageRep *art) {
    if (!art) return;
    double r=p.radius*side, rx=r*art.pixelsWide/art.pixelsHigh;
    double cx=p.x*side, cy=p.y*side;
    double strain=Compression(p);
    if (strain<=0) {
        NSRect dest=NSMakeRect(cx-rx,cy-r,2*rx,2*r);
        if (NSIntersectsRect(dest,bounds)) CGContextDrawImage(context,dest,art.CGImage);
        return;
    }
    // Keep the two faces touching through compression. Let the post-impact
    // velocities take over smoothly as both bodies recover their shape.
    double release=Smooth((p.contactAge/ContactTime-0.43)/0.57);
    double offset=r*strain+side*p.departure*p.contactAge*(1-release);
    CGContextSaveGState(context);
    CGContextTranslateCTM(context,cx+p.nx*offset,cy+p.ny*offset);
    double axis=atan2(p.ny,p.nx);
    CGContextRotateCTM(context,axis);
    CGContextScaleCTM(context,1-strain,1/sqrt(1-strain));
    CGContextRotateCTM(context,-axis);
    CGContextDrawImage(context,CGRectMake(-rx,-r,2*rx,2*r),art.CGImage);
    CGContextRestoreGState(context);
}

static void BeginContact(GSBody *p,double nx,double ny,double closing,double weight) {
    double squeeze=0.085*Unit(closing/0.018)*(0.65+0.55*weight);
    if (squeeze<Compression(*p)) return;
    p->nx=nx; p->ny=ny;
    p->contactAge=0;
    p->squeeze=squeeze;
    p->departure=closing*weight;
}

static void Bounce(GSBody *a, GSBody *b) {
    double dx=b->x-a->x, dy=b->y-a->y, distance=hypot(dx,dy);
    double overlap=a->radius+b->radius-distance;
    if (overlap<=0) return;
    double nx=distance>0 ? dx/distance : 1, ny=distance>0 ? dy/distance : 0;
    // Use projected area as mass. Correct overlap even after a scale edit.
    double ma=a->radius*a->radius, mb=b->radius*b->radius;
    double wa=mb/(ma+mb), wb=1-wa;
    a->x-=nx*overlap*wa; a->y-=ny*overlap*wa;
    b->x+=nx*overlap*wb; b->y+=ny*overlap*wb;
    double closing=(a->vx-b->vx)*nx+(a->vy-b->vy)*ny;
    if (closing<=0) return;
    BeginContact(a,nx,ny,closing,wa);
    BeginContact(b,-nx,-ny,closing,wb);
    a->vx-=2*closing*nx*wa; a->vy-=2*closing*ny*wa;
    b->vx+=2*closing*nx*wb; b->vy+=2*closing*ny*wb;
}

@implementation GSSpaceScene {
    uint64_t _seed, _sequence;
    GSBody _worlds[MaxWorlds];
    NSBitmapImageRep *_art[MaxWorlds];
    GSBreakup *_breakup[MaxWorlds];
    double _impactAge[MaxWorlds];
    NSSize _size;
    NSInteger _mode, _frequency;
    double _time, _meteorStart, _untilArrival;
    uint64_t _meteorIndex;
    BOOL _showMeteors;
    int _lastPalette;
    GSBreakup *_demo[2];
    GSBody _demoBodies[2];
    NSBitmapImageRep *_demoArt[2];
    GSOrbitMode _demoMode;
    double _demoAge;
}

- (instancetype)initWithSeed:(uint64_t)seed {
    if ((self=[super init])) { _seed=seed; _mode=-1; _lastPalette=-1; }
    return self;
}

static void SetVelocity(GSBody *p, GSOrbitMode mode) {
    double a=Random01(p->seed+24)*M_PI*2;
    double speed=0.007+0.006*Random01(p->seed+25);
    p->vx=mode==GSOrbitTogether ? -0.01 : speed*cos(a);
    p->vy=mode==GSOrbitTogether ? 0 : speed*sin(a);
}

- (void)spawn:(int)i initial:(BOOL)initial options:(GSSpaceOptions *)o {
    double side=MIN(_size.width,_size.height), w=_size.width/side, h=_size.height/side;
    uint64_t s=_seed+(++_sequence)*0x9e3779b97f4a7c15ULL;
    GSBody p={.active=YES,.seed=s};
    double roll=Random01(s+20);
    p.surface=roll<0.33 ? Gas : roll<0.63 ? Ringed : roll<0.82 ? Ocean : Rocky;
    if (initial && i<3) {
        // Give each run a gas giant, a ringed world and a familiar ocean world.
        // Vary which of the two giants takes the lead.
        p.surface=(i<2 && Random01(_seed+55)<0.5) ? (Surface)(1-i) : (Surface)i;
    }
    // Favor warm and purple ramps without tying a color to a type of planet.
    static const int ramps[]={0,1,3,4,5,6,7,8,0,1,4};
    int index=(int)(Random01(s+21)*11);
    if (ramps[index]==_lastPalette) index=(index+1)%11;
    p.palette=p.surface==Ocean ? 2 : ramps[index];
    _lastPalette=p.palette;
    double base[]={0.197,0.226,0.122,0.143};
    p.baseRadius=base[p.surface]*(0.78+0.44*Random01(s+22));
    p.radius=p.baseRadius*o.scale/100;
    SetVelocity(&p,o.motion);
    if (initial) {
        // Mirror and jitter the opening composition while reserving space for rings.
        static const double layout[][2]={{0.215,0.35},{0.73,0.655},{0.53,0.16},
            {0.13,0.86},{0.915,0.18},{0.415,0.82},{0.9,0.91},{0.34,0.12}};
        double x=layout[i][0]+0.086*(Random01(s+27)-0.5);
        double y=layout[i][1]+0.108*(Random01(s+28)-0.5);
        p.x=w*(Random01(_seed+50)<0.5 ? x : 1-x);
        p.y=h*(Random01(_seed+51)<0.5 ? y : 1-y);
    } else {
        // Pick a point in the central field and trace the trajectory backwards
        // to the first fully invisible position beyond an incoming edge.
        double x=w*(0.16+0.68*Random01(s+26)), y=h*(0.16+0.68*Random01(s+27));
        double rx=p.radius*(p.surface==Ringed ? 1.86 : 1.01);
        double tx=(p.vx>0 ? x+rx : w+rx-x)/MAX(1e-9,fabs(p.vx));
        double ty=(p.vy>0 ? y+p.radius : h+p.radius-y)/MAX(1e-9,fabs(p.vy));
        p.x=x-p.vx*MIN(tx,ty);
        p.y=y-p.vy*MIN(tx,ty);
    }
    _worlds[i]=p;
    _art[i]=nil;
    _breakup[i]=nil;
}

- (void)explode:(int)i toward:(GSBody)other {
    GSBody p=_worlds[i];
    if (!_art[i]) _art[i]=World(p);
    _breakup[i]=[[GSBreakup alloc] initWithBody:p toward:other artwork:_art[i]];
    _impactAge[i]=0;
    _worlds[i].active=NO;
    _art[i]=nil;
}

- (void)previewImpact {
    if ((_mode!=GSOrbitExplode && _mode!=GSOrbitBounce) || _size.width<=0 || _size.height<=0) return;
    double side=MIN(_size.width,_size.height);
    GSBody a=_worlds[0], b=_worlds[1];
    if (!b.radius) {
        b=a; b.seed+=47; b.surface=Ringed; b.palette=(a.palette+1)%9;
        b.radius*=0.85;
    }
    a.x=_size.width/(2*side)-a.radius;
    b.x=_size.width/(2*side)+b.radius;
    a.y=b.y=_size.height/(2*side);
    _demoMode=_mode;
    _demoAge=0;
    _demoArt[0]=World(a);
    _demoArt[1]=World(b);
    if (_mode==GSOrbitBounce) {
        a.squeeze=b.squeeze=0;
        a.vx=0.012; b.vx=-0.012; a.vy=b.vy=0;
        // Begin just before contact and run the same solver as playback.
        a.x-=0.01; b.x+=0.01;
        _demoBodies[0]=a; _demoBodies[1]=b;
    } else {
        _demo[0]=[[GSBreakup alloc] initWithBody:a toward:b artwork:_demoArt[0]];
        _demo[1]=[[GSBreakup alloc] initWithBody:b toward:a artwork:_demoArt[1]];
    }
}

- (void)advanceDemo:(double)dt explosionDelta:(double)explosionDelta {
    if (!_demoMode) return;
    BOOL bounce=_demoMode==GSOrbitBounce;
    _demoAge+=bounce ? dt : explosionDelta;
    if (_mode!=_demoMode || _demoAge>=(bounce ? 4.0 : BreakupDuration)) {
        _demoMode=0;
        _demo[0]=nil; _demo[1]=nil;
        _demoArt[0]=nil; _demoArt[1]=nil;
    } else if (bounce && dt>0) {
        for (int i=0;i<2;i++) {
            _demoBodies[i].x+=_demoBodies[i].vx*dt;
            _demoBodies[i].contactAge+=dt;
        }
        Bounce(&_demoBodies[0],&_demoBodies[1]);
    }
}

- (void)advance:(NSTimeInterval)dt size:(NSSize)size options:(GSSpaceOptions *)o {
    if (size.width<=0 || size.height<=0) return;
    _time+=dt;
    // Integrate the rate so changing it mid-explosion never skips or rewinds.
    double explosionDelta=dt*o.explosionSpeed/100.0;
    if (o.meteors && !_showMeteors) _meteorStart=_time+0.65;
    _showMeteors=o.meteors;
    if (_showMeteors && _time>_meteorStart+11) {
        _meteorIndex++;
        _meteorStart=_time+20+Random01(_seed+_meteorIndex)*45;
    }
    double side=MIN(size.width,size.height), w=size.width/side, h=size.height/side;
    NSSize previous=_size;
    _size=size;
    double travel=dt*o.speed/100;
    if (_frequency!=o.frequency) {
        // Reflect the new density immediately in Options, then stagger arrivals.
        int target=MIN(8,MAX(1,o.frequency));
        for (int i=0;i<MaxWorlds;i++) {
            if (i<target && !_worlds[i].active) [self spawn:i initial:YES options:o];
            if (i>=target) {
                _worlds[i].active=NO; _art[i]=nil; _breakup[i]=nil;
            }
        }
        _frequency=o.frequency;
        _untilArrival=(0.25+0.5*Random01(_seed+31))/_frequency;
    }
    int available=-1;
    for (int i=0;i<MaxWorlds;i++) {
        if (_breakup[i]) {
            _impactAge[i]+=explosionDelta;
            if (_impactAge[i]>=BreakupDuration) _breakup[i]=nil;
        }
        GSBody *p=&_worlds[i];
        if (!p->active) {
            if (!_breakup[i] && available<0) available=i;
            continue;
        }
        if (previous.width>0 && previous.height>0 && !NSEqualSizes(size,previous)) {
            double prior=MIN(previous.width,previous.height);
            p->x*=w*prior/previous.width;
            p->y*=h*prior/previous.height;
        }
        p->radius=p->baseRadius*o.scale/100;
        if (_mode!=o.motion) {
            p->squeeze=0;
            SetVelocity(p,o.motion);
        }
        if (p->squeeze && (p->contactAge+=travel)>=ContactTime) p->squeeze=0;
        p->x+=p->vx*travel;
        p->y+=p->vy*travel;
        double rx=p->radius*(p->surface==Ringed ? 1.86 : 1.01);
        if ((p->vx<=0 && p->x < -rx) || (p->vx>=0 && p->x>w+rx) ||
            (p->vy<=0 && p->y < -p->radius) || (p->vy>=0 && p->y>h+p->radius)) {
            p->active=NO; _art[i]=nil;
            if (available<0) available=i;
        }
    }
    _mode=o.motion;
    [self advanceDemo:dt explosionDelta:explosionDelta];
    if (_mode==GSOrbitBounce && travel>0) {
        for (int pass=0;pass<4;pass++) {
            for (int i=0;i<MaxWorlds;i++) for (int j=0;j<i;j++) {
                if (_worlds[i].active && _worlds[j].active)
                    Bounce(&_worlds[i],&_worlds[j]);
            }
        }
    }
    if (_mode==GSOrbitExplode && travel>0) {
        for (int i=0;i<MaxWorlds;i++) for (int j=0;j<i;j++) {
            GSBody a=_worlds[i], b=_worlds[j];
            if (!a.active || !b.active) continue;
            double x=b.x-a.x, y=b.y-a.y;
            if (x*(a.vx-b.vx)+y*(a.vy-b.vy)<=0 || hypot(x,y)>a.radius+b.radius) continue;
            double f=a.radius/(a.radius+b.radius);
            double cx=a.x+x*f, cy=a.y+y*f;
            if (cx<0 || cx>w || cy<0 || cy>h) continue;
            [self explode:i toward:b];
            [self explode:j toward:a];
        }
    }
    // Avoid long empty spells after the last planet exits or breaks up.
    if (_frequency>1) {
        BOOL empty=YES;
        for (int i=0;i<MaxWorlds;i++) if (_worlds[i].active) empty=NO;
        if (empty) _untilArrival=MIN(_untilArrival,0.014);
    }
    if (o.speed>0) _untilArrival-=dt/300;
    if (o.speed>0 && available>=0 && _untilArrival<=0) {
        [self spawn:available initial:NO options:o];
        _untilArrival=(0.72+0.56*Random01(_seed+_sequence*331))/_frequency;
    }
}

#if defined(GS_TEST_PHYSICS)
- (BOOL)demoActive { return _demoMode!=0; }
- (double)demoAge { return _demoAge; }
- (double)demoCompression { return Compression(_demoBodies[0]); }
- (BOOL)bounceTest {
    GSBody a={.x=0,.vx=1,.radius=1}, b={.x=1.95,.vx=-1,.radius=1};
    Bounce(&a,&b);
    return a.vx==-1 && b.vx==1 && fabs(b.x-a.x-2)<1e-6 &&
        a.squeeze>0 && a.nx==1 && b.nx==-1 && a.squeeze==b.squeeze;
}
- (int)activeCount {
    int n=0;
    for (int i=0;i<MaxWorlds;i++) n+=_worlds[i].active;
    return n;
}
- (int)breakingCount {
    int n=0;
    for (int i=0;i<MaxWorlds;i++) n+=_breakup[i]!=nil;
    return n;
}
- (uint64_t)totalSpawned { return _sequence; }
- (double)firstRadius { return _worlds[0].radius; }
#endif

- (void)drawInBounds:(NSRect)bounds options:(GSSpaceOptions *)o {
    [o.skyColor setFill];
    NSRectFill(bounds);
    double w=bounds.size.width,h=bounds.size.height,side=MIN(w,h);
    if (side<=0) return;
    double pixel=MAX(0.65,MIN(2.5,side/850));
    CGContextRef context=NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(context);
    CGContextSetFillColorWithColor(context,o.starColor.CGColor);
    CGContextSetBlendMode(context,kCGBlendModeNormal);
    for (NSInteger i=0;i<o.stars && o.brightness>0;i++) {
        uint64_t s=_seed+13*i+500;
        double x=round(Random01(s)*w), y=round(Random01(s+1)*h);
        double power=Random01(s+2);
        double pulse=0.5+0.5*sin(_time*(1.1+Random01(s+3)*3.7)+Random01(s+4)*6.28);
        double alpha=o.brightness/100.0*(0.22+0.78*power)*(0.28+0.72*pulse);
        double a=pixel*(power>0.91 ? 1.7 : 1);
        CGContextSetAlpha(context,alpha);
        CGContextFillRect(context,CGRectMake(x,y,a,a));
        if (power>0.94) {
            CGContextSetAlpha(context,alpha*pulse*pulse*0.62);
            CGContextFillRect(context,CGRectMake(x-a*1.3,y,a*3.6,a));
            CGContextFillRect(context,CGRectMake(x,y-a*1.3,a,a*3.6));
        }
    }
    double t=(_time-_meteorStart)/11;
    if (_showMeteors && t>=0 && t<1) {
        uint64_t s=_seed+_meteorIndex*67;
        double sign=Random01(s+1)>0.5 ? 1 : -1;
        double x=(sign>0 ? t : 1-t)*w*1.22-w*0.11;
        double y=(0.49+0.47*Random01(s+2))*h-t*h*0.39;
        for (int j=17;j>=0;j--) {
            double fade=1-j/18.0, a=pixel*(j==0 ? 3 : 1.65*fade+0.55);
            CGContextSetAlpha(context,fade*fade*(j==0 ? 1 : 0.72));
            CGContextFillRect(context,CGRectMake(round(x-sign*j*pixel*2),round(y+j*pixel*0.64*h/w),a,a));
        }
    }
    CGContextRestoreGState(context);
    if (o.opacity==0) return;
    CGContextSaveGState(context);
    CGContextSetInterpolationQuality(context,kCGInterpolationNone);
    CGContextSetAlpha(context,o.opacity/100.0);
    if (_demoMode) {
        for (int i=0;i<2;i++) {
            if (_demoMode==GSOrbitBounce) DrawWorld(context,bounds,side,_demoBodies[i],_demoArt[i]);
            else [_demo[i] drawAtAge:_demoAge context:context side:side];
        }
        CGContextRestoreGState(context);
        return;
    }
    // Smaller worlds sit behind larger ones.
    int order[MaxWorlds], count=0;
    for (int i=0;i<MaxWorlds;i++) {
        if (!_worlds[i].active && !_breakup[i]) continue;
        int j=count++;
        while (j>0 && _worlds[order[j-1]].radius>_worlds[i].radius) {
            order[j]=order[j-1]; j--;
        }
        order[j]=i;
    }
    for (int k=0;k<count;k++) {
        int i=order[k];
        if (_breakup[i]) {
            [_breakup[i] drawAtAge:_impactAge[i] context:context side:side];
            continue;
        }
        GSBody p=_worlds[i];
        if (!_art[i]) _art[i]=World(p);
        DrawWorld(context,bounds,side,p,_art[i]);
    }
    CGContextRestoreGState(context);
}
@end
