//
//  SceneDelegate.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/11.
//

import UIKit

let hasLaunchedKey = "hasLaunchedAppClip" // 判断是否是首次打开 Clip

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    
    override init() {
        super.init()
    }

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        window = UIWindow(windowScene: windowScene)
        setClipRootVC()
    }
    
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        // 处理 App Clip 调用
        handleUserActivity(userActivity)
    }
    
    private func setClipRootVC () {
        let nfcMainVC = LXClipNFCMainVC()
        let navController = LXNavigationController(rootViewController: nfcMainVC)
        window?.rootViewController = navController
        window?.makeKeyAndVisible()
    }
    
    // 处理启动参数和 Universal Links
    private func handleLaunchOptions(_ connectionOptions: UIScene.ConnectionOptions) {
        // 可以在这里添加额外的启动逻辑
        if let userActivity = connectionOptions.userActivities.first {
            handleUserActivity(userActivity)
        } else {
            print("[========== Lexar_Domestic_Appclips]--handleLaunchOptions 没有 userActivity，可能不是通过 Universal Link/NFC 进入")
        }
    }
        
    // 处理 URL
    private func handleUserActivity(_ userActivity: NSUserActivity) {
        let url = userActivity.webpageURL
        let components = NSURLComponents(url: LXNFCConst.nfcJumpEnterUrl, resolvingAgainstBaseURL: true)
        guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
              url != nil,
              components != nil else {
            print("[========== Lexar_Domestic_Appclips]--handleUserActivity 可能不是通过 Universal Link/NFC 进入")
            return
        }
        // 当用户升级或下载了主 App 以后，App Clip 会直接打开主 App。因此也需要处理通用链接（Universal Links）的网址
        setClipRootVC()
    }
}
