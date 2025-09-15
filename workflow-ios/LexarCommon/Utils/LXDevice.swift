//
//  LXDevice.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/3.
//
import Foundation

extension UIDevice {
    // MARK: - Constants
    private static let uniqueIDService = "com.lexar.app.uniqueid.service"
    private static let uniqueIDAccount = "persistentVendorID"
    
    
    var modelName: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        
        return mapToDevice(identifier: identifier)
    }
    
    private func mapToDevice(identifier: String) -> String {
        let deviceMap: [String: String] = [
            // iPhone Simulator
            "i386": "iPhone Simulator",
            "x86_64": "iPhone Simulator",
            "arm64": "iPhone Simulator",
            
            // iPhone models
            "iPhone10,6": "iPhone X GSM",
            "iPhone11,2": "iPhone XS",
            "iPhone11,4": "iPhone XS Max",
            "iPhone11,6": "iPhone XS Max Global",
            "iPhone11,8": "iPhone XR",
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone12,8": "iPhone SE 2nd Gen",
            "iPhone13,1": "iPhone 12 Mini",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 Mini",
            "iPhone14,5": "iPhone 13",
            "iPhone14,6": "iPhone SE 3rd Gen",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            // iPhone 17 models
            "iPhone18,1": "iPhone 17 Pro",
            "iPhone18,2": "iPhone 17 Pro Max",
            "iPhone18,3": "iPhone 17",
            "iPhone18,4": "iPhone Air",

            // iPad models
            "iPad7,1": "iPad Pro 2nd Gen (WiFi)",
            "iPad7,2": "iPad Pro 2nd Gen (WiFi+Cellular)",
            "iPad7,3": "iPad Pro 10.5-inch 2nd Gen",
            "iPad7,4": "iPad Pro 10.5-inch 2nd Gen",
            "iPad7,5": "iPad 6th Gen (WiFi)",
            "iPad7,6": "iPad 6th Gen (WiFi+Cellular)",
            "iPad7,11": "iPad 7th Gen 10.2-inch (WiFi)",
            "iPad7,12": "iPad 7th Gen 10.2-inch (WiFi+Cellular)",
            "iPad8,1": "iPad Pro 11 inch 3rd Gen (WiFi)",
            "iPad8,2": "iPad Pro 11 inch 3rd Gen (1TB, WiFi)",
            "iPad8,3": "iPad Pro 11 inch 3rd Gen (WiFi+Cellular)",
            "iPad8,4": "iPad Pro 11 inch 3rd Gen (1TB, WiFi+Cellular)",
            "iPad8,5": "iPad Pro 12.9 inch 3rd Gen (WiFi)",
            "iPad8,6": "iPad Pro 12.9 inch 3rd Gen (1TB, WiFi)",
            "iPad8,7": "iPad Pro 12.9 inch 3rd Gen (WiFi+Cellular)",
            "iPad8,8": "iPad Pro 12.9 inch 3rd Gen (1TB, WiFi+Cellular)",
            "iPad8,9": "iPad Pro 11 inch 4th Gen (WiFi)",
            "iPad8,10": "iPad Pro 11 inch 4th Gen (WiFi+Cellular)",
            "iPad8,11": "iPad Pro 12.9 inch 4th Gen (WiFi)",
            "iPad8,12": "iPad Pro 12.9 inch 4th Gen (WiFi+Cellular)",
            "iPad11,1": "iPad mini 5th Gen (WiFi)",
            "iPad11,2": "iPad mini 5th Gen",
            "iPad11,3": "iPad Air 3rd Gen (WiFi)",
            "iPad11,4": "iPad Air 3rd Gen",
            "iPad11,6": "iPad 8th Gen (WiFi)",
            "iPad11,7": "iPad 8th Gen (WiFi+Cellular)",
            "iPad12,1": "iPad 9th Gen (WiFi)",
            "iPad12,2": "iPad 9th Gen (WiFi+Cellular)",
            "iPad14,1": "iPad mini 6th Gen (WiFi)",
            "iPad14,2": "iPad mini 6th Gen (WiFi+Cellular)",
            "iPad13,1": "iPad Air 4th Gen (WiFi)",
            "iPad13,2": "iPad Air 4th Gen (WiFi+Cellular)",
            "iPad13,4": "iPad Pro 11 inch 5th Gen",
            "iPad13,5": "iPad Pro 11 inch 5th Gen",
            "iPad13,6": "iPad Pro 11 inch 5th Gen",
            "iPad13,7": "iPad Pro 11 inch 5th Gen",
            "iPad13,8": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,9": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,10": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,11": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,16": "iPad Air 5th Gen (WiFi)",
            "iPad13,17": "iPad Air 5th Gen (WiFi+Cellular)",
            "iPad13,18": "iPad 10th Gen",
            "iPad13,19": "iPad 10th Gen",
            "iPad14,3": "iPad Pro 11 inch 4th Gen",
            "iPad14,4": "iPad Pro 11 inch 4th Gen",
            "iPad14,5": "iPad Pro 12.9 inch 6th Gen",
            "iPad14,6": "iPad Pro 12.9 inch 6th Gen",
            "iPad14,8": "iPad Air 6th Gen",
            "iPad14,9": "iPad Air 6th Gen",
            "iPad14,10": "iPad Air 7th Gen",
            "iPad14,11": "iPad Air 7th Gen",
            "iPad16,3": "iPad Pro 11 inch 5th Gen",
            "iPad16,4": "iPad Pro 11 inch 5th Gen",
            "iPad16,5": "iPad Pro 12.9 inch 7th Gen",
            "iPad16,6": "iPad Pro 12.9 inch 7th Gen",
        ]
        
        return deviceMap[identifier] ?? identifier // Return identifier if not found
    }
    
    /// App 的持久唯一 ID（优先 Keychain；无则用 IDFV 生成并写入 Keychain）
    static var persistentVendorID: String {
        if let saved = keychainRead(service: uniqueIDService, account: uniqueIDAccount) {
            return saved
        }
        // 首次：用 IDFV（拿不到就用随机 UUID）并落盘到 Keychain
        let base = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        _ = keychainSave(value: base, service: uniqueIDService, account: uniqueIDAccount)
        return base
    }
    
    /// 清除 Keychain 中的持久唯一 ID（建议仅在 DEBUG/TESTFLIGHT 调用）
    static func clearPersistentVendorIDFromKeychain() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: uniqueIDService,
            kSecAttrAccount as String: uniqueIDAccount
        ]
        let status = SecItemDelete(query as CFDictionary)
        switch status {
        case errSecSuccess:
            logDebug("✅ Cleared Keychain item: \(uniqueIDService)/\(uniqueIDAccount)")
        case errSecItemNotFound:
            logDebug("ℹ️ Keychain item not found: \(uniqueIDService)/\(uniqueIDAccount)")
        default:
            logDebug("❌ Failed to clear Keychain item, status: \(status)")
        }
    }
    
    /// 重新生成并写入一个新的持久唯一 ID（可用于测试）
    static func regeneratePersistentVendorID() -> String {
        let newID = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        _ = keychainSave(value: newID, service: uniqueIDService, account: uniqueIDAccount)
        return newID
    }
    
    // MARK: - Keychain helpers
    @discardableResult
    private static func keychainSave(value: String, service: String, account: String) -> Bool {
        let data = Data(value.utf8)
        
        // 若已存在则走更新
        if keychainRead(service: service, account: account) != nil {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account
            ]
            let attrs: [String: Any] = [
                kSecValueData as String: data
            ]
            return SecItemUpdate(query as CFDictionary, attrs as CFDictionary) == errSecSuccess
        }
        
        // 不存在则新增
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            // 解锁一次后即可用，重启后也可用
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        return SecItemAdd(addQuery as CFDictionary, nil) == errSecSuccess
    }
    
    private static func keychainRead(service: String, account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    
    // MARK: - Helpers
    /// 获取硬件标识（如 iPhone16,1）
    static func hardwareIdentifier() -> String {
        var sysinfo = utsname(); uname(&sysinfo)
        return Mirror(reflecting: sysinfo.machine).children.reduce("") { acc, elem in
            guard let v = elem.value as? Int8, v != 0 else { return acc }
            return acc + String(UnicodeScalar(UInt8(v)))
        }
    }
    
    /// 设备总容量（MB）
    static func totalStorageMB() -> Int? {
        do {
            let attrs = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
            if let total = (attrs[.systemSize] as? NSNumber)?.int64Value {
                return Int(total / 1024 / 1024)
            }
        } catch { }
        return nil
    }
}
