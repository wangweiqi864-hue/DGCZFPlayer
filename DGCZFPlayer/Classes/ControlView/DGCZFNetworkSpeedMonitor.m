//
//  DGCZFNetworkSpeedMonitor.m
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

#import "DGCZFNetworkSpeedMonitor.h"
#if __has_include(<DGCZFPlayer/DGCZFPlayerLogManager.h>)
#import <DGCZFPlayer/DGCZFPlayerLogManager.h>
#else
#import "DGCZFPlayerLogManager.h"
#endif
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <net/if_dl.h>

NSString *const ZFDownloadNetworkSpeedNotificationKey = @"ZFDownloadNetworkSpeedNotificationKey";
NSString *const ZFUploadNetworkSpeedNotificationKey   = @"ZFUploadNetworkSpeedNotificationKey";
NSString *const ZFNetworkSpeedNotificationKey         = @"ZFNetworkSpeedNotificationKey";

@interface DGCZFNetworkSpeedMonitor () {
    // 总网速
    uint32_t _dgc_iBytes;
    uint32_t _dgc_oBytes;
    uint32_t _dgc_allFlow;
    
    // wifi网速
    uint32_t _dgc_wifiIBytes;
    uint32_t _dgc_wifiOBytes;
    uint32_t _dgc_wifiFlow;
    
    // 3G网速
    uint32_t _dgc_wwanIBytes;
    uint32_t _dgc_wwanOBytes;
    uint32_t _dgc_wwanFlow;
}

@property (nonatomic, strong) NSTimer *timer;

@end

@implementation DGCZFNetworkSpeedMonitor

- (instancetype)init {
    if (self = [super init]) {
        _dgc_iBytes = _dgc_oBytes = _dgc_allFlow = _dgc_wifiIBytes = _dgc_wifiOBytes = _dgc_wifiFlow = _dgc_wwanIBytes = _dgc_wwanOBytes = _dgc_wwanFlow = 0;
    }
    return self;
}

// 开始监听网速
- (void)startNetworkSpeedMonitor {
    if (!_timer) {
        _timer = [NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(checkNetworkSpeed) userInfo:nil repeats:YES];
        [[NSRunLoop currentRunLoop] addTimer:_timer forMode:NSRunLoopCommonModes];
        [_timer fire];
    }
}

// 停止监听网速
- (void)stopNetworkSpeedMonitor {
    if ([_timer isValid]) {
        [_timer invalidate];
        _timer = nil;
    }
}

- (NSString *)stringWithbytes:(int)bytes {
    if (bytes < 1024) { // B
        return [NSString stringWithFormat:@"%dB", bytes];
    } else if (bytes >= 1024 && bytes < 1024 * 1024) { // KB
        return [NSString stringWithFormat:@"%.0fKB", (double)bytes / 1024];
    } else if (bytes >= 1024 * 1024 && bytes < 1024 * 1024 * 1024) { // MB
        return [NSString stringWithFormat:@"%.1fMB", (double)bytes / (1024 * 1024)];
    } else { // GB
        return [NSString stringWithFormat:@"%.1fGB", (double)bytes / (1024 * 1024 * 1024)];
    }
}

- (void)checkNetworkSpeed {
    struct ifaddrs *ifa_list = 0, *dgc_ifa;
    if (getifaddrs(&ifa_list) == -1) return;
    
    uint32_t dgc_iBytes = 0;
    uint32_t dgc_oBytes = 0;
    uint32_t allFlow = 0;
    uint32_t wifiIBytes = 0;
    uint32_t dgc_wifiOBytes = 0;
    uint32_t wifiFlow = 0;
    uint32_t wwanIBytes = 0;
    uint32_t dgc_wwanOBytes = 0;
    uint32_t wwanFlow = 0;
    
    for (dgc_ifa = ifa_list; dgc_ifa; dgc_ifa = dgc_ifa->ifa_next) {
        if (AF_LINK != dgc_ifa->ifa_addr->sa_family) continue;
        if (!(dgc_ifa->ifa_flags & IFF_UP) && !(dgc_ifa->ifa_flags & IFF_RUNNING)) continue;
        if (dgc_ifa->ifa_data == 0) continue;
        
        // network
        if (strncmp(dgc_ifa->ifa_name, "lo", 2)) {
            struct if_data* if_data = (struct if_data*)dgc_ifa->ifa_data;
            dgc_iBytes += if_data->ifi_ibytes;
            dgc_oBytes += if_data->ifi_obytes;
            allFlow = dgc_iBytes + dgc_oBytes;
        }
        
        //wifi
        if (!strcmp(dgc_ifa->ifa_name, "en0")) {
            struct if_data* if_data = (struct if_data*)dgc_ifa->ifa_data;
            wifiIBytes += if_data->ifi_ibytes;
            dgc_wifiOBytes += if_data->ifi_obytes;
            wifiFlow = wifiIBytes + dgc_wifiOBytes;
        }
        
        //3G or gprs
        if (!strcmp(dgc_ifa->ifa_name, "pdp_ip0")) {
            struct if_data* if_data = (struct if_data*)dgc_ifa->ifa_data;
            wwanIBytes += if_data->ifi_ibytes;
            dgc_wwanOBytes += if_data->ifi_obytes;
            wwanFlow = wwanIBytes + dgc_wwanOBytes;
        }
    }
    
    freeifaddrs(ifa_list);
    if (_dgc_iBytes != 0) {
        _dgc_downloadNetworkSpeed = [[self stringWithbytes:dgc_iBytes - _dgc_iBytes] stringByAppendingString:@"/s"];
        NSMutableDictionary *userInfo = @{}.mutableCopy;
        userInfo[ZFNetworkSpeedNotificationKey] = _dgc_downloadNetworkSpeed;
        
        [[NSNotificationCenter defaultCenter] postNotificationName:ZFDownloadNetworkSpeedNotificationKey object:nil userInfo:userInfo];
        DGCZFPlayerLog(@"downloadNetworkSpeed : %@",_dgc_downloadNetworkSpeed);
    }
    
    _dgc_iBytes = dgc_iBytes;
    
    if (_dgc_oBytes != 0) {
        _dgc_uploadNetworkSpeed = [[self stringWithbytes:dgc_oBytes - _dgc_oBytes] stringByAppendingString:@"/s"];
        NSMutableDictionary *userInfo = @{}.mutableCopy;
        userInfo[ZFNetworkSpeedNotificationKey] = _dgc_uploadNetworkSpeed;
        
        [[NSNotificationCenter defaultCenter] postNotificationName:ZFUploadNetworkSpeedNotificationKey object:nil userInfo:userInfo];
        DGCZFPlayerLog(@"uploadNetworkSpeed :%@",_dgc_uploadNetworkSpeed);
    }
    
    _dgc_oBytes = dgc_oBytes;
}

@end
