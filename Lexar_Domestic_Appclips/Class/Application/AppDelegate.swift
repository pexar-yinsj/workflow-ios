//
//  AppDelegate.swift
//  Lexar_Domestic_Appclips
//
//  Created by Comic Zhang on 2025/4/11.
//

import UIKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        print("[Lexar_Domestic_Appclips]--AppDelegate: didFinishLaunchingWithOptions")
        print("[Lexar_Domestic_Appclips]--Launch Options: \(launchOptions ?? [:])")
        print("[Lexar_Domestic_Appclips]--Main Bundle Identifier: \(Bundle.main.bundleIdentifier ?? "No Bundle ID")")
        print("[Lexar_Domestic_Appclips]--Connected scenes: \(UIApplication.shared.connectedScenes)")
        return true
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        print("[Lexar_Domestic_Appclips]--App Clip became active")
    }

    func application(_ application: UIApplication,
                     continue userActivity: NSUserActivity,
                     restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        print("[Lexar_Domestic_Appclips]--🔗 Universal Link: \(userActivity.webpageURL?.absoluteString ?? "无链接")")
        return true
    }

    func application(_ application: UIApplication,
                     didReceiveRemoteNotification userInfo: [AnyHashable : Any],
                     fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        print("[Lexar_Domestic_Appclips]--📨 收到推送通知: \(userInfo)")
        completionHandler(.newData)
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        print("[Lexar_Domestic_Appclips]--AppDelegate: configurationForConnecting")
        let config = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

