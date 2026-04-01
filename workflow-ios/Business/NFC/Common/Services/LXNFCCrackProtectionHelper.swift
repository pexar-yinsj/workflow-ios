//
//  LXNFCCrackProtectionHelper.swift
//  workflow-ios
//
//  Created by Lexar on 2026/3/23.
//

/**
 封装防止暴力破解相关逻辑
 */

import Foundation

class LXNFCCrackProtectionHelper: NSObject {
    
    // 防暴力破解的新固件标识
    static let antiBF_identifier = "ANTIBF"
    // 最低开始锁定的密码输入错误次数
    static let min_start_lock_pwd_attepmts: Int64 = 6
    // 开始永久锁定的密码输入错误次数
    static let min_permanent_lock_pwd_attepmts: Int64 = 13
    // 永久锁定的时候设置为 100 年
    static let max_lock_seconds: Int64 = 100 * 365 * 24 * 3600
    
    /// 锁定策略（从 min_start_lock 开始）
    private let lockDurations: [Int64] = [
        60,             // 第 6 次，锁定 1 分钟
        5 * 60,         // 第 7 次，锁定 5 分钟
        15 * 60,        // 第 8 次，锁定 15 分钟
        60 * 60,        // 第 9 次，锁定 1 小时
        3 * 60 * 60,    // 第 10 次，锁定 3 小时
        12 * 60 * 60,   // 第 11 次，锁定 12 小时
        24 * 60 * 60    // 第 12 次，锁定 24 小时
    ]
    
    static let shared = LXNFCCrackProtectionHelper()
    private override init() {}
    
    // 判断是否是新固件
    public func isAntiBF(randomCodeData: Data?) -> Bool {
        guard let randomCodeData = randomCodeData, randomCodeData.count == 16 else {
            return false
        }
        // ✅ 取出下标 1...6（共 6 bytes）
        let subData = randomCodeData.subdata(in: 1..<7)
        // ✅ 转成字符串（ASCII）
        guard let str = String(data: subData, encoding: .ascii) else {
            return false
        }
        // ✅ 判断是否为 "ANTIBF"
        return str == LXNFCCrackProtectionHelper.antiBF_identifier
    }
    
    // 处理添加旧卡（助记词添加、密码添加）、修改密码过程密码错误的情况
    public func handlePwdError(serialNumber: String?,
                               randomCode: Data?,
                               resultState: LXNFCSessionResultState,
                               alertTitle: String,
                               alertDescription: String,
                               unLockcompletion: (() -> Void)?,
                               lockcompletion: (() -> Void)?) {
        guard let serialNumber = serialNumber,
              let randomCodeData = randomCode,
              randomCodeData.count == 16 else {
            LXNFCResultHandler.presentErrorAlert(title: alertTitle,
                                                 description: alertDescription,
                                                 allowCallback: unLockcompletion)
            return
        }
#if !APPCLIP
                logInfo("===== NFC 开始处理密码错误并弹窗，serialNumber：\(serialNumber)")
#endif
        
        // 获取设备本地记录的失败的次数
        var failCount = LXNFCCardLockManager.shared.failedAttempts(serialNumber: serialNumber)
#if !APPCLIP
                logInfo("===== NFC 处理密码错误，从本地读取到的失败次数：\(failCount)")
#endif
        if isAntiBF(randomCodeData: randomCode) {
            // 防暴力破解的固件
            let index = Int(randomCodeData[0])
            guard index < randomCodeData.count else {
                // 校验 index 是否越界
                LXNFCResultHandler.presentErrorAlert(title: alertTitle,
                                                     description: alertDescription,
                                                     allowCallback: unLockcompletion)
                return
            }
            let value = randomCodeData[index]
            failCount = Int64(value)   // 读取固件中记录的失败次数
#if !APPCLIP
                logInfo("===== NFC 处理密码错误，从新固件中读取到的失败次数：\(failCount)")
#endif
            if !LXNFCCardLockManager.shared.isLocked(serialNumber: serialNumber) {
                // 已经过了锁定时间，时间要重新记录
                LXNFCCardLockManager.shared.recordFailedAttempt(serialNumber: serialNumber, failAttempt: failCount, lockDuration: self.getLockDurationWithFailAttempts(failAttempt: failCount))
            }
        } else {
            // 旧固件
            if !LXNFCCardLockManager.shared.isLocked(serialNumber: serialNumber) {
                // 已经过了锁定时间，失败次数要加 1，时间要重新记录
                failCount = failCount + 1
                LXNFCCardLockManager.shared.recordFailedAttempt(serialNumber: serialNumber, failAttempt: failCount, lockDuration: self.getLockDurationWithFailAttempts(failAttempt: failCount))
                failCount = LXNFCCardLockManager.shared.failedAttempts(serialNumber: serialNumber)
#if !APPCLIP
                    logInfo("===== NFC 处理旧固件密码错误，已经过了锁定时间，从本地读取到的失败次数：\(failCount)")
#endif
            } else {
#if !APPCLIP
                    logInfo("===== NFC 处理旧固件密码错误，正在锁定期间，从本地读取到的失败次数：\(failCount)，剩余秒数：\(LXNFCCardLockManager.shared.remainingTime(serialNumber: serialNumber))")
#endif
            }
        }
        self.presentPwdErrorALert(serialNumber: serialNumber,
                                  failCount: failCount,
                                  alertTitle: alertTitle,
                                  alertDescription: alertDescription,
                                  unLockcompletion: unLockcompletion,
                                  lockcompletion: lockcompletion)
    }
    
