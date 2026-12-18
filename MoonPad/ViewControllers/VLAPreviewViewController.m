//
//  VLAPreviewViewController.m
//  VoidLink VLA debug layer
//

#import "VLAPreviewViewController.h"
#import "../Input/VLua/VLuaDebugHUD.h"
#import "OSCProfilesManager.h"
#import "OSCProfile.h"
#import "OnScreenButtonState.h"
#import "MoonPad-Swift.h"

@interface VLAPreviewViewController ()

@property (nonatomic, strong) UIView *containerView;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, assign) CGSize builtSize;

@end

@implementation VLAPreviewViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    self.containerView = [[UIView alloc] initWithFrame:self.view.bounds];
    self.containerView.backgroundColor = [UIColor colorWithWhite:0.06 alpha:1.0];
    self.containerView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.containerView];

    self.hintLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.hintLabel.textColor = [UIColor colorWithWhite:0.75 alpha:1.0];
    self.hintLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    self.hintLabel.textAlignment = NSTextAlignmentCenter;
    self.hintLabel.numberOfLines = 0;
    self.hintLabel.hidden = YES;
    [self.view addSubview:self.hintLabel];

    self.closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.closeButton setTitle:@"✕ 关闭" forState:UIControlStateNormal];
    [self.closeButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.closeButton.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    self.closeButton.backgroundColor = [UIColor colorWithWhite:0.25 alpha:0.9];
    self.closeButton.layer.cornerRadius = 15;
    self.closeButton.clipsToBounds = YES;
    [self.closeButton addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.closeButton];

    [[VLuaDebugHUD shared] attachToView:self.view];
    self.builtSize = CGSizeZero;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat safeTop = 8;
    if (@available(iOS 11.0, *)) {
        safeTop = self.view.safeAreaInsets.top + 6;
    }
    self.closeButton.frame = CGRectMake(14, safeTop, 78, 30);
    self.hintLabel.frame = CGRectMake(40, self.view.bounds.size.height / 2.0 - 40,
                                      self.view.bounds.size.width - 80, 80);
    CGSize size = self.view.bounds.size;
    if (size.width > 0 && size.height > 0 && !CGSizeEqualToSize(size, self.builtSize)) {
        self.builtSize = size;
        [self rebuildWidgets];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [OnScreenWidgetView clearMappings];
    [[VLuaDebugHUD shared] detach];
}

- (BOOL)prefersStatusBarHidden {
    return YES;
}

- (BOOL)prefersHomeIndicatorAutoHidden {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}

- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation {
    return UIInterfaceOrientationLandscapeRight;
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)rebuildWidgets {
    for (UIView *subview in self.containerView.subviews) {
        if ([subview isKindOfClass:[OnScreenWidgetView class]]) {
            [subview removeFromSuperview];
        }
    }
    OnScreenWidgetView.editMode = NO;
    OnScreenWidgetView.buttonVisualFeedbackEnabled = YES;
    [OnScreenWidgetView clearMappings];

    OSCProfilesManager *manager = [OSCProfilesManager sharedManager:self.containerView.bounds];
    OSCProfile *profile = [manager getSelectedProfile];
    if (!profile) {
        self.hintLabel.text = @"当前没有选中的档案。\n请先在 Profiles 里导入并选中 .bin 档案。";
        self.hintLabel.hidden = NO;
        return;
    }

    BOOL sequenceGenerated = NO;
    BOOL hasLegacyWidget = NO;
    NSInteger created = 0;
    for (NSInteger i = 0; i < profile.buttonStatesEncoded.count; i++) {
        NSData *buttonStateEncoded = profile.buttonStatesEncoded[i];
        OnScreenButtonState *buttonState = [manager unarchiveButtonStateEncoded:buttonStateEncoded];
        if (buttonState.widgetType != CustomOnScreenWidget) {
            if (buttonState.widgetType == LegacyOnScreenControls) hasLegacyWidget = YES;
            continue;
        }

        OnScreenWidgetView *widgetView = [OnScreenWidgetView widgetWithCmdString:buttonState.name buttonLabel:buttonState.alias shape:buttonState.widgetShape profile:profile];
        widgetView.sequence = buttonState.sequence == -1 ? i : buttonState.sequence;
        if (!sequenceGenerated) sequenceGenerated = (buttonState.sequence == -1);
        [OnScreenWidgetView setWithWidget:widgetView for:widgetView.sequence];
        widgetView.sequenceSet = buttonState.sequenceSet;
        widgetView.parentSequence = buttonState.parentSequence;
        widgetView.autoDockIdleDuration = buttonState.autoDockTimer;
        widgetView.autoDockSettledAlpha = buttonState.dockedAlpha;
        widgetView.folded = buttonState.folded;
        widgetView.persistedFolded = buttonState.folded;
        widgetView.revealMode = buttonState.revealMode;
        widgetView.bulkMoveEnabled = buttonState.bulkMoveEnabled;

        widgetView.translatesAutoresizingMaskIntoConstraints = NO;
        widgetView.widthFactor = buttonState.widthFactor;
        widgetView.heightFactor = buttonState.heightFactor;
        widgetView.componentSizeFactor = buttonState.componentSizeFactor;
        widgetView.borderWidth = buttonState.borderWidth;
        widgetView.highlightSizeFactor = buttonState.highlightSizeFactor;
        widgetView.autoTapInterval = buttonState.autoTapInterval;
        [widgetView setVibrationWithStyle:buttonState.vibrationStyle];
        widgetView.mouseButtonAction = buttonState.mouseButtonAction;
        widgetView.sensitivityFactorX = buttonState.sensitivityFactorX;
        widgetView.sensitivityFactorY = buttonState.sensitivityFactorY;
        widgetView.slideThreshold = buttonState.slideThreshold;
        widgetView.yawFactor = buttonState.yawFactor;
        widgetView.pitchFactor = buttonState.pitchFactor;
        widgetView.rollFactor = buttonState.rollFactor;
        widgetView.decelerationRateX = buttonState.decelerationRateX;
        widgetView.decelerationRateY = buttonState.decelerationRateY;
        widgetView.stickIndicatorOffset = buttonState.stickIndicatorOffset;
        widgetView.minStickOffset = buttonState.minStickOffset;
        widgetView.dWheelWalkModeThreshold = buttonState.walkModeThreshold;
        widgetView.buttonMode = buttonState.buttonMode;

        [self.containerView addSubview:widgetView];

        CGPoint pos = buttonState.position;
        if (pos.x < 1.0 && pos.y < 1.0) {
            pos.x = pos.x * self.containerView.bounds.size.width;
            pos.y = pos.y * self.containerView.bounds.size.height;
        }
        [widgetView setLocationWithPosition:pos];
        widgetView.sizeReference = longSide;
        [widgetView resizeWidgetView];
        [widgetView adjustTransparencyWithAlpha:buttonState.backgroundAlpha tweakBorderAlpha:NO];
        [widgetView adjustBorderWithWidth:buttonState.borderWidth];
        [widgetView tweakLabelAlphaWithAlpha:buttonState.labelAlpha];
        [widgetView tweakBorderAlphaWithAlpha:buttonState.borderAlpha];
        [widgetView tweakHighlightAlphaWithAlpha:buttonState.highlightAlpha];
        [widgetView setupAutoTapTimer];
        [widgetView setupInertialScrollerWithFps:60];

        widgetView.gamepadOverlayFLag = profile.gamepadOverlayEnabled;
        [widgetView setupAtrributedText];

        if (buttonState.vluaScript.length > 0) {
            [widgetView setupVLuaWithScript:buttonState.vluaScript];
        }
        if (widgetView.isFolder && widgetView.parentSequence < 0 && widgetView.autoDockIdleDuration > 0) {
            [widgetView setAutoDockEnabled:true];
        }
        [widgetView accessWidgetAttributes];
        created++;
    }

    OnScreenWidgetView.unfoldedExclusiveFolderSequence = profile.unfoldedExclusiveFolderSequence;
    [OnScreenWidgetView setPostExclusiveUnfoldeds:profile.postExclusiveUnfoldedSequences];
    [OnScreenWidgetView restoreFoldedStates];

    if (created == 0) {
        if (hasLegacyWidget) {
            self.hintLabel.text = @"当前档案只有旧版固定控件（非自定义控件），\n无法在离线预览中显示。";
        } else {
            self.hintLabel.text = @"当前档案没有可预览的控件。\n请导入 Yasuo-VLA-iphone.bin 并在 Profiles 里选中。";
        }
        self.hintLabel.hidden = NO;
    } else {
        self.hintLabel.hidden = YES;
    }
    [self.view bringSubviewToFront:self.closeButton];
    [self.view bringSubviewToFront:[VLuaDebugHUD shared]];
}

@end
