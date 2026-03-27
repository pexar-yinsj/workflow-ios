//
//  LXNFCCardLockManager.swift
//  workflow-ios
//
//  Created by Lexar on 2026/3/24.
//

import Foundation

final class LXNFCCardLockManager {
    static let shared = LXNFCCardLockManager()
    private let storageKey = "LXNFCCardLockModels"

    /// 内存缓存
    private var cache: [String: LXNFCCardLockModel] = [:]
    private init() {
        loadFromStorage()
    }

    // MARK: - 对外方法
    /// 获取锁模型（没有就创建）
    func getModel(serialNumber: String) -> LXNFCCardLockModel {
        if let model = cache[serialNumber] {
            return model
        }
        let model = LXNFCCardLockModel(serialNumber: serialNumber)
        cache[serialNumber] = model
        return model
    }

    /// 获取本地记录的失败次数（不会创建新记录）
    func failedAttempts(serialNumber: String) -> Int64 {
        return cache[serialNumber]?.failed_pwd_attempts ?? 0
    }
    
    /// 输入错误密码
    func recordFailedAttempt(serialNumber: String, failAttempt: Int64, lockDuration: Int64) {
        let model = getModel(serialNumber: serialNumber)
        model.startLock(failAttempt: failAttempt, lockDuration: lockDuration)
        cache[serialNumber] = model
        saveToStorage()
    }

    /// 重置（输入正确密码）
    func resetLock(serialNumber: String) {
        guard let model = cache[serialNumber] else { return }
        model.resetLock()
        cache[serialNumber] = model
        saveToStorage()
    }

    /// 是否锁定
    func isLocked(serialNumber: String) -> Bool {
        return getModel(serialNumber: serialNumber).isLocked
    }

    /// 剩余时间
    func remainingTime(serialNumber: String) -> Int64 {
        return getModel(serialNumber: serialNumber).remainingLockTime
    }

    /// 是否永久锁定
    func isPermanentLocked(serialNumber: String) -> Bool {
        return getModel(serialNumber: serialNumber).isPermanentLock
    }

    /// 删除某个卡（可选）
    func remove(serialNumber: String) {
        cache.removeValue(forKey: serialNumber)
        saveToStorage()
    }

    // MARK: - 持久化
    private func saveToStorage() {
        do {
#if !APPCLIP
            logInfo("===== NFC LXNFCCardLockManager 保存 cache：\(LXLogger.prettyPrintJSON(cache))")
#endif
            let data = try JSONEncoder().encode(cache)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
#if !APPCLIP
            logInfo("===== NFC LXNFCCardLockManager 保存 cache 失败：\(error.localizedDescription)")
#endif
        }
    }

    private func loadFromStorage() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else {
            return
        }

        do {
#if !APPCLIP
            logInfo("===== NFC LXNFCCardLockManager 读取 cache：\(LXLogger.prettyPrintJSON(cache))")
#endif
            let result = try JSONDecoder().decode([String: LXNFCCardLockModel].self, from: data)
            cache = result
        } catch {
#if !APPCLIP
            logInfo("===== NFC LXNFCCardLockManager 读取 cache 失败：\(error.localizedDescription)")
#endif
        }
    }
}
