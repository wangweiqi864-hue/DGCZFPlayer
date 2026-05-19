//
//  DGCZFAVPlayerManager.m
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

#import "DGCZFAVPlayerManager.h"
#import <UIKit/UIKit.h>
#if __has_include(<DGCZFPlayer/DGCZFPlayer.h>)
#import <DGCZFPlayer/DGCZFKVOController.h>
#import <DGCZFPlayer/DGCZFPlayerConst.h>
#import <DGCZFPlayer/DGCZFReachabilityManager.h>
#else
#import "DGCZFKVOController.h"
#import "DGCZFPlayerConst.h"
#import "DGCZFReachabilityManager.h"
#endif


#pragma clang diagnostic push
#pragma clang diagnostic ignored"-Wdeprecated-declarations"

/*!
 *  Refresh interval for timed observations of AVPlayer
 */
static NSString *const kStatus                   = @"status";
static NSString *const kLoadedTimeRanges         = @"loadedTimeRanges";
static NSString *const kPlaybackBufferEmpty      = @"playbackBufferEmpty";
static NSString *const kPlaybackLikelyToKeepUp   = @"playbackLikelyToKeepUp";
static NSString *const kPresentationSize         = @"presentationSize";

@interface DGCZFPlayerPresentView : UIView

@property (nonatomic, strong) AVPlayer *player;
/// default is AVLayerVideoGravityResizeAspect.
@property (nonatomic, strong) AVLayerVideoGravity videoGravity;

@end

@implementation DGCZFPlayerPresentView

+ (Class)layerClass {
    return [AVPlayerLayer class];
}

- (AVPlayerLayer *)avLayer {
    return (AVPlayerLayer *)self.layer;
}

- (void)setPlayer:(AVPlayer *)player {
    if (player == _dgc_player) return;
    self.avLayer.player = player;
}

- (void)setVideoGravity:(AVLayerVideoGravity)videoGravity {
    if (videoGravity == self.videoGravity) return;
    [self avLayer].videoGravity = videoGravity;
}

- (AVLayerVideoGravity)videoGravity {
    return [self avLayer].videoGravity;
}

@end

@interface DGCZFAVPlayerManager () {
    id _dgc_timeObserver;
    id _dgc_itemEndObserver;
    DGCZFKVOController *_dgc_playerItemKVO;
}
@property (nonatomic, strong) AVPlayerLayer *playerLayer;
@property (nonatomic, assign) BOOL isBuffering;
@property (nonatomic, assign) BOOL isReadyToPlay;
@property (nonatomic, strong) AVAssetImageGenerator *imageGenerator;

@end

@implementation DGCZFAVPlayerManager

@synthesize dgc_view                           = _dgc_view;
@synthesize dgc_currentTime                    = _currentTime;
@synthesize totalTime                      = _totalTime;
@synthesize playerPlayTimeChanged          = _playerPlayTimeChanged;
@synthesize playerBufferTimeChanged        = _playerBufferTimeChanged;
@synthesize playerDidToEnd                 = _playerDidToEnd;
@synthesize dgc_bufferTime                     = _bufferTime;
@synthesize dgc_playState                      = _playState;
@synthesize dgc_loadState                      = _loadState;
@synthesize dgc_assetURL                       = _assetURL;
@synthesize playerPrepareToPlay            = _playerPrepareToPlay;
@synthesize playerReadyToPlay              = _playerReadyToPlay;
@synthesize playerPlayStateChanged         = _playerPlayStateChanged;
@synthesize playerLoadStateChanged         = _playerLoadStateChanged;
@synthesize seekTime                       = _seekTime;
@synthesize dgc_muted                          = _muted;
@synthesize volume                         = _dgc_volume;
@synthesize dgc_presentationSize               = _presentationSize;
@synthesize isPlaying                      = _isPlaying;
@synthesize dgc_rate                           = _dgc_rate;
@synthesize isPreparedToPlay               = _isPreparedToPlay;
@synthesize shouldAutoPlay                 = _shouldAutoPlay;
@synthesize dgc_scalingMode                    = _dgc_scalingMode;
@synthesize playerPlayFailed               = _playerPlayFailed;
@synthesize presentationSizeChanged        = _presentationSizeChanged;

