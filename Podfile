use_modular_headers!

source 'https://github.com/CocoaPods/Specs.git'
#source ‘https://mirrors.tuna.tsinghua.edu.cn/git/CocoaPods/Specs.git'
platform:ios,'17.0'


#target 'Lexar' do
#  inhibit_all_warnings!
#  
#  pod 'IQKeyboardManager', '6.5.19'
#  pod 'SnapKit', '5.7.1'
#  pod 'MMKV', '1.3.5'
#  
#  pod 'AttributedString', '3.4.1'
#  
#  pod 'ProgressHUD', '14.1.1'
#  
#end

# 通用依赖配置方法
def common_pods
  pod 'IQKeyboardManager', '6.5.19'
  pod 'SnapKit', '5.7.1'
  pod 'MMKV', '1.3.5'
  pod 'AttributedString', '3.4.1'
  pod 'ProgressHUD', '14.1.1'
end

# 数据上报 SDK 配置方法
def data_reporting_pods(target)
  if target == 'Lexar-Domestic'
    pod 'UMCommon'        # 友盟通用库
    pod 'UMDevice'        # 友盟设备信息采集模块 (必需)
#    pod 'UMCAnalytics'     # 友盟分析
    pod 'UMAPM'         # 友盟性能监控
  elsif target == 'Lexar-International'
    pod 'FirebaseAnalytics' # Firebase 分析
    pod 'FirebaseCrashlytics' # Firebase Crash 上报
    pod 'FirebasePerformance' # Firebase 性能监控
  end
end

# 配置 Lexar-Domestic Target
target 'Lexar-Domestic' do
  inhibit_all_warnings!
  
  # 通用依赖
  common_pods
  
  # 数据上报 SDK for Domestic
  data_reporting_pods('Lexar-Domestic')
end

# 配置 Lexar-International Target
target 'Lexar-International' do
  inhibit_all_warnings!
  
  # 通用依赖
  common_pods
  
  # 数据上报 SDK for International
  data_reporting_pods('Lexar-International')
end
