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
    var lastTimestamp: TimeInterval = 0 // 记录应用进入后台时的时间戳
    var isAlertPresenting: Bool = false

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
        // 替换主Bundle以使用自定义Bundle
        object_setClass(Bundle.main, Bundle.self)
        
        guard let windowScene = (scene as? UIWindowScene) else { return }
        
        MMKV.initialize()

        window = UIWindow(windowScene: windowScene)
        
        selectRootViewController()
        
        window?.makeKeyAndVisible()
}
    
    func initalizeData() {
        // 文件校验 默认开启
        DispatchQueue.once(token: Module_user_local_keys.k_file_integrity_check) {
            let mmkv = LexarMMKVManager.shared.MMKV_Module_local()
            mmkv.set(false, forKey: Module_user_local_keys.k_file_integrity_check)
        }
    }
    
    func selectRootViewController() {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
        let accept = mmkv.bool(forKey: Module_private_keys.k_acceptStatus)
        if accept == true {
            window?.rootViewController = LexarTabbarProvider()
            
            // Initialize data reporting only if network is available
            if isNetworkAvailable() {
                print("Network is Available,  LXReportManager is starting")
                LXReportManager.shared.initialize()
            }

        } else {
            let vc = LexarPrivacyViewController()
            vc.acceptClosure = { [self] in
//                window?.rootViewController = LexarTabbarProvider()
                
                // 用户点了允许才能启动上报
                // 初始化数据上报
                showDataReportingConfirmationAlert(pendingRootViewController: LexarTabbarProvider())
            }
            window?.rootViewController = vc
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
        LXLocalNotificationService.clearLocalNoitifications()
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
        // 计算后台时间差并更新计时
        if let window = self.window, let rootVC = window.rootViewController as? LexarQuickBackProgressController {
            let timeDifference = Date().timeIntervalSince1970 - lastTimestamp
            rootVC.updateTime(with: timeDifference)
        }
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
        lastTimestamp = Date().timeIntervalSince1970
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
