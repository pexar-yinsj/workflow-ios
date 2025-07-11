//
//  SceneDelegate.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/3.
//

import UIKit
import SystemConfiguration

let supportedLanguages = [
    "zh-Hans", // Simplified Chinese
    "en", // English
    "zh-Hant-TW", // Traditional Chinese (Taiwan)
    "zh-Hant-HK", // Traditional Chinese (HK)
    "de", // German
    "es", // Spanish
    "fr", // French
    "it", // Italian
    "ja", // Japanese
    "ko", // Korean
    "ru", // Russian
    "pt-PT"  // Portugal
]

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    var isAlertPresenting: Bool = false

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).、
        // 替换主Bundle以使用自定义Bundle
        object_setClass(Bundle.main, Bundle.self)
        guard let windowScene = (scene as? UIWindowScene) else { return }
        // 初始化数据库
        initializeDatabase()
        MMKV.initialize()
        window = UIWindow(windowScene: windowScene)
        selectRootViewController(scene, connectionOptions: connectionOptions)
        window?.makeKeyAndVisible()
    }
    
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }
        guard url.scheme == LXNFCConst.appURLScheme else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            LXRouter.shared.navigateToVCWithExternalUrl(url: url)
        }
    }
    
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        let url = userActivity.webpageURL
        let components = NSURLComponents(url: LXNFCConst.nfcJumpEnterUrl,
                                         resolvingAgainstBaseURL: true)
        
        guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
              url != nil,
              components != nil else {
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            LXRouter.shared.jumpToNFCMainVC(LXRouterConst.nfcMainVCClassString)
        }
    }
    
    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
        // 清除本地通知
        LXLocalNotificationService.shared.clearLocalNoitifications()
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }

    
    func initalizeData() {
        // 文件校验 默认开启
    }
    
    func selectRootViewController(_ scene: UIScene, connectionOptions: UIScene.ConnectionOptions) {
        let vc = LXPrivacyVC()
        vc.acceptClosure = { [self] in
            // 用户点了允许才能启动上报
            // 初始化数据上报
            showDataReportingConfirmationAlert(pendingRootViewController: LXTabbarProvider())
        }
        vc.showTabbarClosure = { [self] in
            window?.rootViewController = LXTabbarProvider()
            if isNetworkAvailable() {
                print("Network is Available,  LXReportManager is starting")
                LXReportManager.shared.initialize()
            }
            // 1. 处理 Universal Link
            if let userActivity = connectionOptions.userActivities.first {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.scene(scene, continue: userActivity)
                }
            }
            
            // 2. 处理自定义 URL Scheme
            if let url = connectionOptions.urlContexts.first?.url {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.scene(scene, openURLContexts: connectionOptions.urlContexts)
                }
            }
        }
        window?.rootViewController = vc
    }

    func showDataReportingConfirmationAlert(pendingRootViewController vc: UIViewController) {
        guard !isAlertPresenting else { return }

        let alert = UIAlertController(
            title: NSLocalizedString("data_reporting_confirm_title", comment: "Confirm Data Reporting"),
            message: NSLocalizedString("data_reporting_confirm_message", comment: "Do you want to enable data reporting?"),
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("not_now", comment: "Cancel"), style: .cancel) { _ in
            self.isAlertPresenting = false
            self.window?.rootViewController = vc  // Set root view controller after cancel
        })
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("btn_agree", comment: "Confirm"), style: .default) { _ in
            // Initialize data reporting on confirmation
            LXReportManager.shared.initialize()
            self.isAlertPresenting = false
            self.window?.rootViewController = vc  // Set root view controller after confirmation
        })

        isAlertPresenting = true
        // Display alert on the current root view controller
        if let currentRootVC = window?.rootViewController {
            currentRootVC.present(alert, animated: true, completion: nil)
        }
    }
    
    func isNetworkAvailable() -> Bool {
        var zeroAddress = sockaddr_in()
        zeroAddress.sin_len = UInt8(MemoryLayout.size(ofValue: zeroAddress))
        zeroAddress.sin_family = sa_family_t(AF_INET)

        guard let defaultRouteReachability = withUnsafePointer(to: &zeroAddress, {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { zeroSockAddress in
                SCNetworkReachabilityCreateWithAddress(nil, zeroSockAddress)
            }
        }) else {
            return false
        }

        var flags: SCNetworkReachabilityFlags = []
        if !SCNetworkReachabilityGetFlags(defaultRouteReachability, &flags) {
            return false
        }

        return flags.contains(.reachable) && !flags.contains(.connectionRequired)
    }
    
    /// 初始化数据库的方法
    private func initializeDatabase() {
        do {
            try LXDatabaseManager.shared.setupDatabase()
            print("Database initialized successfully.")
        } catch {
            print("Failed to set up database: \(error)")
        }
    }

}

class Bundle: Foundation.Bundle {
    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        if let customBundle = customBundle() {
            return customBundle.localizedString(forKey: key, value: value, table: tableName)
        } else {
            return super.localizedString(forKey: key, value: value, table: tableName)
        }
    }
    
    private func customBundle() -> Bundle? {
        let currentLanguage = Locale.preferredLanguages.first ?? "en"
        let isSupported = supportedLanguages.contains { supportedLanguage in
            currentLanguage.hasPrefix(supportedLanguage)
        }
        if !isSupported {
            if let path = self.path(forResource: "en", ofType: "lproj") {
                return Bundle(path: path)
            }
        }
        return nil
    }

}
