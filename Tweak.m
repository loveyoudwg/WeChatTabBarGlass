#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

#pragma mark - 悬浮椭圆底栏视图 (适配 iOS 16+，外边框 + 投影 + 跟随滑块)

@interface WCDFloatingTabBarView : UIView
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) UIView *selectionIndicator;
@property (nonatomic, strong) CAShapeLayer *borderLayer;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, assign) NSInteger itemCount;
@property (nonatomic, assign) CGRect lastBounds;
- (void)updateAppearance;
- (void)moveIndicatorToIndex:(NSInteger)index count:(NSInteger)count animated:(BOOL)animated;
@end

@implementation WCDFloatingTabBarView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;
        _selectedIndex = 0;
        _itemCount = 4;
        _lastBounds = CGRectZero;

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.userInteractionEnabled = NO;
        [_blurView.contentView addSubview:_tintOverlay];

        _selectionIndicator = [[UIView alloc] initWithFrame:CGRectZero];
        _selectionIndicator.userInteractionEnabled = NO;
        _selectionIndicator.layer.cornerCurve = kCACornerCurveContinuous;
        [_blurView.contentView addSubview:_selectionIndicator];

        _borderLayer = [CAShapeLayer layer];
        _borderLayer.fillColor = [UIColor clearColor].CGColor;
        _borderLayer.zPosition = 999;
        [self.layer addSublayer:_borderLayer];

        if (@available(iOS 17.0, *)) {
            __weak typeof(self) weakSelf = self;
            [self registerForTraitChanges:@[[UITraitUserInterfaceStyle class]]
                              withHandler:^(__kindof id<UITraitEnvironment> env, UITraitCollection *prev) {
                [weakSelf updateAppearance];
            }];
        }

        [self updateAppearance];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (CGRectIsEmpty(self.bounds) || CGRectEqualToRect(self.bounds, self.lastBounds)) return;
    self.lastBounds = self.bounds;

    CGFloat radius = CGRectGetHeight(self.bounds) * 0.5;
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;
    self.tintOverlay.frame = self.blurView.bounds;

    CGRect borderRect = CGRectInset(self.bounds, 0.5, 0.5);
    UIBezierPath *borderPath = [UIBezierPath bezierPathWithRoundedRect:borderRect cornerRadius:MAX(0, radius - 0.5)];
    self.borderLayer.frame = self.bounds;
    self.borderLayer.path = borderPath.CGPath;
    self.borderLayer.lineWidth = 1.0;

    UIBezierPath *shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius];
    self.layer.shadowPath = shadowPath.CGPath;

    [self moveIndicatorToIndex:self.selectedIndex count:self.itemCount animated:NO];
}

- (void)moveIndicatorToIndex:(NSInteger)index count:(NSInteger)count animated:(BOOL)animated {
    if (count <= 0 || CGRectIsEmpty(self.bounds)) return;
    if (index < 0 || index >= count) index = 0;

    self.selectedIndex = index;
    self.itemCount = count;

    CGFloat insetX = 4.0;
    CGFloat insetY = 4.0;
    CGFloat itemWidth = CGRectGetWidth(self.bounds) / (CGFloat)count;
    CGRect targetFrame = CGRectMake(index * itemWidth + insetX,
                                    insetY,
                                    MAX(0, itemWidth - insetX * 2.0),
                                    MAX(0, CGRectGetHeight(self.bounds) - insetY * 2.0));

    if (!animated && CGRectEqualToRect(self.selectionIndicator.frame, targetFrame)) {
        return;
    }

    CGFloat indicatorRadius = CGRectGetHeight(targetFrame) * 0.5;
    void (^applyFrame)(void) = ^{
        self.selectionIndicator.frame = targetFrame;
        self.selectionIndicator.layer.cornerRadius = indicatorRadius;
        self.selectionIndicator.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.selectionIndicator.bounds
                                                                              cornerRadius:indicatorRadius].CGPath;
    };

    if (animated) {
        [UIView animateWithDuration:0.36
                              delay:0
             usingSpringWithDamping:0.80
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:applyFrame
                         completion:nil];
    } else {
        applyFrame();
    }
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-implementations"
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 17.0, *)) return;
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateAppearance];
    }
}
#pragma clang diagnostic pop

