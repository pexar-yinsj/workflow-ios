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
    
    private(set) var dbPool: DatabasePool?   // ✅ 改成可选
    var isOpen: Bool { dbPool != nil }       // 方便外部判断
    
    // 当前进入相册备份session 有没有进行过旧库到新库的数据拷贝
    var hasKickedLegacyImport: Bool = false
    
    private init() {}
    
    func closeIfOpen() {
        if dbPool != nil {
            dbPool = nil
            print("ℹ️ DB closed.")
        }
    }

    /// 数据库初始化
    /// - Parameter dbPath: 数据库文件路径
    @available(*, deprecated, message: "Use setupDatabase(usbURL:) to place DB on external drive.")
    func setupDatabase(dbPath: String? = nil) throws {
        var config = Configuration()
        config.prepareDatabase { db in
            // 启用 SQL TRACE，打印 SQL 语句
//            db.trace { print("[SQL TRACE] \($0)") }
        }
        
        // 可选：在调试时可以启用 SQL 打印
        // config.trace = { print($0) }
        
        // 获取数据库路径
        let databasePath: String
        if let path = dbPath {
            databasePath = path
        } else {
            databasePath = try getDatabasePath()
        }
        
        // 建立 Pool
        let pool  = try DatabasePool(path: databasePath, configuration: config)
        
        // 执行迁移
        try LXDatabaseMigrator.runMigrations(on: pool)
        
        // 最后再赋值给 dbPool
        dbPool = pool
        
        print("Database setup successfully at: \(databasePath)")
    }
    
    /// 获取默认的数据库文件路径
    private func getDatabasePath() throws -> String {
        let fileManager = FileManager.default
        
        // 获取 Library 目录路径
        let libraryURL = try fileManager.url(
            for: .libraryDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        
        // 构建 Lexar 子目录路径
        let lexarDirectoryURL = libraryURL.appendingPathComponent("Lexar")
        
        // 确保 Lexar 子目录存在
        if !fileManager.fileExists(atPath: lexarDirectoryURL.path) {
            try fileManager.createDirectory(at: lexarDirectoryURL, withIntermediateDirectories: true, attributes: nil)
        }
        
        // 返回数据库文件路径
        let databasePath = lexarDirectoryURL.appendingPathComponent("LexarDatabase.sqlite").path
        print("Database path: \(databasePath)") // 打印数据库路径，便于调试
        return databasePath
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

    /// 用 Raw Key（十六进制）打开/创建加密库（SQLCipher 4）
    func setupDatabase_old(usbURL: URL) throws {
        guard usbURL.startAccessingSecurityScopedResource() else {
            throw NSError(domain: "LXDB", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Failed to access the security-scoped resource."])
        }
        defer { usbURL.stopAccessingSecurityScopedResource() }
        
        let dbURL = try externalDatabasePath(usbURL: usbURL)
        let hiddenFolderURL = dbURL.deletingLastPathComponent()
        
        // ★ 统一 Raw Key：十六进制字符串
        let rawKeyHex = try LexarDBCrypto.rawKeyHex(hiddenDBFolderURL: hiddenFolderURL)
        // 建议开发期打印核对，正式版去掉：
        logDebug("[DB RAW KEY HEX] \(rawKeyHex)")
        
        var config = Configuration()
        config.prepareDatabase { db in
            // 1) 兼容 SQLCipher 4（默认 HMAC_SHA256 / PBKDF2_SHA256；raw key 不走 KDF）
            try db.execute(sql: "PRAGMA cipher_compatibility = 4")
            // 2) 页大小与 iOS 端一致
            try db.execute(sql: "PRAGMA cipher_page_size = 4096")
            // 3) 设置 Raw Key（十六进制）
            try db.execute(sql: "PRAGMA key = \"x'\(rawKeyHex)'\"")
            // ⚠️ 不要设 kdf_iter（raw key 下不会参与派生）；设了也无害，但容易混淆
        }
        
        let pool = try DatabasePool(path: dbURL.path, configuration: config)
        
        // 迁移（新库会自动建表）
        try LXDatabaseMigrator.runMigrations(on: pool)
        
        // 外接盘 PRAGMA
        try pool.write { db in
            try? db.execute(sql: "PRAGMA journal_mode=DELETE")
            try? db.execute(sql: "PRAGMA foreign_keys=ON")
            try? db.execute(sql: "PRAGMA synchronous=FULL")
            try? db.execute(sql: "PRAGMA fullfsync=ON")
        }
        
        dbPool = pool
        print("✅ Database setup (raw key, encrypted) at: \(dbURL.path)")
    }

    
    func setupDatabase(usbURL: URL) throws {
        guard usbURL.startAccessingSecurityScopedResource() else {
            throw NSError(domain: "LXDB", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Failed to access the security-scoped resource."])
        }
        defer { usbURL.stopAccessingSecurityScopedResource() }

        let dbURL = try externalDatabasePath(usbURL: usbURL)
        let hiddenFolderURL = dbURL.deletingLastPathComponent()

        let rawKeyHex = try LexarDBCrypto.rawKeyHex(hiddenDBFolderURL: hiddenFolderURL)
        logDebug("[DB RAW KEY HEX] \(rawKeyHex)")

        // 仅用于设置密钥等基础参数的配置（供 queue / pool 复用）
        var baseConfig = Configuration()
        baseConfig.prepareDatabase { db in
            // SQLCipher 基础
            try db.execute(sql: "PRAGMA cipher_compatibility = 4")
            try db.execute(sql: "PRAGMA cipher_page_size = 4096")
            try db.execute(sql: "PRAGMA key = \"x'\(rawKeyHex)'\"")

            // 这些是安全/一致性设置，可以放在 prepareDatabase
            try db.execute(sql: "PRAGMA foreign_keys=ON")
            try db.execute(sql: "PRAGMA busy_timeout=3000")
            // ❗️不要在这里设置 journal_mode（非常重要）
        }

        // Phase A: 单连接独占，把 WAL 清空并一次性切 DELETE
        do {
            let queue = try DatabaseQueue(path: dbURL.path, configuration: baseConfig)
            try queue.inDatabase { db in    // ✅ 注意：这里用 inDatabase，不是 write
                // 验证解密成功
                let cipher: String? = try String.fetchOne(db, sql: "PRAGMA cipher_version")
                logDebug("[DB-DEBUG] cipher=\(cipher ?? "nil")")

                // 先 checkpoint，清 WAL
                _ = try String.fetchOne(db, sql: "PRAGMA wal_checkpoint(TRUNCATE)")

                // 切 journal_mode（必须在非事务状态）
                let mode1: String? = try String.fetchOne(db, sql: "PRAGMA journal_mode=DELETE")
                logDebug("[DB-DEBUG] set journal_mode=\(mode1 ?? "nil")")

                try db.execute(sql: "PRAGMA synchronous=FULL")
                try db.execute(sql: "PRAGMA fullfsync=ON")
            }
            // queue 释放，连接关闭
        }

        // Phase B：再创建多连接池（不再改 journal_mode）
        let pool = try DatabasePool(path: dbURL.path, configuration: baseConfig)

        // 迁移（如果新库会自动建表；老库不影响）
        try LXDatabaseMigrator.runMigrations(on: pool)

        // 运行期可选的写入稳健性（这里也不要改 journal_mode）
        try pool.write { db in
            try? db.execute(sql: "PRAGMA synchronous=FULL")
            try? db.execute(sql: "PRAGMA fullfsync=ON")
            // temp_store/mmap_size 可不必设置；必要时仅设置一次且不要放在读路径
        }

        dbPool = pool
        logDebug("[DB-DEBUG] ✅ Database setup (raw key, encrypted) at: \(dbURL.path)")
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
        guard !isOpen else { return }
        
        guard let usbURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl() else {
            print("❌ resetupDatabaseIfNeeded: no SSD URL available.")
            return
        }
        
        do {
            try setupDatabase(usbURL: usbURL)
        } catch {
            print("❌ resetupDatabaseIfNeeded failed: \(error)")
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
    static func importIfNeeded(for diskId: String) {
        // 旧库是否存在 + 避免重复导入
        guard let legacyURL = legacyDatabaseURLIfExists(),
              !isImported(diskId: diskId) else { return }
        guard let newPool = LXDatabaseManager.shared.dbPool else {
            logDebug("❌ importIfNeeded: new DB not ready"); return
        }
        
        let uid = UIDevice.persistentVendorID
        
        do {
            // 1) 打开旧库（明文旧库）
            let legacyQ = try DatabaseQueue(path: legacyURL.path)
            
            // 2) 在新库里写事务；旧库只读
            try newPool.write { newDB in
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
                    logDebug("ℹ️ importIfNeeded: scanned \(scanned) rows for diskId=\(diskId)")
                }
            }
            
            // 3) 标记已导入
            setImported(diskId: diskId)
            logDebug("✅ Legacy import finished for diskId=\(diskId)")
            
        } catch {
            logDebug("❌ importIfNeeded failed: \(error)")
        }
    }
}