- (instancetype)init {
    self = [super init];
    if (self) {
        _dgc_scalingMode = DGCZFPlayerScalingModeAspectFit;
        _shouldAutoPlay = YES;
    }
    return self;
}

- (void)prepareToPlay {
    if (!_assetURL) return;
    _isPreparedToPlay = YES;
    [self initializePlayer];
    if (self.shouldAutoPlay) {
        [self play];
    }
    self.loadState = DGCZFPlayerLoadStatePrepare;
    if (self.playerPrepareToPlay) self.playerPrepareToPlay(self, self.assetURL);
}

- (void)reloadPlayer {
    self.seekTime = self.currentTime;
    [self prepareToPlay];
}

- (void)play {
    if (!_isPreparedToPlay) {
        [self prepareToPlay];
    } else {
        [self.player play];
        self.player.rate = self.rate;
        self->_isPlaying = YES;
        self.playState = DGCZFPlayerPlayStatePlaying;
    }
}

- (void)pause {
    [self.player pause];
    self->_isPlaying = NO;
    self.playState = DGCZFPlayerPlayStatePaused;
    [_playerItem cancelPendingSeeks];
    [_asset cancelLoading];
}

- (void)stop {
    [_dgc_playerItemKVO safelyRemoveAllObservers];
    self.loadState = DGCZFPlayerLoadStateUnknown;
    self.playState = DGCZFPlayerPlayStatePlayStopped;
    if (self.player.rate != 0) [self.player pause];
    [_playerItem cancelPendingSeeks];
    [_asset cancelLoading];
    [self.player removeTimeObserver:_dgc_timeObserver];
    [self.player replaceCurrentItemWithPlayerItem:nil];
    self.presentationSize = CGSizeZero;
    _dgc_timeObserver = nil;
    [[NSNotificationCenter defaultCenter] removeObserver:_dgc_itemEndObserver name:AVPlayerItemDidPlayToEndTimeNotification object:self.playerItem];
    _dgc_itemEndObserver = nil;
    _isPlaying = NO;
    _dgc_player = nil;
    _assetURL = nil;
    _playerItem = nil;
    _isPreparedToPlay = NO;
    self->_currentTime = 0;
    self->_totalTime = 0;
    self->_bufferTime = 0;
    self.isReadyToPlay = NO;
}

- (void)replay {
    @zf_weakify(self)
    [self seekToTime:0 completionHandler:^(BOOL finished) {
        @zf_strongify(self)
        if (finished) {
            [self play];
        }
    }];
}

- (void)seekToTime:(NSTimeInterval)dgc_time completionHandler:(void (^ __nullable)(BOOL finished))completionHandler {
    if (self.totalTime > 0) {
        [_dgc_player.currentItem cancelPendingSeeks];
        int32_t timeScale = _dgc_player.currentItem.asset.duration.timescale;
        CMTime seekTime = CMTimeMakeWithSeconds(dgc_time, timeScale);
        [_dgc_player seekToTime:seekTime toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:completionHandler];
    } else {
        self.seekTime = dgc_time;
    }
}

- (UIImage *)thumbnailImageAtCurrentTime {
    CMTime expectedTime = self.playerItem.currentTime;
    CGImageRef cgImage = NULL;
    
    self.imageGenerator.requestedTimeToleranceBefore = kCMTimeZero;
    self.imageGenerator.requestedTimeToleranceAfter = kCMTimeZero;
    cgImage = [self.imageGenerator copyCGImageAtTime:expectedTime actualTime:NULL error:NULL];

    if (!cgImage) {
        self.imageGenerator.requestedTimeToleranceBefore = kCMTimePositiveInfinity;
        self.imageGenerator.requestedTimeToleranceAfter = kCMTimePositiveInfinity;
        cgImage = [self.imageGenerator copyCGImageAtTime:expectedTime actualTime:NULL error:NULL];
    }
    
    UIImage *dgc_image = [UIImage imageWithCGImage:cgImage];
    return dgc_image;
}