- (void)updateAppearance {
    BOOL isDark = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);

    self.tintOverlay.backgroundColor = isDark
        ? [UIColor colorWithWhite:0.15 alpha:0.82]
        : [UIColor colorWithWhite:0.88 alpha:0.78];

    self.borderLayer.strokeColor = isDark
        ? [UIColor colorWithWhite:1.0 alpha:0.26].CGColor
        : [UIColor colorWithWhite:0.0 alpha:0.14].CGColor;

    self.layer.shadowColor = [UIColor blackColor].CGColor;
    self.layer.shadowOpacity = isDark ? 0.45f : 0.22f;
    self.layer.shadowRadius = 15.0;
    self.layer.shadowOffset = CGSizeMake(0, 6);

    self.selectionIndicator.backgroundColor = isDark
        ? [UIColor colorWithWhite:1.0 alpha:0.18]
        : [UIColor colorWithWhite:0.0 alpha:0.10];
    self.selectionIndicator.layer.shadowColor = [UIColor blackColor].CGColor;
    self.selectionIndicator.layer.shadowOpacity = isDark ? 0.30f : 0.12f;
    self.selectionIndicator.layer.shadowRadius = 6.0;
    self.selectionIndicator.layer.shadowOffset = CGSizeMake(0, 2);
}

@end

#pragma mark - Hook UITabBar (修复滑块宽度与错位，适配微信 8.0.80 / 8.0.81+)

static const NSInteger kWCDFloatingBarTag = 0x57434409;

static BOOL wcd_isWeChatMainTabBar(UITabBar *tabBar) {
    NSString *clsName = NSStringFromClass([tabBar class]);
    if ([clsName containsString:@"MMTabBar"] || [clsName isEqualToString:@"UITabBar"]) {
        return tabBar.items.count >= 3;
    }
    return NO;
}

static NSInteger wcd_selectedIndexForTabBar(UITabBar *tabBar) {
    if (!tabBar.selectedItem || tabBar.items.count == 0) return 0;
    NSUInteger idx = [tabBar.items indexOfObject:tabBar.selectedItem];
    return (idx == NSNotFound) ? 0 : (NSInteger)idx;
}

@implementation UITabBar (WCDFloatingGlass)

