//
//  AppDelegate.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/3.
//

import UIKit
import SDWebImageWebPCoder

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        
        // 网络权限请求
        LXNetworkPermissionManager.checkNetworkPermission()
        
        // 启动App，beginning
        logAppStart()
        
        // 支持webp解码
        SDImageCodersManager.shared.addCoder(SDImageWebPCoder.shared)
        
        // SDWebImageCache缓存设置
        configureSDWebImageCacheSettings()
       
#if DOMESTIC
        print("Running Domestic Version with Umeng SDK")
#elseif INTERNATIONAL
        print("Running International Version with Firebase SDK")
#elseif DEV_ENV
        print("Setting up DEV_ENV configuration for Lexar")
        // Debug configurations
#endif

//        // 初始化数据上报
//        LXReportManager.shared.initialize()
        
        // 打印app 唯一id
        let appUniqueID = UIDevice.persistentVendorID
        logDebug("[AppDelegate]--App Unique ID:", appUniqueID)
        
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }
    
    func applicationDidReceiveMemoryWarning(_ application: UIApplication) {
        SDImageCache.shared.clearMemory()
        logInfo("Memory cache cleared")
    }

    func application(_ app: UIApplication,
                     open url: URL,
                     options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        guard url.scheme == LXNFCConst.appURLScheme else { return false }
        LXRouter.shared.navigateToVCWithExternalUrl(url: url)
        return true
    }
    
    // 启动日志打印方法，待完善
    func logAppStart() {
        // 设置本地日志
        LXLogger.setup()
        
        #if DEBUG
                print("[Lexar-WorkFlow] App started in Debug mode")
        #elseif TESTFLIGHT
                print("[Lexar-WorkFlow] App started in TestFlight mode")
        #elseif RELEASE
                print("[Lexar-WorkFlow] App started in Release mode")
        #else
                print("[Lexar-WorkFlow] App started in unknown mode")
        #endif
    }
    
    func configureSDWebImageCacheSettings() {
        // 配置 SDImageCache
        let cacheConfig = SDImageCache.shared.config

        // 增加内存缓存上限
        cacheConfig.maxMemoryCost = 600 * 1024 * 1024  // 800MB 内存缓存
        cacheConfig.maxMemoryCount = 2000  // 最多缓存 3000 张图片

        // 增加磁盘缓存上限
        cacheConfig.maxDiskSize = 1 * 1024 * 1024 * 1024  // 5GB 磁盘缓存
        cacheConfig.maxDiskAge = 60 * 60 * 24 * 14  // 磁盘缓存 7 天

        // 缓存到磁盘的策略
        cacheConfig.shouldCacheImagesInMemory = true  // 启用内存缓存
        cacheConfig.diskCacheExpireType = .accessDate  // 根据最近访问时间过期

        // 启用自动压缩，降低磁盘缓存占用
        cacheConfig.shouldUseWeakMemoryCache = true
    }
    
    static func getSafeAreaInsets() -> UIEdgeInsets? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let keyWindow = windowScene.windows.first(where: { $0.isKeyWindow }) else {
            return nil
        }
        return keyWindow.safeAreaInsets
    }
}