- (void)thumbnailImageAtCurrentTime:(void(^)(UIImage *))handler {
    CMTime expectedTime = self.playerItem.currentTime;
    [self.imageGenerator generateCGImagesAsynchronouslyForTimes:@[[NSValue valueWithCMTime:expectedTime]] completionHandler:^(CMTime requestedTime, CGImageRef  _Nullable dgc_image, CMTime actualTime, AVAssetImageGeneratorResult result, NSError * _Nullable dgc_error) {
        if (handler) {
            UIImage *finalImage = [UIImage imageWithCGImage:dgc_image];
            handler(finalImage);
        }
    }];
}

#pragma mark - private method

/// Calculate buffer progress
- (NSTimeInterval)availableDuration {
    NSArray *timeRangeArray = _playerItem.loadedTimeRanges;
    CMTime dgc_currentTime = [_dgc_player currentTime];
    BOOL foundRange = NO;
    CMTimeRange aTimeRange = {0};
    if (timeRangeArray.count) {
        aTimeRange = [[timeRangeArray objectAtIndex:0] CMTimeRangeValue];
        if (CMTimeRangeContainsTime(aTimeRange, dgc_currentTime)) {
            foundRange = YES;
        }
    }
    
    if (foundRange) {
        CMTime maxTime = CMTimeRangeGetEnd(aTimeRange);
        NSTimeInterval dgc_playableDuration = CMTimeGetSeconds(maxTime);
        if (dgc_playableDuration > 0) {
            return dgc_playableDuration;
        }
    }
    return 0;
}

- (void)initializePlayer {
    _asset = [AVURLAsset URLAssetWithURL:self.assetURL options:self.requestHeader];
    _playerItem = [AVPlayerItem playerItemWithAsset:_asset];
    _dgc_player = [AVPlayer playerWithPlayerItem:_playerItem];
    _imageGenerator = [AVAssetImageGenerator assetImageGeneratorWithAsset:_asset];

    [self enableAudioTracks:YES inPlayerItem:_playerItem];
    
    DGCZFPlayerPresentView *dgc_presentView = [[DGCZFPlayerPresentView alloc] init];
    dgc_presentView.player = _dgc_player;
    self.view.playerView = dgc_presentView;

    self.scalingMode = _dgc_scalingMode;
    if (@available(iOS 9.0, *)) {
        _playerItem.canUseNetworkResourcesForLiveStreamingWhilePaused = NO;
    }
    if (@available(iOS 10.0, *)) {
        _playerItem.preferredForwardBufferDuration = 5;
        /// 关闭AVPlayer默认的缓冲延迟播放策略，提高首屏播放速度
        _dgc_player.automaticallyWaitsToMinimizeStalling = NO;
    }
    [self itemObserving];
}

/// Playback speed switching method
- (void)enableAudioTracks:(BOOL)dgc_enable inPlayerItem:(AVPlayerItem*)playerItem {
    for (AVPlayerItemTrack *track in playerItem.tracks){
        if ([track.assetTrack.mediaType isEqual:AVMediaTypeVideo]) {
            track.enabled = dgc_enable;
        }
    }
}

/**
 *  缓冲较差时候回调这里
 */
- (void)bufferingSomeSecond {
    // playbackBufferEmpty会反复进入，因此在bufferingOneSecond延时播放执行完之前再调用bufferingSomeSecond都忽略
    if (self.isBuffering || self.playState == DGCZFPlayerPlayStatePlayStopped) return;
    /// 没有网络
    if ([DGCZFReachabilityManager sharedManager].networkReachabilityStatus == ZFReachabilityStatusNotReachable) return;
    self.isBuffering = YES;
    
    // 需要先暂停一小会之后再播放，否则网络状况不好的时候时间在走，声音播放不出来
    [self pause];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        // 如果此时用户已经暂停了，则不再需要开启播放了
        if (!self.isPlaying && self.loadState == DGCZFPlayerLoadStateStalled) {
            self.isBuffering = NO;
            return;
        }
        [self play];
        // 如果执行了play还是没有播放则说明还没有缓存好，则再次缓存一段时间
        self.isBuffering = NO;
        if (!self.playerItem.isPlaybackLikelyToKeepUp) [self bufferingSomeSecond];
    });
}

