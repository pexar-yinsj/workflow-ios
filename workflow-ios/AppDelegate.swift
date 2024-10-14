//
//  AppDelegate.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/3.
//

import UIKit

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
    "ru"  // Russian
]

@main
class AppDelegate: UIResponder, UIApplicationDelegate {



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        // 启动App，beginning
        logAppStart()
        
        UMCommonSwift.initWithAppkey(appKey: "670c769c667bfe33f3bf8d57", channel: "App Store")
        
        setAppLanguage()
        
        return true
    }
    
    func setAppLanguage() {
        if let preferredLanguage = Locale.preferredLanguages.first {
            let isSupported = supportedLanguages.contains { supportedLanguage in
                preferredLanguage.hasPrefix(supportedLanguage)
            }
            
            if !isSupported {
                UserDefaults.standard.set(["en"], forKey: "AppleLanguages")
                UserDefaults.standard.synchronize()
            }
        }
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

    // 启动日志打印方法，待完善
    func logAppStart() {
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
    
    static func getSafeAreaInsets() -> UIEdgeInsets? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let keyWindow = windowScene.windows.first(where: { $0.isKeyWindow }) else {
            return nil
        }
        return keyWindow.safeAreaInsets
    }
}

