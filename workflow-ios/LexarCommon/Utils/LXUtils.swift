//
//  LXUtils.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/18.
//

import UIKit
import CryptoKit

class LXUtils {

    /// 获取安全区域
    /// - Returns: UIEdgeInsets
    public static func getSafeAreaInsets() -> UIEdgeInsets {
        if let window = UIApplication.shared.windows.first {
            return window.safeAreaInsets
        }
        return .zero
    }
    
    
    /// 获取屏幕大小
    /// - Returns: CGSize
    public static func getBoundsSize() -> CGSize {
        return UIScreen.main.bounds.size
    }
    

    // 随机字符串
    public static func getRandomString(length: Int) -> String {
        let letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return String((0..<length).map{ _ in letters.randomElement()! })
    }
    
    // 获取语言编码
    public static func getLanguageCode() -> String {
        // Mapping of base language codes
        let languageMapping: [String: String] = [
            "en": "en",  // English
            "de": "de",  // German
            "es": "es",  // Spanish
            "fr": "fr",  // French
            "it": "it",  // Italian
            "pt": "pt",  // Portuguese
            "nl": "nl",  // Dutch
            "zh": "zh",  // Simplified Chinese
            "ja": "ja",  // Japanese
            "ko": "ko",  // Korean
            "ru": "ru"   // Russian
        ]
        
        let preferredLanguage = Locale.preferredLanguages.first ?? "en"
        let lowercasedLanguage = preferredLanguage.lowercased()

        // Handle Traditional Chinese explicitly
        if lowercasedLanguage.contains("zh-hant") || lowercasedLanguage.contains("zh-tw") || lowercasedLanguage.contains("zh-hk") {
            return "zh-tw"
        }

        // Handle Simplified Chinese explicitly
        if lowercasedLanguage.contains("zh-hans") || lowercasedLanguage == "zh" {
            return "zh"
        }

        // Fallback: use the first part before "-"
        let languageCode = lowercasedLanguage.split(separator: "-").first.map { String($0) } ?? "en"
        
        return languageMapping[languageCode] ?? "en"
    }

    public static func md5(_ input: String) -> String {
        guard let data = input.data(using: .utf8) else {
            return ""
        }

        let digest = Insecure.MD5.hash(data: data)
        return digest.map { String(format: "%02hhx", $0) }.joined()
    }

    // MARK: -- 请求信息
    static func getDeviceType() -> String {
        return "iOS" // 可以根据实际情况调整
    }
    
    static func getDeviceModel() -> String {
        // 获取设备型号
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        return machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
    }
    
    static func getOSVersion() -> String {
        return UIDevice.current.systemVersion // 获取 iOS 版本
    }
    
    static func getAppIdentifier() -> String {
        return Bundle.main.bundleIdentifier ?? "unknown"
    }
    
    static func getAppVersion() -> String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
    }
    
    static func getRegion() -> String {
        return Locale.current.regionCode ?? "unknown"
    }
    
    static func getLocalLanguageCode() -> String {
        return Locale.preferredLanguages.first ?? "en"
    }
    
    static func getDeviceUUID() -> String {
        return UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
    }
    
    /// 判断当前设备是不是比 iPhone 15 更旧的机型
    public static func isOlderThanIPhone15() -> Bool {
        let modelIdentifier = getDeviceModel() // 如 "iPhone14,5"
        
        if modelIdentifier.hasPrefix("iPhone") {
            let versionString = modelIdentifier
                .replacingOccurrences(of: "iPhone", with: "")
                .split(separator: ",")
                .first
            if let versionString = versionString, let majorVersion = Int(versionString) {
                return majorVersion < 15
            }
        }
        
        return true  // 无法识别则保守认为是旧设备
    }
}