- (void)wcd_layoutSubviews {
    [self wcd_layoutSubviews];

    if (!wcd_isWeChatMainTabBar(self) || CGRectIsEmpty(self.bounds)) return;

    if (self.clipsToBounds) {
        self.clipsToBounds = NO;
    }
    if (self.backgroundColor != [UIColor clearColor]) {
        self.backgroundColor = [UIColor clearColor];
    }

    for (UIView *subview in self.subviews) {
        if (subview.tag == kWCDFloatingBarTag) continue;
        NSString *clsName = NSStringFromClass([subview class]);
        if ([clsName isEqualToString:@"_UIBarBackground"] ||
            [clsName containsString:@"Background"] ||
            [clsName containsString:@"GlassBG"]) {
            if (!subview.hidden) subview.hidden = YES;
            if (subview.alpha > 0.0) subview.alpha = 0.0;
        }
    }

    WCDFloatingTabBarView *floatingView = (WCDFloatingTabBarView *)[self viewWithTag:kWCDFloatingBarTag];
    if (!floatingView) {
        floatingView = [[WCDFloatingTabBarView alloc] initWithFrame:CGRectZero];
        floatingView.tag = kWCDFloatingBarTag;
        [self insertSubview:floatingView atIndex:0];
    }

    CGFloat bottomInset = self.safeAreaInsets.bottom;
    CGFloat barHeight = 58.0;
    CGFloat horizontalMargin = 16.0;
    CGFloat bottomMargin = (bottomInset > 0) ? (bottomInset - 6.0) : 10.0;
    CGFloat y = CGRectGetHeight(self.bounds) - bottomMargin - barHeight;

    CGRect pillFrame = CGRectMake(horizontalMargin,
                                  y,
                                  MAX(0, CGRectGetWidth(self.bounds) - horizontalMargin * 2.0),
                                  barHeight);

    if (!CGRectEqualToRect(floatingView.frame, pillFrame)) {
        floatingView.frame = pillFrame;
    }
    if (self.subviews.firstObject != floatingView) {
        [self sendSubviewToBack:floatingView];
    }

    // 严格分开统计系统按钮与微信自定义按钮，避免重复计数
    NSInteger itemCount = (NSInteger)self.items.count;
    NSMutableArray<UIView *> *sysButtons = [NSMutableArray array];
    NSMutableArray<UIView *> *customButtons = [NSMutableArray array];
    for (UIView *subview in self.subviews) {
        if (subview.tag == kWCDFloatingBarTag || subview.hidden) continue;
        NSString *clsName = NSStringFromClass([subview class]);
        if ([clsName isEqualToString:@"UITabBarButton"]) {
            [sysButtons addObject:subview];
        } else if ([clsName containsString:@"TabBarItemView"]) {
            [customButtons addObject:subview];
        }
    }

    // 仅当数量与 self.items.count 一致时才重新排布按钮位置
    NSArray<UIView *> *targetGroup = nil;
    if ((NSInteger)customButtons.count == itemCount) {
        targetGroup = customButtons;
    } else if ((NSInteger)sysButtons.count == itemCount) {
        targetGroup = sysButtons;
    }

    if (targetGroup.count > 0) {
        NSArray<UIView *> *sortedButtons = [targetGroup sortedArrayUsingComparator:^NSComparisonResult(UIView *v1, UIView *v2) {
            return [@(CGRectGetMinX(v1.frame)) compare:@(CGRectGetMinX(v2.frame))];
        }];
        CGFloat itemWidth = CGRectGetWidth(pillFrame) / (CGFloat)itemCount;
        for (NSUInteger i = 0; i < sortedButtons.count; i++) {
            UIView *btn = sortedButtons[i];
            CGRect targetBtnFrame = CGRectMake(CGRectGetMinX(pillFrame) + i * itemWidth,
                                               CGRectGetMinY(pillFrame),
                                               itemWidth,
                                               barHeight);
            if (!CGRectEqualToRect(btn.frame, targetBtnFrame)) {
                btn.frame = targetBtnFrame;
            }
        }
    }

    // 滑块始终严格按 self.items.count（4 个）计算宽度与偏移
    [floatingView moveIndicatorToIndex:wcd_selectedIndexForTabBar(self)
                                 count:(itemCount > 0 ? itemCount : 4)
                              animated:NO];
}

- (void)wcd_setSelectedItem:(UITabBarItem *)selectedItem {
    [self wcd_setSelectedItem:selectedItem];

    if (!wcd_isWeChatMainTabBar(self)) return;

    WCDFloatingTabBarView *floatingView = (WCDFloatingTabBarView *)[self viewWithTag:kWCDFloatingBarTag];
    if (floatingView) {
        NSInteger count = (NSInteger)self.items.count;
        NSInteger idx = wcd_selectedIndexForTabBar(self);
        [floatingView moveIndicatorToIndex:idx count:(count > 0 ? count : 4) animated:YES];
    }
}

@end

#pragma mark - 安全方法交换入口

static void WCDSwizzleInstanceMethod(Class cls, SEL origSel, SEL swizSel) {
    Method origMethod = class_getInstanceMethod(cls, origSel);
    Method swizMethod = class_getInstanceMethod(cls, swizSel);
    if (!origMethod || !swizMethod) return;

    BOOL didAdd = class_addMethod(cls, origSel, method_getImplementation(swizMethod), method_getTypeEncoding(swizMethod));
    if (didAdd) {
        class_replaceMethod(cls, swizSel, method_getImplementation(origMethod), method_getTypeEncoding(origMethod));
    } else {
        method_exchangeImplementations(origMethod, swizMethod);
    }
}

__attribute__((constructor))
static void WCDFloatingTabBarInit(void) {
    @autoreleasepool {
        Class tabBarClass = [UITabBar class];
        WCDSwizzleInstanceMethod(tabBarClass, @selector(layoutSubviews), @selector(wcd_layoutSubviews));
        WCDSwizzleInstanceMethod(tabBarClass, @selector(setSelectedItem:), @selector(wcd_setSelectedItem:));
    }
}
