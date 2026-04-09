//
//  LXNFCCardLockModel.swift
//  workflow-ios
//
//  Created by Lexar on 2026/3/24.
//

import Foundation

class LXNFCCardLockModel: Codable, Equatable {
    var serialNumber: String
    var failed_pwd_attempts: Int64 = 0   // 添加旧卡（助记词添加、密码添加）、修改密码过程连续输入错误密码的次数
    var lock_start_time: Int64 = 0   //锁定开始时间（Unix 时间戳）
    var lock_duration: Int64 = 0  // 锁定时长（秒）
    
    init(serialNumber: String) {
        self.serialNumber = serialNumber
        self.failed_pwd_attempts = 0
        self.lock_start_time = 0
        self.lock_duration = 0
    }
    
    // MARK: - 锁定状态判断
    /// 是否正在锁定中
    var isLocked: Bool {
        if isPermanentLock {
            return true
        }
        
        guard lock_start_time > 0, lock_duration > 0 else {
            return false
        }
        let now = Int64(Date().timeIntervalSince1970)
        return now - lock_start_time < lock_duration
    }

    /// 剩余锁定时间（秒）
    var remainingLockTime: Int64 {
        guard lock_start_time > 0, lock_duration > 0 else {
            return 0
        }

        let now = Int64(Date().timeIntervalSince1970)
        let elapsed = now - lock_start_time

        if elapsed >= lock_duration {
            return 0
        }

        return lock_duration - elapsed
    }

    /// 是否永久锁定
    var isPermanentLock: Bool {
        return failed_pwd_attempts >= LXNFCCrackProtectionHelper.min_permanent_lock_pwd_attepmts
    }
    
    /// 开始锁定
    func startLock(failAttempt: Int64, lockDuration: Int64) {
        failed_pwd_attempts = (failAttempt > 0) ? failAttempt : (failed_pwd_attempts + 1)
        lock_start_time = Int64(Date().timeIntervalSince1970)

        if lockDuration <= 0 {
            lock_duration = 0
        } else if lockDuration > LXNFCCrackProtectionHelper.max_lock_seconds { // 最大100年
            lock_duration = LXNFCCrackProtectionHelper.max_lock_seconds
        } else {
            lock_duration = lockDuration
        }
    }
    
    /// 清除锁定
    func resetLock() {
        failed_pwd_attempts = 0
        lock_start_time = 0
        lock_duration = 0
    }
    
    static func == (lhs: LXNFCCardLockModel, rhs: LXNFCCardLockModel) -> Bool {
        lhs.serialNumber == rhs.serialNumber
    }
}

