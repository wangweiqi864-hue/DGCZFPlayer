//
//  DGCZFPlayerGestureControl.h
//  DGCZFPlayer
//
// Copyright (c) 2016年 任子丰 ( http://github.com/renzifeng )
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

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DGCZFPlayerGestureType) {
    DGCZFPlayerGestureTypeUnknown,
    DGCZFPlayerGestureTypeSingleTap,
    DGCZFPlayerGestureTypeDoubleTap,
    DGCZFPlayerGestureTypePan,
    DGCZFPlayerGestureTypePinch
};

typedef NS_ENUM(NSUInteger, ZFPanDirection) {
    ZFPanDirectionUnknown,
    ZFPanDirectionV,
    ZFPanDirectionH,
};

typedef NS_ENUM(NSUInteger, ZFPanLocation) {
    ZFPanLocationUnknown,
    ZFPanLocationLeft,
    ZFPanLocationRight,
};

typedef NS_ENUM(NSUInteger, ZFPanMovingDirection) {
    ZFPanMovingDirectionUnkown,
    ZFPanMovingDirectionTop,
    ZFPanMovingDirectionLeft,
    ZFPanMovingDirectionBottom,
    ZFPanMovingDirectionRight,
};

/// This enumeration lists some of the gesture types that the player has by default.
typedef NS_OPTIONS(NSUInteger, DGCZFPlayerDisableGestureTypes) {
    DGCZFPlayerDisableGestureTypesNone         = 0,
    DGCZFPlayerDisableGestureTypesSingleTap    = 1 << 0,
    DGCZFPlayerDisableGestureTypesDoubleTap    = 1 << 1,
    DGCZFPlayerDisableGestureTypesPan          = 1 << 2,
    DGCZFPlayerDisableGestureTypesPinch        = 1 << 3,
    DGCZFPlayerDisableGestureTypesLongPress    = 1 << 4,
    DGCZFPlayerDisableGestureTypesAll          = (DGCZFPlayerDisableGestureTypesSingleTap | DGCZFPlayerDisableGestureTypesDoubleTap | DGCZFPlayerDisableGestureTypesPan | DGCZFPlayerDisableGestureTypesPinch | DGCZFPlayerDisableGestureTypesLongPress)
};

/// This enumeration lists some of the pan gesture moving direction that the player not support.
typedef NS_OPTIONS(NSUInteger, DGCZFPlayerDisablePanMovingDirection) {
    DGCZFPlayerDisablePanMovingDirectionNone         = 0,       /// Not disable pan moving direction.
    DGCZFPlayerDisablePanMovingDirectionVertical     = 1 << 0,  /// Disable pan moving vertical direction.
    DGCZFPlayerDisablePanMovingDirectionHorizontal   = 1 << 1,  /// Disable pan moving horizontal direction.
    DGCZFPlayerDisablePanMovingDirectionAll          = (DGCZFPlayerDisablePanMovingDirectionVertical | DGCZFPlayerDisablePanMovingDirectionHorizontal)  /// Disable pan moving all direction.
};

/// Long press gesture state
typedef NS_ENUM(NSUInteger, ZFLongPressGestureRecognizerState) {
    ZFLongPressGestureRecognizerStateBegan,
    ZFLongPressGestureRecognizerStateChanged,
    ZFLongPressGestureRecognizerStateEnded
};

@interface DGCZFPlayerGestureControl : NSObject

/// Gesture condition callback.
@property (nonatomic, copy, nullable) BOOL(^triggerCondition)(DGCZFPlayerGestureControl *control, DGCZFPlayerGestureType type, UIGestureRecognizer *gesture, UITouch *touch);

/// Single tap gesture callback.
@property (nonatomic, copy, nullable) void(^singleTapped)(DGCZFPlayerGestureControl *control);

/// Double tap gesture callback.
@property (nonatomic, copy, nullable) void(^doubleTapped)(DGCZFPlayerGestureControl *control);

/// Begin pan gesture callback.
@property (nonatomic, copy, nullable) void(^beganPan)(DGCZFPlayerGestureControl *control, ZFPanDirection direction, ZFPanLocation location);

/// Pan gesture changing callback.
@property (nonatomic, copy, nullable) void(^changedPan)(DGCZFPlayerGestureControl *control, ZFPanDirection direction, ZFPanLocation location, CGPoint velocity);

/// End the Pan gesture callback.
@property (nonatomic, copy, nullable) void(^endedPan)(DGCZFPlayerGestureControl *control, ZFPanDirection direction, ZFPanLocation location);

/// Pinch gesture callback.
@property (nonatomic, copy, nullable) void(^pinched)(DGCZFPlayerGestureControl *control, float scale);

/// longpress tap gesture callback.
@property (nonatomic, copy, nullable) void(^longPressed)(DGCZFPlayerGestureControl *control, ZFLongPressGestureRecognizerState state);

/// The single tap gesture.
@property (nonatomic, strong, readonly) UITapGestureRecognizer *singleTap;

/// The double tap gesture.
@property (nonatomic, strong, readonly) UITapGestureRecognizer *doubleTap;

/// The pan tap gesture.
@property (nonatomic, strong, readonly) UIPanGestureRecognizer *panGR;

/// The pinch gesture.
@property (nonatomic, strong, readonly) UIPinchGestureRecognizer *pinchGR;

/// The long press gesture.
@property (nonatomic, strong, readonly) UILongPressGestureRecognizer *longPressGR;

/// The pan gesture direction.
@property (nonatomic, readonly) ZFPanDirection panDirection;

/// The pan location.
@property (nonatomic, readonly) ZFPanLocation panLocation;

/// The moving drection.
@property (nonatomic, readonly) ZFPanMovingDirection panMovingDirection;

/// The gesture types that the player not support.
@property (nonatomic) DGCZFPlayerDisableGestureTypes disableTypes;

/// The pan gesture moving direction that the player not support.
@property (nonatomic) DGCZFPlayerDisablePanMovingDirection disablePanMovingDirection;

/**
 Add  all gestures(singleTap、doubleTap、panGR、pinchGR) to the view.
 */
- (void)addGestureToView:(UIView *)view;

/**
 Remove all gestures(singleTap、doubleTap、panGR、pinchGR) form the view.
 */
- (void)removeGestureToView:(UIView *)view;

@end

NS_ASSUME_NONNULL_END
