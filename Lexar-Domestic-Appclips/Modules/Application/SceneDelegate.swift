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
    
    // 标记 UserActivity 是否需要处理
    private var shouldUpdateUserActivity = true
    
    override init() {
        super.init()
    }

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        window = UIWindow(windowScene: windowScene)
        setClipRootVC()
        // 添加截图的通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDidTakeScreenshot),
            name: UIApplication.userDidTakeScreenshotNotification,
            object: nil
        )
    }
    
    // Clip 中测试出来一个系统级别的 bug：在截图后会触发 scene(_ scene: UIScene, continue userActivity: NSUserActivity) 方法调用，而且传入的字段跟 Clip 卡片一致
    // 所以这里无法区分是截图触发的该发发还是 Clip 卡片点击后触发的该方法，为了解决这个问题这里引入 shouldUpdateUserActivity 标记截图后 1 秒内调用该方法时忽略
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        // 处理 App Clip 调用
        guard shouldUpdateUserActivity else { return }
        handleUserActivity(userActivity)
    }
    
    private func setClipRootVC () {
        DispatchQueue.main.async {
            let nfcMainVC = LXClipNFCMainVC()
            nfcMainVC.modalPresentationStyle = .fullScreen
            let navController = LXNavigationController(rootViewController: nfcMainVC)
            self.window?.rootViewController = navController
            self.window?.makeKeyAndVisible()
        }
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
              url == LXNFCConst.nfcJumpEnterUrl,
              components != nil else {
            print("[========== Lexar_Domestic_Appclips]--handleUserActivity 可能不是通过 Universal Link/NFC 进入")
            return
        }
        // 当用户升级或下载了主 App 以后，App Clip 会直接打开主 App。因此也需要处理通用链接（Universal Links）的网址
        setClipRootVC()
    }
    
    // 截图后的通知方法
    @objc func userDidTakeScreenshot() {
        // 暂停当前的 NSUserActivity 更新，或设置某标志避免记录
        shouldUpdateUserActivity = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            // 1 秒后恢复
            self.shouldUpdateUserActivity = true
        }
    }
}