    // 展示弹窗
    private func presentPwdErrorALert(serialNumber: String,
                                      failCount: Int64,
                                      alertTitle: String,
                                      alertDescription: String,
                                      unLockcompletion: (() -> Void)?,
                                      lockcompletion: (() -> Void)?) {
        
        var title = alertTitle
        let description = alertDescription
        let attributedDescription = NSMutableAttributedString(string: "")
        let warningMsg = NSMutableAttributedString(string: "")
        
        // 需要锁定的完整的时长（秒数）
        let durationSeconds = self.getLockDurationWithFailAttempts(failAttempt: failCount)
        // 获取实际需要锁定的时长（秒数）
        let countDownSeconds = self.getCountDownSeconds(serialNumber: serialNumber, failCount: failCount)
#if !APPCLIP
                    logInfo("===== NFC 处理固件密码错误，需要锁定的完整的时长：\(durationSeconds)，实际需要锁定的时长：\(countDownSeconds)")
#endif
        
        switch failCount {
        /// ❌ 未达到锁定次数
        case ..<LXNFCCrackProtectionHelper.min_start_lock_pwd_attepmts:
            LXNFCResultHandler.presentErrorAlert(
                title: title,
                description: description,
                allowCallback: unLockcompletion
            )
            return
        /// 🔒 永久锁定
        case LXNFCCrackProtectionHelper.min_permanent_lock_pwd_attepmts...:
            title = "app_nfc_device_locked".lx_localized()
            let desStr = "app_nfc_device_locked_description".lx_localized()
                + "\n"
                + "app_nfc_contact_support".lx_localized()
            let desBoldStr = desStr.boldSubstring(
                substring: "app_nfc_contact_support".lx_localized(),
                normalFontSize: 15,
                boldFontSize: 15,
                color: getLexarColor(type: .color_text2)
            )
            
            attributedDescription.append(desBoldStr)
            LXNFCResultHandler.presentErrorAlert(
                title: title,
                attributedDescription: attributedDescription,
                allowCallback: lockcompletion
            )
            return
        /// ⏳ 临时锁定（6 ~ 12）
        default:
            title = "app_nfc_device_temporarily_locked".lx_localized()
            attributedDescription.append(
                getAttributedDescriptionStr(time: durationSeconds)
            )
            /// ⚠️ 仅在接近永久锁定时提示（10~12）
            let warningThreshold = LXNFCCrackProtectionHelper.min_permanent_lock_pwd_attepmts - 3
            if failCount >= warningThreshold {
                let leftCount = LXNFCCrackProtectionHelper.min_permanent_lock_pwd_attepmts - failCount
                warningMsg.append(
                    getAttributedWarnigStr(leftCount: Int(leftCount))
                )
            }
        }
        
        // 展示带倒计时的弹窗
        LXNFCResultHandler.presentCountDownErrorAlert (title: title,
                                                       attributedDescription: attributedDescription,
                                                       warningStr: warningMsg,
                                                       countDownSeconds: countDownSeconds,
                                                       allowCallback: lockcompletion)
    }
    
