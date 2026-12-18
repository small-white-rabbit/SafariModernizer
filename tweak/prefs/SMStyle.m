// Shared look for the Settings pane (colors, the dark banner card).
//
// IMPORTANT — do NOT add a compile-time Objective-C class (@implementation)
// to this bundle. On iOS 15 arm64e the Theos linker can leave the
// isa/superclass pointers of a static class unsigned, and libobjc's
// readClass() then kills Preferences while it loads the bundle (the same
// crash as Tweak.x / issue #1 and #3). SMDotGrid and SMBannerView are
// therefore created at runtime with objc_allocateClassPair(); the Makefile
// fails the build if an @implementation is added here.
#import "SMStyle.h"
#import "version.h"
#import <objc/runtime.h>
// Casting a function pointer through void * keeps -Wcast-function-type quiet.
#define SM_IMP (IMP)(void *)

static Class gSMDotGridClass;
static Class gSMBannerViewClass;

static UIColor *SMDyn(UIColor *dark, UIColor *light) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
        return t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light;
    }];
}
#define SMRGB(r, g, b) [UIColor colorWithRed:(r) / 255.0 green:(g) / 255.0 blue:(b) / 255.0 alpha:1]

UIColor *SMAccent(void)       { return SMDyn(SMRGB(92, 242, 208), SMRGB(6, 122, 98)); }
UIColor *SMAccentBright(void) { return SMRGB(92, 242, 208); }
UIColor *SMPageColor(void)    { return SMDyn(SMRGB(8, 8, 13), SMRGB(242, 243, 247)); }
UIColor *SMCardColor(void)    { return SMDyn(SMRGB(19, 19, 25), [UIColor whiteColor]); }
UIColor *SMEdgeColor(void)    { return SMDyn([UIColor colorWithWhite:1 alpha:0.09], [UIColor colorWithRed:10 / 255.0 green:10 / 255.0 blue:30 / 255.0 alpha:0.09]); }
UIColor *SMSubColor(void)     { return SMDyn(SMRGB(154, 154, 166), SMRGB(91, 93, 107)); }

#pragma mark - Banner

static void SMCallSuperVoid(id self, Class supercls, SEL sel) {
    IMP imp = class_getMethodImplementation(supercls, sel);
    if (imp) ((void (*)(id, SEL))(void *)imp)(self, sel);
}

static void SMDotGridDrawRect(id self, SEL _cmd, CGRect rect) {
    (void)_cmd;
    (void)rect;
    CGContextRef c = UIGraphicsGetCurrentContext();
    UIView *v = (UIView *)self;
    CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:1 alpha:0.10].CGColor);
    for (CGFloat y = 7; y < v.bounds.size.height; y += 14)
        for (CGFloat x = 7; x < v.bounds.size.width; x += 14)
            CGContextFillEllipseInRect(c, CGRectMake(x - 0.8, y - 0.8, 1.6, 1.6));
}

static UILabel *SMBannerLabel(UIView *card, NSString *text, CGFloat size, UIFontWeight weight, UIColor *color, NSInteger tag) {
    UILabel *l = [UILabel new];
    l.text = text;
    l.font = [UIFont systemFontOfSize:size weight:weight];
    l.textColor = color;
    l.tag = tag;
    [card addSubview:l];
    return l;
}

static void SMBannerLayoutSubviews(id self, SEL _cmd) {
    UIView *v = (UIView *)self;
    SMCallSuperVoid(self, [UIView class], _cmd);
    UIView *card = [v viewWithTag:101];
    if (!card) return;
    CGFloat W = v.bounds.size.width - 32, H = 262;
    card.frame = CGRectMake(16, 10, W, H);
    UIView *grid = [card viewWithTag:11];
    grid.frame = card.bounds;
    [grid setNeedsDisplay];

    UIView *window = [card viewWithTag:102];
    window.transform = CGAffineTransformIdentity;
    window.frame = CGRectMake(W - 140, -34, 210, 140);
    for (CALayer *l in window.layer.sublayers) if ([l.name isEqual:@"glass"]) l.frame = window.bounds;
    window.transform = CGAffineTransformMakeRotation(-9 * M_PI / 180);

    [card viewWithTag:12].frame = CGRectMake(22, 22, 56, 56);
    [card viewWithTag:13].frame = CGRectMake(22, 96, W - 44, 16);
    [card viewWithTag:14].frame = CGRectMake(22, 116, W - 44, 38);
    [card viewWithTag:15].frame = CGRectMake(22, 158, W - 44, 22);
    UILabel *chip = (UILabel *)[card viewWithTag:16];
    [chip sizeToFit];
    chip.frame = CGRectMake(22, 192, chip.frame.size.width + 26, 30);
    [card viewWithTag:17].frame = CGRectMake(22, 232, 140, 16);
}

static CGFloat SMBannerHeightIMP(id self, SEL _cmd, CGFloat w) {
    (void)self; (void)_cmd; (void)w;
    return 262 + 14;
}

CGFloat SMBannerHeightForWidth(CGFloat w) { (void)w; return 262 + 14; }

