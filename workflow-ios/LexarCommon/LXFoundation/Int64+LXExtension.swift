//
//  Int64+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2026/3/25.
//

import Foundation

extension Int64 {
    
    /// 最大秒数（24小时）
    private static let maxSeconds: Int64 = 24 * 60 * 60
    
    /// 安全秒数（去负数 + 限制最大值）
    private var safeSeconds: Int64 {
        return Swift.min(Swift.max(0, self), Self.maxSeconds)
    }
    
    // MARK: - HH:mm:ss
    /// 转换为 HH:mm:ss（最大 24:00:00）
    var toHHMMSS: String {
        let total = safeSeconds
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        return String(format: "%02lld:%02lld:%02lld", hours, minutes, seconds)
    }
    
    // MARK: - mm:ss（常用于倒计时）
    /// 转换为 mm:ss（小于1小时常用）
    var toMMSS: String {
        let total = safeSeconds
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02lld:%02lld", minutes, seconds)
    }
    
    // MARK: - 智能格式（推荐用于 UI）
    /// 自动选择格式：
    /// - >= 1小时 → HH:mm:ss
    /// - < 1小时 → mm:ss
    var toSmartTime: String {
        let total = safeSeconds
        if total >= 3600 {
            return total.toHHMMSS
        } else {
            return total.toMMSS
        }
    }
}
