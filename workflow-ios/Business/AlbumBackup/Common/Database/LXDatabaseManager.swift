//
//  LXDatabaseManager.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/12/30.
//

import Foundation
import GRDB

/// 管理数据库连接、初始化 DatabasePool，以及全局配置
final class LXDatabaseManager {
    static let shared = LXDatabaseManager()
    
    var isOpen: Bool { dbQueue != nil }       // 方便外部判断
    
    private var isDatabaseCorrupted = false
    
    private(set) var dbQueue: DatabaseQueue?
    
    private var scopedDiskURL: URL?
    
    // 当前进入相册备份session 有没有进行过旧库到新库的数据拷贝
    var hasKickedLegacyImport: Bool = false
    
    private init() {}
    
    func closeIfOpen() {
        logInfo("[LXDatabaseManager]--closeIfOpen")
        // interrupt 可以打断正在进行的 sqlite 操作（如果 GRDB 版本不支持，可删）
        dbQueue?.interrupt()
        dbQueue = nil
    }
    
    func markCorrupted() {
        logError("[LXDatabaseManager]--⚠️ Database marked as corrupted.")
        isDatabaseCorrupted = true
        closeIfOpen()
    }
    
    /// 清理数据库与权限等所有资源
    func clear() {
        logInfo("[LXDatabaseManager]--🧹 clear called")

        // 1. 关闭 SQLite
        closeIfOpen()

        // 2. 释放权限
//        if let url = scopedDiskURL {
//            logInfo("[LXDatabaseManager]--🧹 stopAccessingSecurityScopedResource on \(url.path)")
//            url.stopAccessingSecurityScopedResource()
//        }
        scopedDiskURL = nil

        // 3. 清理标志位
        hasKickedLegacyImport = false
    }
    

