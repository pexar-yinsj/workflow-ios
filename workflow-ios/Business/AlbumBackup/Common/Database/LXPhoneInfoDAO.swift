//
//  LXPhoneInfoDAO.swift
//  workflow-ios
//
//  Created by Comic Zhang on 8/15/25.
//

import Foundation
import GRDB
import UIKit

final class LXPhoneInfoDAO {
    static let shared = LXPhoneInfoDAO()
    private init() {}

    private var dbPool: DatabasePool? { LXDatabaseManager.shared.dbPool }
    private let phoneTable = LXDatabaseMigrator.phoneTable
    
    // ✅ 新增：Queue 优先
    private var dbQueue: DatabaseQueue? {
        LXDatabaseManager.shared.dbQueue
    }

    /// 选择完磁盘并 setupDatabase 成功后调用：
    /// - 若当前设备记录存在：更新动态字段（不改 model_name）
    /// - 若不存在：为 model_name 去重后插入一条
    func registerOrUpdateCurrentPhoneInDisk() throws {
        guard let dbQueue else {
            print("[LXPhoneInfoDAO] dbPool not ready.")
            return
        }
        try self.dbQueue.safeWrite { db in
            let uid       = UIDevice.persistentVendorID
            let now       = Int(Date().timeIntervalSince1970)
            let sysVer    = UIDevice.current.systemVersion
            let appVer    = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
            let appBuild  = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
            let storageMB = UIDevice.totalStorageMB()

            let exists = try Bool.fetchOne(
                db,
                sql: "SELECT EXISTS(SELECT 1 FROM \(phoneTable) WHERE unique_device_id = ?)",
                arguments: [uid]
            ) ?? false

            if exists {
                try db.execute(
                    sql: """
                        UPDATE \(phoneTable)
                        SET system_version = ?, app_version = ?, app_build = ?,
                            storage_total_mb = ?, updated_at = ?
                        WHERE unique_device_id = ?
                        """,
                    arguments: [sysVer, appVer, appBuild, storageMB ?? NSNull(), now, uid]
                )
            } else {
                let baseName    = UIDevice.current.modelName
                let uniqueName  = try Self.nextUniqueModelName(db: db, base: baseName)
                let deviceModel = UIDevice.hardwareIdentifier()
                try db.execute(
                    sql: """
                        INSERT INTO \(phoneTable)
                        (unique_device_id, device_type, device_model, model_name, system_version,
                         app_version, app_build, storage_total_mb, created_at, updated_at)
                        VALUES (?, 'iOS', ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [uid, deviceModel, uniqueName, sysVer, appVer, appBuild, storageMB ?? NSNull(), now, now]
                )
            }
        }
    }

    /// 返回用于创建备份目录的 “设备目录名”（来自 DB 的 model_name；DB 未就绪则回退到系统机型名）
    func fetchCurrentModelFolderName() -> String {
        guard let dbQueue else { return UIDevice.current.modelName }
        do {
            let name: String? = try self.dbQueue.safeRead(defaultValue: nil) { db in
                try String.fetchOne(
                    db,
                    sql: "SELECT model_name FROM \(phoneTable) WHERE unique_device_id = ? LIMIT 1",
                    arguments: [UIDevice.persistentVendorID]
                )
            }
            return name ?? UIDevice.current.modelName
        } catch {
            logError("[LXPhoneInfoDAO] fetchCurrentModelFolderName error: \(error)")
            return UIDevice.current.modelName
        }
    }

    // MARK: - Helpers
    /// 生成不与现有记录冲突的名称：base, base (1), base (2)...
    private static func nextUniqueModelName(db: Database, base: String) throws -> String {
        // 1) 规范化：去掉首尾空格
        let normBase = base.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 2) LIKE 转义：防止 base 中的 % 或 _ 被当作通配符
        let escapedBase = normBase
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%",  with: "\\%")
            .replacingOccurrences(of: "_",  with: "\\_")
        
        // 只匹配严格的 "base (n)"，不会匹配 "base Max (1)"
        // 注意我们在 LIKE 中写的是 "base (%)" —— 中间有空格和左括号
        let like = "\(escapedBase) (%)"
        
        // 3) 查已占用名称（可选：COLLATE NOCASE 忽略大小写）
        let taken: [String] = try String.fetchAll(
            db,
            sql: """
                SELECT model_name
                  FROM \(LXDatabaseMigrator.phoneTable)
                 WHERE model_name = ? COLLATE NOCASE
                    OR model_name LIKE ? ESCAPE '\\' COLLATE NOCASE
                """,
            arguments: [normBase, like]
        )
        
        // 4) 如果 base 未被占用，直接用
        guard taken.contains(where: { $0.caseInsensitiveCompare(normBase) == .orderedSame }) else {
            return normBase
        }
        
        // 5) 解析已有的最大尾号
        var maxN = 0
        for name in taken {
            if let n = parseSuffixIndex(name, base: normBase), n > maxN { maxN = n }
        }
        return "\(normBase) (\(maxN + 1))"
    }
    
    /// 解析严格形态的 "base (n)"，其余返回 nil
    private static func parseSuffixIndex(_ s: String, base: String) -> Int? {
        // 必须是以 "base (" 开头、以 ")" 结束，避免匹配 "base Max (1)"
        guard s.hasPrefix(base + " ("), s.hasSuffix(")") else { return nil }
        let start = s.index(s.startIndex, offsetBy: base.count + 2) // after "base ("
        let end   = s.index(before: s.endIndex)                     // before ")"
        return Int(s[start..<end])
    }
}