void SMBannerConfigure(UIView *v, CGRect f) {
    v.frame = f;
    v.backgroundColor = UIColor.clearColor;

    UIView *card = [UIView new];
    card.tag = 101;
    card.backgroundColor = SMRGB(11, 11, 17);
    card.layer.cornerRadius = 26;
    if (@available(iOS 13.0, *)) card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 1;
    card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.10].CGColor;
    card.clipsToBounds = YES;
    [v addSubview:card];

    Class dotCls = gSMDotGridClass;
    UIView *grid = dotCls ? [[dotCls alloc] init] : [UIView new];
    grid.backgroundColor = UIColor.clearColor;
    grid.tag = 11;
    [card addSubview:grid];

    // tilted glass browser window peeking in from the corner
    UIView *window = [UIView new];
    window.tag = 102;
    window.layer.cornerRadius = 26;
    window.layer.borderWidth = 1.5;
    window.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.32].CGColor;
    window.clipsToBounds = YES;
    CAGradientLayer *g = [CAGradientLayer layer];
    g.colors = @[ (id)[UIColor colorWithWhite:1 alpha:0.20].CGColor, (id)[UIColor colorWithWhite:1 alpha:0.04].CGColor ];
    g.startPoint = CGPointMake(0, 0); g.endPoint = CGPointMake(1, 1);
    g.name = @"glass";
    [window.layer addSublayer:g];
    for (int i = 0; i < 3; i++) {
        UIView *d = [[UIView alloc] initWithFrame:CGRectMake(18 + i * 15, 16, 9, 9)];
        d.backgroundColor = [UIColor colorWithWhite:1 alpha:0.8]; d.layer.cornerRadius = 4.5; [window addSubview:d];
    }
    NSArray *bars = @[ @[ @50, @90, @12, @0.7 ], @[ @74, @60, @8, @0.35 ] ];
    for (NSArray *b in bars) {
        UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(18, [b[0] floatValue], [b[1] floatValue], [b[2] floatValue])];
        bar.backgroundColor = [UIColor colorWithWhite:1 alpha:[b[3] floatValue]]; bar.layer.cornerRadius = [b[2] floatValue] / 2; [window addSubview:bar];
    }
    NSArray *cards = @[ @[ @18, SMRGB(95, 176, 255) ], @[ @62, SMRGB(167, 123, 250) ] ];
    for (NSArray *k in cards) {
        UIView *tile = [[UIView alloc] initWithFrame:CGRectMake([k[0] floatValue], 98, 36, 24)];
        tile.backgroundColor = k[1]; tile.layer.cornerRadius = 8; [window addSubview:tile];
    }
    window.transform = CGAffineTransformMakeRotation(-9 * M_PI / 180);
    [card addSubview:window];

    Class bannerCls = SMBannerViewClass();
    NSBundle *b = bannerCls ? [NSBundle bundleForClass:bannerCls] : [NSBundle mainBundle];
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"icon" inBundle:b compatibleWithTraitCollection:nil]];
    icon.tag = 12; icon.layer.cornerRadius = 14; icon.clipsToBounds = YES;
    [card addSubview:icon];

    UILabel *kicker = SMBannerLabel(card, @"WEB MODERNIZER TWEAK", 12, UIFontWeightBold, SMRGB(154, 154, 166), 13);
    kicker.attributedText = [[NSAttributedString alloc] initWithString:@"WEB MODERNIZER TWEAK" attributes:@{ NSKernAttributeName: @2.4, NSFontAttributeName: kicker.font, NSForegroundColorAttributeName: SMRGB(154, 154, 166) }];

    UILabel *name = SMBannerLabel(card, @"", 31, UIFontWeightHeavy, SMRGB(244, 244, 248), 14);
    NSMutableAttributedString *as = [[NSMutableAttributedString alloc] initWithString:@"SafariModernizer" attributes:@{ NSFontAttributeName: name.font, NSForegroundColorAttributeName: SMRGB(244, 244, 248), NSKernAttributeName: @(-0.6) }];
    [as appendAttributedString:[[NSAttributedString alloc] initWithString:@"." attributes:@{ NSFontAttributeName: name.font, NSForegroundColorAttributeName: SMAccentBright() }]];
    name.attributedText = as;
    name.adjustsFontSizeToFitWidth = YES; name.minimumScaleFactor = 0.7;

    SMBannerLabel(card, @"Today\u2019s websites, on older iOS.", 17, UIFontWeightRegular, SMRGB(180, 180, 191), 15);

    UILabel *chip = SMBannerLabel(card, @"iOS 15 to 17", 13, UIFontWeightMedium, SMRGB(244, 244, 248), 16);
    chip.textAlignment = NSTextAlignmentCenter;
    chip.layer.cornerRadius = 15; chip.layer.borderWidth = 1;
    chip.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.22].CGColor;
    chip.backgroundColor = [UIColor colorWithWhite:1 alpha:0.06];
    chip.clipsToBounds = YES;

    UILabel *by = SMBannerLabel(card, @"", 13, UIFontWeightHeavy, SMAccentBright(), 17);
    by.attributedText = [[NSAttributedString alloc] initWithString:@"BY T4MAG0" attributes:@{ NSKernAttributeName: @0.8, NSFontAttributeName: by.font, NSForegroundColorAttributeName: SMAccentBright() }];
}

Class SMBannerViewClass(void) {
    return gSMBannerViewClass;
}

void SMRegisterStyleClasses(void) {
    if (gSMBannerViewClass) return;

    Class dot = objc_allocateClassPair([UIView class], "SMDotGrid", 0);
    if (dot) {
        class_addMethod(dot, @selector(drawRect:), SM_IMP SMDotGridDrawRect, "v@:{CGRect={CGPoint=dd}{CGSize=dd}}");
        objc_registerClassPair(dot);
        gSMDotGridClass = dot;
    }

    Class banner = objc_allocateClassPair([UIView class], "SMBannerView", 0);
    if (banner) {
        class_addMethod(banner, @selector(layoutSubviews), SM_IMP SMBannerLayoutSubviews, "v@:");
        class_addMethod(banner, @selector(heightForWidth:), SM_IMP SMBannerHeightIMP, "d@:d");
        objc_registerClassPair(banner);
        gSMBannerViewClass = banner;
    }
}