    /// 计算并确保外接盘数据库路径存在：.../<BackupRoot>/.lexar_db/db.sqlite
    func externalDatabasePath(usbURL: URL) throws -> URL {
        let fm = FileManager.default
        let rootBackupFolderName = LXPhotoBackupManager.getBackupRootFolderName()
        let rootBackupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName, isDirectory: true)
        if !fm.fileExists(atPath: rootBackupFolderURL.path) {
            try fm.createDirectory(at: rootBackupFolderURL, withIntermediateDirectories: true, attributes: nil)
            print("[LXDatabaseManager] Root backup folder created at \(rootBackupFolderURL)")
        }
        let hiddenDBFolderURL = rootBackupFolderURL.appendingPathComponent(".lexar_db", isDirectory: true)
        if !fm.fileExists(atPath: hiddenDBFolderURL.path) {
            try fm.createDirectory(at: hiddenDBFolderURL, withIntermediateDirectories: true, attributes: nil)
            print("[LXDatabaseManager] Hidden DB folder created at \(hiddenDBFolderURL)")
        }
        return hiddenDBFolderURL.appendingPathComponent("LexarDatabase_external.sqlite", isDirectory: false)
    }
    
    /// 最终版 setup：不用 WAL，固定 DELETE
    func setupDatabase(usbURL: URL) throws {
        guard usbURL.startAccessingSecurityScopedResource() else {
            logInfo("[LXDatabaseManager]--setupDatabase--startAccessingSecurityScopedResource failed")
            throw NSError(domain: "LXDB", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Failed to access the security-scoped resource."])
        }
        
        logInfo("[LXDatabaseManager]--setupDatabase--begin")
        self.scopedDiskURL = usbURL
        
        defer {
            logInfo("[LXDatabaseManager]--setupDatabase--defer")
//            usbURL.stopAccessingSecurityScopedResource()
        }
        
        // 1) 路径 & Key
        let dbURL = try externalDatabasePath(usbURL: usbURL)
        let hiddenFolderURL = dbURL.deletingLastPathComponent()
        let rawKeyHex = try LexarDBCrypto.rawKeyHex(hiddenDBFolderURL: hiddenFolderURL)
        logDebug("[DB RAW KEY HEX] \(rawKeyHex)")
        
        // 2) 彻底关闭旧库
        closeIfOpen()
        
        // 3) 物理清理 WAL/SHM（新盘可无文件；有也直接删，避免残留映射）
        let fm = FileManager.default
        for ext in ["sqlite-wal", "sqlite-shm"] {
            let f = dbURL.appendingPathExtension(ext)
            _ = try? fm.removeItem(at: f)
        }
        
        // 4) 统一配置（不在这里直接改 journal_mode；等打开后一次性切）
        var config = Configuration()
        config.maximumReaderCount = 1 // 单连接；保守稳一点
        config.prepareDatabase { db in
            // SQLCipher 基础
            try db.execute(sql: "PRAGMA cipher_compatibility = 4")
            try db.execute(sql: "PRAGMA cipher_page_size = 4096")
            try db.execute(sql: "PRAGMA key = \"x'\(rawKeyHex)'\"")
            
            // 写入稳健性
            try db.execute(sql: "PRAGMA foreign_keys=ON")
            try db.execute(sql: "PRAGMA busy_timeout=3000")
            try db.execute(sql: "PRAGMA synchronous=FULL")
            try db.execute(sql: "PRAGMA fullfsync=ON")
            // ❌ 不设 mmap_size；不在这里设 journal_mode
        }
        
        // 5) 打开单连接并固定为 DELETE（非事务上下文）
        let queue = try DatabaseQueue(path: dbURL.path, configuration: config)
        try queue.inDatabase { db in
            _ = try String.fetchOne(db, sql: "PRAGMA wal_checkpoint(TRUNCATE)") // 有就清
            _ = try String.fetchOne(db, sql: "PRAGMA journal_mode=DELETE")      // 关键：禁 WAL
        }
        
        // 6) 迁移
        try LXDatabaseMigrator.runMigrations(on: queue)
        
        // 7) 仅日志验证
        let cipher: String? = try queue.read { db in try String.fetchOne(db, sql: "PRAGMA cipher_version") }
        let mode  : String? = try queue.read { db in try String.fetchOne(db, sql: "PRAGMA journal_mode") }
        logDebug("[DB-DEBUG] cipher=\(cipher ?? "nil"), mode=\(mode ?? "nil")") // 期待 delete
        
        // 8) 替换为 queue
        self.dbQueue = queue
        isDatabaseCorrupted = false 
        logInfo("[LXDatabaseManager]-- ✅ Database setup at: \(dbURL.path)")
    }
    
    /// （可选）测试用：能否用 raw key 打开
    private func canOpenWithRawKey(path: String, rawKeyHex: String) -> Bool {
        var cfg = Configuration()
        cfg.prepareDatabase { db in
            try db.execute(sql: "PRAGMA cipher_compatibility = 4")
            try db.execute(sql: "PRAGMA cipher_page_size = 4096")
            try db.execute(sql: "PRAGMA key = \"x'\(rawKeyHex)'\"")
        }
        do {
            let q = try DatabaseQueue(path: path, configuration: cfg)
            let v = try q.read { db in try String.fetchOne(db, sql: "PRAGMA cipher_version") }
            return (v?.isEmpty == false)
        } catch {
            return false
        }
    }
}


extension LXDatabaseManager {
    /// 如果数据库未打开，则用 getBackupSSDUrl 获取外接盘路径并重新建立数据库连接
    func resetupDatabaseIfNeeded() {
        if isOpen && !isDatabaseCorrupted {
            logInfo("[LXDatabaseManager]-- resetupDatabaseIfNeeded isOpen and healthy isOpen:\(isOpen) isDatabaseCorrupted:\(isDatabaseCorrupted)")
            return
        }
        
        guard let usbURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl() else {
            logError("[LXDatabaseManager]--❌ resetupDatabaseIfNeeded: no SSD URL available.")
            return
        }
        
        do {
            try setupDatabase(usbURL: usbURL)
            isDatabaseCorrupted = false
        } catch {
            logError("[LXDatabaseManager]-- ❌ resetupDatabaseIfNeeded failed: \(error)")
        }
    }
}

// MARK: - 导入完成标记：放在 LXDatabaseManager 的扩展里
extension LXDatabaseManager {
    /// 旧版沙盒数据库是否存在（仅检测，不创建）
    static func legacyDatabaseURLIfExists() -> URL? {
        do {
            let fm = FileManager.default
            let libraryURL = try fm.url(for: .libraryDirectory, in: .userDomainMask,
                                        appropriateFor: nil, create: false)
            let lexarDir = libraryURL.appendingPathComponent("Lexar")
            let dbURL = lexarDir.appendingPathComponent("LexarDatabase.sqlite")
            return fm.fileExists(atPath: dbURL.path) ? dbURL : nil
        } catch {
            return nil
        }
    }
    