    // 获取弹窗描述文案
    private func getAttributedDescriptionStr (time: Int64) -> NSMutableAttributedString {
        let attributedDescription = NSMutableAttributedString(
            string: "app_nfc_too_many_attempts".lx_localized(),
            attributes: [
                .foregroundColor: getLexarColor(type: .color_text2)
            ]
        )
        
        let isHour = (time >= 60*60)
        let timeNum = isHour ? (time/(60*60)) : (time/60)  // 超过1小时转换成小时数，未超过1小时则转换成分钟数
        let timeStr = isHour ?
        String(format:  "app_nfc_try_again_hours_ios".lx_localized(), String(timeNum)) :
        String(format:  "app_nfc_try_again_minutes_ios".lx_localized(), String(timeNum))
               
        let timeAttrStr = timeStr.boldSubstring(
            substring: String(time),
            normalFontSize: 15,
            boldFontSize: 15,
            color: getLexarColor(type: .color_text2)
        )
        attributedDescription.append(timeAttrStr)
        return attributedDescription
    }
    
    // 获取弹窗上需要展示的锁定的倒计时时间（秒数）
    private func getCountDownSeconds (serialNumber: String,
                                      failCount: Int64) -> Int64 {
        if LXNFCCardLockManager.shared.isPermanentLocked(serialNumber: serialNumber) {
            // 永久锁定不展示倒计时
            return 0
        }
        
        if LXNFCCardLockManager.shared.isLocked(serialNumber: serialNumber) {
            // 当前正在锁定期间
            return LXNFCCardLockManager.shared.remainingTime(serialNumber: serialNumber)
        } else {
            // 已经过了锁定时间
            return self.getLockDurationWithFailAttempts(failAttempt: failCount)
        }
    }
    
    // 通过失败次数获取对应需要锁定的完整时长（秒数）
    private func getLockDurationWithFailAttempts(failAttempt: Int64) -> Int64 {
        let start = LXNFCCrackProtectionHelper.min_start_lock_pwd_attepmts
        let permanent = LXNFCCrackProtectionHelper.min_permanent_lock_pwd_attepmts
        guard failAttempt >= start else {
            // 未达到锁定
            return 0
        }
        if failAttempt >= permanent {
            // 永久锁定
            return LXNFCCrackProtectionHelper.max_lock_seconds
        }
        let index = Int(failAttempt - start)
        // 防越界保护
        guard index < lockDurations.count else {
            return lockDurations.last ?? 0
        }
        return lockDurations[index]
    }
    
    // 获取 warning 的文案
    private func getAttributedWarnigStr (leftCount: Int) -> NSMutableAttributedString {
        let attributedStr = NSMutableAttributedString(
            string: String(format:  "app_nfc_attempts_left_warning_ios".lx_localized(), String(leftCount)),
            attributes: [
                .foregroundColor: getLexarColor(type: .color_primary_default)
            ]
        )
        let lockWarning = "app_nfc_lock_warning".lx_localized().boldSubstring(
            substring: "app_nfc_lock_warning".lx_localized(),
            normalFontSize: 13,
            boldFontSize: 13,
            color: getLexarColor(type: .color_primary_default)
        )
        
        let andStr = "app_common_and".lx_localized().boldSubstring(
            substring: "",
            normalFontSize: 13,
            boldFontSize: 13,
            color: getLexarColor(type: .color_primary_default)
        )
        
        let eraseWarning = "app_nfc_erase_data".lx_localized().boldSubstring(
            substring: "app_nfc_erase_data".lx_localized(),
            normalFontSize: 13,
            boldFontSize: 13,
            color: getLexarColor(type: .color_primary_default)
        )
        
        attributedStr.append(NSAttributedString(string: " "))
        attributedStr.append(lockWarning)
        attributedStr.append(NSAttributedString(string: " "))
        attributedStr.append(andStr)
        attributedStr.append(NSAttributedString(string: " "))
        attributedStr.append(eraseWarning)
        return attributedStr
    }
}