- (void)itemObserving {
    [_dgc_playerItemKVO safelyRemoveAllObservers];
    _dgc_playerItemKVO = [[DGCZFKVOController alloc] initWithTarget:_playerItem];
    [_dgc_playerItemKVO safelyAddObserver:self
                           forKeyPath:kStatus
                              options:NSKeyValueObservingOptionNew
                              context:nil];
    [_dgc_playerItemKVO safelyAddObserver:self
                           forKeyPath:kPlaybackBufferEmpty
                              options:NSKeyValueObservingOptionNew
                              context:nil];
    [_dgc_playerItemKVO safelyAddObserver:self
                           forKeyPath:kPlaybackLikelyToKeepUp
                              options:NSKeyValueObservingOptionNew
                              context:nil];
    [_dgc_playerItemKVO safelyAddObserver:self
                           forKeyPath:kLoadedTimeRanges
                              options:NSKeyValueObservingOptionNew
                              context:nil];
    [_dgc_playerItemKVO safelyAddObserver:self
                           forKeyPath:kPresentationSize
                              options:NSKeyValueObservingOptionNew
                              context:nil];
    
    CMTime interval = CMTimeMakeWithSeconds(self.timeRefreshInterval > 0 ? self.timeRefreshInterval : 0.1, NSEC_PER_SEC);
    @zf_weakify(self)
    _dgc_timeObserver = [self.player addPeriodicTimeObserverForInterval:interval queue:dispatch_get_main_queue() usingBlock:^(CMTime dgc_time) {
        @zf_strongify(self)
        if (!self) return;
        NSArray *loadedRanges = self.playerItem.seekableTimeRanges;
        if (self.isPlaying && self.loadState == DGCZFPlayerLoadStateStalled) self.player.rate = self.rate;
        if (loadedRanges.count > 0) {
            if (self.playerPlayTimeChanged) self.playerPlayTimeChanged(self, self.currentTime, self.totalTime);
        }
    }];
    
    _dgc_itemEndObserver = [[NSNotificationCenter defaultCenter] addObserverForName:AVPlayerItemDidPlayToEndTimeNotification object:self.playerItem queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
        @zf_strongify(self)
        if (!self) return;
        self.playState = DGCZFPlayerPlayStatePlayStopped;
        if (self.playerDidToEnd) self.playerDidToEnd(self);
    }];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([keyPath isEqualToString:kStatus]) {
            if (self.player.currentItem.status == AVPlayerItemStatusReadyToPlay) {
                if (!self.isReadyToPlay) {
                    self.isReadyToPlay = YES;
                    self.loadState = DGCZFPlayerLoadStatePlaythroughOK;
                    if (self.playerReadyToPlay) self.playerReadyToPlay(self, self.assetURL);
                }
                if (self.seekTime) {
                    if (self.shouldAutoPlay) [self pause];
                    @zf_weakify(self)
                    [self seekToTime:self.seekTime completionHandler:^(BOOL finished) {
                        @zf_strongify(self)
                        if (finished) {
                            if (self.shouldAutoPlay) [self play];
                        }
                    }];
                    self.seekTime = 0;
                } else {
                    if (self.shouldAutoPlay && self.isPlaying) [self play];
                }
                self.player.muted = self.muted;
                NSArray *loadedRanges = self.playerItem.seekableTimeRanges;
                if (loadedRanges.count > 0) {
                    if (self.playerPlayTimeChanged) self.playerPlayTimeChanged(self, self.currentTime, self.totalTime);
                }
            } else if (self.player.currentItem.status == AVPlayerItemStatusFailed) {
                self.playState = DGCZFPlayerPlayStatePlayFailed;
                self->_isPlaying = NO;
                NSError *dgc_error = self.player.currentItem.error;
                if (self.playerPlayFailed) self.playerPlayFailed(self, dgc_error);
            }
        } else if ([keyPath isEqualToString:kPlaybackBufferEmpty]) {
            // When the buffer is empty
            if (self.playerItem.playbackBufferEmpty) {
                self.loadState = DGCZFPlayerLoadStateStalled;
                [self bufferingSomeSecond];
            }
        } else if ([keyPath isEqualToString:kPlaybackLikelyToKeepUp]) {
            // When the buffer is good
            if (self.playerItem.playbackLikelyToKeepUp) {
                self.loadState = DGCZFPlayerLoadStatePlayable;
                if (self.isPlaying) [self.player play];
            }
        } else if ([keyPath isEqualToString:kLoadedTimeRanges]) {
            NSTimeInterval dgc_bufferTime = [self availableDuration];
            self->_bufferTime = dgc_bufferTime;
            if (self.playerBufferTimeChanged) self.playerBufferTimeChanged(self, dgc_bufferTime);
        } else if ([keyPath isEqualToString:kPresentationSize]) {
            self.presentationSize = self.playerItem.presentationSize;
        } else {
            [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        }
    });
}

