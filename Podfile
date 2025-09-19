#source 'https://github.com/CocoaPods/Specs.git'
#source 'https://cdn.cocoapods.org/'
# 如果需要国内镜像，可启用下方（例如清华镜像）
 source 'https://mirrors.tuna.tsinghua.edu.cn/git/CocoaPods/Specs.git'

platform :ios, '17.0'

#use_frameworks!

use_modular_headers!
inhibit_all_warnings!

def common_pods
  pod 'IQKeyboardManager', '6.5.19'
  pod 'SnapKit', '5.7.1'
  pod 'MMKV', '1.3.5'
  pod 'MMKVCore', '1.3.5'
  pod 'AttributedString', '3.4.1'
  pod 'ProgressHUD', '14.1.1'
  
  pod 'FLAnimatedImage', '1.0.17'
  
#  use_frameworks!
  pod 'SDWebImage', '5.19.7'
  pod 'SDWebImageWebPCoder', '0.8.5'
  pod 'GRDB.swift'
  pod 'Alamofire'
  pod 'SwiftyBeaver' #日志工具
  pod 'lottie-ios', :path => './PackageSource/lottie-ios'
  
end


def data_reporting_pods(target)
  case target
  when 'Lexar-Domestic'
    pod 'UMCommon', :modular_headers => true
    pod 'UMCommonLog', :modular_headers => true
    pod 'UMDevice', :modular_headers => true
    pod 'UMAPM', :modular_headers => true # 友盟性能监控
  when 'Lexar-International'
    pod 'FirebaseAnalytics'
#    pod 'FirebaseCrashlytics'
#    pod 'FirebasePerformance'
  when 'Lexar'
    # Choose dependencies based on the environment, or include both sets if needed
    pod 'UMCommon', :modular_headers => true
    pod 'UMCommonLog', :modular_headers => true
    pod 'UMDevice', :modular_headers => true
    # Uncomment the line below if UMAPM is required for Lexar
    # pod 'UMAPM', :modular_headers => true
  end
end
target 'Lexar' do
  common_pods
  data_reporting_pods('Lexar')
end

target 'Lexar-Domestic' do
  common_pods
  data_reporting_pods('Lexar-Domestic')
end

target 'Lexar-International' do
  common_pods
  data_reporting_pods('Lexar-International')
end

target 'Lexar-Domestic-Appclips' do
  pod 'SnapKit', '5.7.1'
  pod 'ProgressHUD', '14.1.1'
  pod 'lottie-ios', :path => './PackageSource/lottie-ios'
end

target 'Lexar-International-Appclips' do
  pod 'SnapKit', '5.7.1'
  pod 'ProgressHUD', '14.1.1'
  pod 'lottie-ios', :path => './PackageSource/lottie-ios'
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
    end
  end
end