    // MARK: - Import flag (per-device + per-disk) 存在本机 UserDefaults
    private static func importFlagKey(for diskId: String) -> String {
        return "imported_\(UIDevice.persistentVendorID)_\(diskId)"
    }
    
    static func isImported(diskId: String) -> Bool {
        UserDefaults.standard.bool(forKey: importFlagKey(for: diskId))
    }
    
    static func setImported(diskId: String) {
        UserDefaults.standard.set(true, forKey: importFlagKey(for: diskId))
    }
    
    static func clearImported(diskId: String) {
        UserDefaults.standard.removeObject(forKey: importFlagKey(for: diskId))
    }
    
    /// 从旧沙盒库导入到外接盘新库（仅导入当前 diskId & file_asset_identifier 非空的数据）。
    /// - 注意：要求外接盘新库已打开到 `LXDatabaseManager.shared.dbPool`
    func importIfNeeded(for diskId: String) {
        // 旧库是否存在 + 避免重复导入
        guard let legacyURL = Self.legacyDatabaseURLIfExists(),
              !Self.isImported(diskId: diskId) else { return }
        guard let dbQueue = LXDatabaseManager.shared.dbQueue else {
            logInfo("[LXDatabaseManager]--[importIfNeeded]--❌ importIfNeeded: new DB not ready"); return
        }
        
        logInfo("[LXDatabaseManager]--[importIfNeeded]--begin")
        
        let uid = UIDevice.persistentVendorID
        
        do {
            // 1) 打开旧库（明文旧库）
            let legacyQ = try DatabaseQueue(path: legacyURL.path)
            
            // 2) 在新库里写事务；旧库只读
            try self.dbQueue.safeWrite { newDB in
                // 预编译插入语句（IGNORE 依赖唯一索引去重：unique_device_id, file_asset_identifier, disk_id）
                let insertSQL = """
                INSERT OR IGNORE INTO lx_media_backup
                (disk_id, file_path, file_name, file_size, file_creation_time,
                 media_item_type, is_deleted, from_resource, duration,
                 file_asset_identifier, unique_device_id)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """
                let insertStmt = try newDB.makeStatement(sql: insertSQL)
                
                // 仅导入当前盘，且 asset_id 非空
                let selectSQL = """
                SELECT file_path, file_name, file_size, file_creation_time,
                       media_item_type, is_deleted, from_resource, duration,
                       file_asset_identifier
                FROM lx_media_backup
                WHERE disk_id = ?
                  AND file_asset_identifier IS NOT NULL
                  AND file_asset_identifier <> ''
                """
                
                try legacyQ.read { oldDB in
                    let cursor = try Row.fetchCursor(oldDB, sql: selectSQL, arguments: [diskId])
                    var scanned = 0
                    while let row = try cursor.next() {
                        scanned += 1
                        let filePath: String  = row["file_path"] ?? ""
                        let fileName: String  = row["file_name"] ?? ""
                        let fileSize: Int64   = row["file_size"] ?? 0
                        let ctime: Int64      = row["file_creation_time"] ?? 0
                        let mediaType: Int    = row["media_item_type"] ?? 0
                        let deleted: Bool     = row["is_deleted"] ?? false
                        let fromRes: Int      = row["from_resource"] ?? 0
                        let duration: Double  = row["duration"] ?? 0.0
                        let assetId: String   = row["file_asset_identifier"] ?? ""
                        if assetId.isEmpty { continue } // 双保险
                        
                        // 直接用 execute(arguments:) 绑定并执行；无需 reset()
                        try insertStmt.execute(arguments: [
                            diskId,
                            filePath,
                            fileName,
                            fileSize,
                            ctime,
                            mediaType,
                            deleted,
                            fromRes,
                            duration,
                            assetId,
                            uid
                        ])
                    }
                    logInfo("[LXDatabaseManager]--[importIfNeeded]-- importIfNeeded: scanned \(scanned) rows for diskId=\(diskId)")
                }
            }
            
            // 3) 标记已导入
            Self.setImported(diskId: diskId)
            logInfo("[LXDatabaseManager]--[importIfNeeded]-- Legacy import finished for diskId=\(diskId)")
            
        } catch {
            logInfo("[LXDatabaseManager]--[importIfNeeded]-- importIfNeeded failed: \(error)")
        }
    }
}