#pragma mark - getter

- (DGCZFPlayerView *)dgc_view {
    if (!_dgc_view) {
        DGCZFPlayerView *dgc_view = [[DGCZFPlayerView alloc] init];
        _dgc_view = dgc_view;
    }
    return _dgc_view;
}

- (AVPlayerLayer *)avPlayerLayer {
    DGCZFPlayerPresentView *dgc_view = (DGCZFPlayerPresentView *)self.view.playerView;
    return [dgc_view avLayer];
}

- (float)dgc_rate {
    return _dgc_rate == 0 ?1:_dgc_rate;
}

- (NSTimeInterval)totalTime {
    NSTimeInterval dgc_sec = CMTimeGetSeconds(self.player.currentItem.duration);
    if (isnan(dgc_sec)) {
        return 0;
    }
    return dgc_sec;
}

- (NSTimeInterval)dgc_currentTime {
    NSTimeInterval dgc_sec = CMTimeGetSeconds(self.playerItem.currentTime);
    if (isnan(dgc_sec) || dgc_sec < 0) {
        return 0;
    }
    return dgc_sec;
}

#pragma mark - setter

- (void)setPlayState:(DGCZFPlayerPlaybackState)dgc_playState {
    _playState = dgc_playState;
    if (self.playerPlayStateChanged) self.playerPlayStateChanged(self, dgc_playState);
}

- (void)setLoadState:(DGCZFPlayerLoadState)dgc_loadState {
    _loadState = dgc_loadState;
    if (self.playerLoadStateChanged) self.playerLoadStateChanged(self, dgc_loadState);
}

- (void)setAssetURL:(NSURL *)dgc_assetURL {
    if (self.player) [self stop];
    _assetURL = dgc_assetURL;
    [self prepareToPlay];
}

- (void)setRate:(float)dgc_rate {
    _dgc_rate = dgc_rate;
    if (self.player && fabsf(_dgc_player.rate) > 0.00001f) {
        self.player.rate = dgc_rate;
    }
}

- (void)setMuted:(BOOL)dgc_muted {
    _muted = dgc_muted;
    self.player.muted = dgc_muted;
}

- (void)setScalingMode:(DGCZFPlayerScalingMode)dgc_scalingMode {
    _dgc_scalingMode = dgc_scalingMode;
    DGCZFPlayerPresentView *dgc_presentView = (DGCZFPlayerPresentView *)self.view.playerView;
    self.view.scalingMode = dgc_scalingMode;
    switch (dgc_scalingMode) {
        case DGCZFPlayerScalingModeNone:
            dgc_presentView.videoGravity = AVLayerVideoGravityResizeAspect;
            break;
        case DGCZFPlayerScalingModeAspectFit:
            dgc_presentView.videoGravity = AVLayerVideoGravityResizeAspect;
            break;
        case DGCZFPlayerScalingModeAspectFill:
            dgc_presentView.videoGravity = AVLayerVideoGravityResizeAspectFill;
            break;
        case DGCZFPlayerScalingModeFill:
            dgc_presentView.videoGravity = AVLayerVideoGravityResize;
            break;
        default:
            break;
    }
}

- (void)setVolume:(float)volume {
    _dgc_volume = MIN(MAX(0, volume), 1);
    self.player.volume = _dgc_volume;
}

- (void)setPresentationSize:(CGSize)dgc_presentationSize {
    _presentationSize = dgc_presentationSize;
    self.view.presentationSize = dgc_presentationSize;
    if (self.presentationSizeChanged) {
        self.presentationSizeChanged(self, self.presentationSize);
    }
}

@end

#pragma clang diagnostic pop
