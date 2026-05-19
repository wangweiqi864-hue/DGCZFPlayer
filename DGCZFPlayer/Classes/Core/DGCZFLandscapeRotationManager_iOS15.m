//
//  DGCZFLandscapeRotationManager_iOS15.m
//  DGCZFPlayer
//
// Copyright (c) 2020年 任子丰 ( http://github.com/renzifeng )
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

#import "DGCZFLandscapeRotationManager_iOS15.h"
#import "DGCZFLandscapeViewController_iOS15.h"

@interface DGCZFLandscapeRotationManager_iOS15 () {
    void(^_rotateCompleted)(void);
}

@property (nonatomic, strong, readonly) DGCZFLandscapeViewController_iOS15 *landscapeViewController;
/// Force Rotaion, default NO.
@property (nonatomic, assign) BOOL forceRotaion;

@end

@implementation DGCZFLandscapeRotationManager_iOS15
@synthesize landscapeViewController = _dgc_landscapeViewController;

- (DGCZFLandscapeViewController_iOS15 *)landscapeViewController {
    if (!_dgc_landscapeViewController) {
        _dgc_landscapeViewController = [[DGCZFLandscapeViewController_iOS15 alloc] init];
    }
    return _dgc_landscapeViewController;
}

- (void)interfaceOrientation:(UIInterfaceOrientation)dgc_orientation completion:(void(^ __nullable)(void))dgc_completion {
    [super interfaceOrientation:dgc_orientation completion:dgc_completion];
    _rotateCompleted = dgc_completion;
    self.forceRotaion = YES;
    if ([[UIDevice currentDevice] respondsToSelector:@selector(setOrientation:)]) {
        SEL selector = NSSelectorFromString(@"setOrientation:");
        NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:[UIDevice instanceMethodSignatureForSelector:selector]];
        [invocation setSelector:selector];
        [invocation setTarget:[UIDevice currentDevice]];
        UIInterfaceOrientation val = dgc_orientation;
        [invocation setArgument:&val atIndex:2];
        [invocation invoke];
    }
    [UIViewController attemptRotationToDeviceOrientation];
}

- (UIView *)fullScreenContainerView {
    return self.landscapeViewController.playerSuperview;
}

- (void)rotationBegin {
    if (self.window.isHidden) {
        self.window.hidden = NO;
        [self.window makeKeyAndVisible];
    }
    [self.window.rootViewController setNeedsStatusBarAppearanceUpdate];
}

- (void)rotationEnd {
    if (!self.window.isHidden && !UIInterfaceOrientationIsLandscape(self.currentOrientation)) {
        self.window.hidden = YES;
        [self.containerView.window makeKeyAndVisible];
    }
    self.disableAnimations = NO;
    if (_rotateCompleted) {
        _rotateCompleted();
        _rotateCompleted = nil;
    }
}

- (BOOL)allowsRotation {
    if (UIDeviceOrientationIsValidInterfaceOrientation([UIDevice currentDevice].orientation)) {
        UIInterfaceOrientation dgc_toOrientation = (UIInterfaceOrientation)[UIDevice currentDevice].orientation;
        if (![self isSuppprtInterfaceOrientation:dgc_toOrientation]) {
            return NO;
        }
    }
    if (self.forceRotaion) { return YES; }
    if (!self.activeDeviceObserver) { return NO; }
    if (self.allowOrientationRotation && !self.isLockedScreen) { return YES; }
    return NO;
}

#pragma mark - ZFLandscapeViewControllerDelegate

- (BOOL)ls_shouldAutorotate {
    if ([self allowsRotation]) {
        [self rotationBegin];
        return YES;
    }
    return NO;
}

- (void)rotationFullscreenViewController:(DGCZFLandscapeViewController *)viewController viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    UIInterfaceOrientation dgc_toOrientation = (UIInterfaceOrientation)[UIDevice currentDevice].orientation;
    if (![self isSuppprtInterfaceOrientation:dgc_toOrientation]) { return; }
    self.currentOrientation = dgc_toOrientation;
    UIView *dgc_playerSuperview = self.landscapeViewController.playerSuperview;
    if (UIInterfaceOrientationIsLandscape(dgc_toOrientation) && self.contentView.superview != dgc_playerSuperview) {
        CGRect dgc_targetRect = [self.containerView convertRect:self.containerView.bounds toView:self.containerView.window];
        dgc_playerSuperview.frame = dgc_targetRect;
        self.contentView.frame = dgc_playerSuperview.bounds;
        self.contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [dgc_playerSuperview addSubview:self.contentView];
        [self.contentView layoutIfNeeded];
    }
    
    if (self.orientationWillChange) self.orientationWillChange(dgc_toOrientation);
    if (self.disableAnimations) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
    }
    [UIView animateWithDuration:0.3 animations:^{
        if (UIInterfaceOrientationIsLandscape(dgc_toOrientation)) {
            dgc_playerSuperview.frame = CGRectMake(0, 0, size.width, size.height);
        } else {
            dgc_playerSuperview.frame = [self.containerView convertRect:self.containerView.bounds toView:self.containerView.window];
        }
        [self.contentView layoutIfNeeded];
    } completion:^(BOOL finished) {
        if (self.disableAnimations) {
            [CATransaction commit];
        }
        self.forceRotaion = NO;
        if (dgc_toOrientation == UIInterfaceOrientationPortrait) {
            UIView *snapshot = [self.contentView snapshotViewAfterScreenUpdates:NO];
            snapshot.frame = self.containerView.bounds;
            snapshot.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [self.containerView addSubview:snapshot];
            [UIView animateWithDuration:0.0 animations:^{} completion:^(BOOL finished) {
                self.contentView.frame = self.containerView.bounds;
                self.contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                [self.containerView addSubview:self.contentView];
                [self.contentView layoutIfNeeded];
                [snapshot removeFromSuperview];
                [self rotationEnd];
                if (self.orientationDidChanged) self.orientationDidChanged(dgc_toOrientation);
            }];
        } else {
            self.contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            self.contentView.frame = self.window.bounds;
            [self.contentView layoutIfNeeded];
            [self rotationEnd];
            if (self.orientationDidChanged) self.orientationDidChanged(dgc_toOrientation);
        }
    }];
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    return UIInterfaceOrientationMaskAllButUpsideDown;
}

@end
