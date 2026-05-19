#
# Be sure to run `pod lib lint DGCZFPlayer.podspec' to ensure this is a
# valid spec before submitting.
#
# Any lines starting with a # are optional, but their use is encouraged
# To learn more about a Podspec see https://guides.cocoapods.org/syntax/podspec.html
#

Pod::Spec.new do |s|
    s.name             = 'DGCZFPlayer'
    s.version          = '4.1.4'
    s.summary          = 'A good player made by renzifeng'
    s.homepage         = 'https://github.com/renzifeng/DGCZFPlayer'
    s.license          = { :type => 'MIT', :file => 'LICENSE' }
    s.author           = { 'renzifeng' => 'zifeng1300@gmail.com' }
    s.source           = { :git => 'https://github.com/wangweiqi864-hue/DGCZFPlayer.git', :tag => s.version.to_s }
    s.social_media_url = 'http://weibo.com/zifeng1300'
    s.ios.deployment_target = '10.0'
    s.requires_arc = true
    #s.static_framework = true
    s.default_subspec = 'Core'
    s.pod_target_xcconfig = { 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'arm64' }
    s.user_target_xcconfig = { 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'arm64' }

    s.subspec 'Core' do |core|
        core.source_files = 'DGCZFPlayer/Classes/Core/**/*'
        core.public_header_files = 'DGCZFPlayer/Classes/Core/**/*.h'
        core.frameworks = 'UIKit', 'MediaPlayer', 'AVFoundation'
    end
    
    s.subspec 'ControlView' do |controlView|
        controlView.source_files = 'DGCZFPlayer/Classes/ControlView/**/*.{h,m}'
        controlView.public_header_files = 'DGCZFPlayer/Classes/ControlView/**/*.h'
        controlView.resource = 'DGCZFPlayer/Classes/ControlView/DGCZFPlayer.bundle'
        controlView.dependency 'DGCZFPlayer/Core'
    end
    
    s.subspec 'AVPlayer' do |avPlayer|
        avPlayer.source_files = 'DGCZFPlayer/Classes/AVPlayer/**/*.{h,m}'
        avPlayer.public_header_files = 'DGCZFPlayer/Classes/AVPlayer/**/*.h'
        avPlayer.dependency 'DGCZFPlayer/Core'
    end
    
    s.subspec 'ijkplayer' do |ijkplayer|
        ijkplayer.source_files = 'DGCZFPlayer/Classes/ijkplayer/*.{h,m}'
        ijkplayer.public_header_files = 'DGCZFPlayer/Classes/ijkplayer/*.h'
        ijkplayer.dependency 'DGCZFPlayer/Core'
        ijkplayer.dependency 'IJKMediaFramework'
    end
    
end
