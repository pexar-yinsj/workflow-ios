//
//  SceneDelegate.swift
//  Lexar_Domestic_Appclips
//
//  Created by Comic Zhang on 2025/4/11.
//
import UIKit


class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    
    override init() {
        super.init()
        print("[Lexar_Domestic_Appclips]--SceneDelegate initialized!")
    }

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        
        print("[Lexar_Domestic_Appclips]--SceneDelegate ✅ 进入 willConnectToScene")
        print("[Lexar_Domestic_Appclips]--SceneDelegate connectionOptions.userActivities.count = \(connectionOptions.userActivities.count)")
    
        guard let windowScene = scene as? UIWindowScene else { return }
        
        // 创建窗口
        window = UIWindow(windowScene: windowScene)
        
        let rootVC = LXClipsNFCReaderVC()
        window?.rootViewController = UINavigationController(rootViewController: rootVC)
        
        // 使窗口可见
        window?.makeKeyAndVisible()

        
        // 处理启动选项
        handleLaunchOptions(connectionOptions)
    }
    
    // 处理启动参数和 Universal Links
    private func handleLaunchOptions(_ connectionOptions: UIScene.ConnectionOptions) {
        // 可以在这里添加额外的启动逻辑
        print("[Lexar_Domestic_Appclips]--handleLaunchOptions 🔍 handleLaunchOptions 被调用")
        if let userActivity = connectionOptions.userActivities.first {
            print("[Lexar_Domestic_Appclips]--handleLaunchOptions userActivity 类型: \(userActivity.activityType)")
            handleUserActivity(userActivity)
        } else {
            print("[Lexar_Domestic_Appclips]--handleLaunchOptions 没有 userActivity，可能不是通过 Universal Link/NFC 进入")
        }
    }
    
    // 处理用户活动（如 Universal Links）
    private func handleUserActivity(_ userActivity: NSUserActivity) {
        // 可以根据 userActivity 执行特定操作
        if let url = userActivity.webpageURL {
            // 处理 URL
            print("[Lexar_Domestic_Appclips]--App Clip 启动 URL: \(url)")
        }
        else
        {
            print("[Lexar_Domestic_Appclips]--App Clip ⚠️ userActivity 无 URL")
        }
    }
    
    // 处理持续的用户活动
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        // 处理 App Clip 调用
        handleUserActivity(userActivity)
        print("[Lexar_Domestic_Appclips]--🌀 scene(_:continue:) 被调用")
    }
    
}

