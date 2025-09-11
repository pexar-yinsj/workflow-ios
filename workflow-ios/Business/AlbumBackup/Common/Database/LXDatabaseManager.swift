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
    var isOpen: Bool { dbQueue != nil }       // 方便外部判断
    
    private(set) var dbQueue: DatabaseQueue?
    
    // 当前进入相册备份session 有没有进行过旧库到新库的数据拷贝
    var hasKickedLegacyImport: Bool = false
    
    private init() {}
    
    func closeIfOpen() {
        // interrupt 可以打断正在进行的 sqlite 操作（如果 GRDB 版本不支持，可删）
        dbQueue?.interrupt()
        dbPool?.interrupt()
        
        dbQueue = nil
        dbPool  = nil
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

//    /// 最终版：强制非 WAL（DELETE），支持 SQLCipher，读得到记录，拔盘尽量不崩
//    func setupDatabase(usbURL: URL) throws {
//        // 1) 安全域权限
//        guard usbURL.startAccessingSecurityScopedResource() else {
//            throw NSError(domain: "LXDB", code: -1,
//                          userInfo: [NSLocalizedDescriptionKey: "Failed to access the security-scoped resource."])
//        }
//        defer { usbURL.stopAccessingSecurityScopedResource() }
//
//        // 2) 路径 & Key
//        let dbURL = try externalDatabasePath(usbURL: usbURL)
//        let hiddenFolderURL = dbURL.deletingLastPathComponent()
//        let rawKeyHex = try LexarDBCrypto.rawKeyHex(hiddenDBFolderURL: hiddenFolderURL)
//        logDebug("[DB RAW KEY HEX] \(rawKeyHex)")
//
//        // 3) 先彻底关旧库，避免连接悬挂
//        LXDatabaseManager.shared.closeIfOpen()
//
//        // 4) 物理清理 WAL/SHM（你现在是全新外接库，安全可清）
//        let walURL = dbURL.appendingPathExtension("sqlite-wal")
//        let shmURL = dbURL.appendingPathExtension("sqlite-shm")
//        try? FileManager.default.removeItem(at: walURL)
//        try? FileManager.default.removeItem(at: shmURL)
//
//        // 5) 仅用于开库与切换 DELETE 的基础配置（不要在这里改 journal_mode）
//        var baseConfig = Configuration()
//        baseConfig.prepareDatabase { db in
//            // 解密 & 基础
//            try db.execute(sql: "PRAGMA cipher_compatibility = 4")
//            try db.execute(sql: "PRAGMA cipher_page_size = 4096")
//            try db.execute(sql: "PRAGMA key = \"x'\(rawKeyHex)'\"")
//            // 安全项
//            try db.execute(sql: "PRAGMA foreign_keys=ON")
//            try db.execute(sql: "PRAGMA busy_timeout=3000")
//            // ❌ 不在这里设置 journal_mode，避免“事务内切换失败/锁”问题
//        }
//
//        // 6) Phase A：单连接（Queue）非事务上下文，一次性切换到 DELETE 并设置写入稳健性
//        do {
//            let q = try DatabaseQueue(path: dbURL.path, configuration: baseConfig)
//            try q.inDatabase { db in // 非事务上下文
//                // 先确保没有遗留 WAL
//                _ = try String.fetchOne(db, sql: "PRAGMA wal_checkpoint(TRUNCATE)")
//                // 切换为 DELETE（关键点）
//                let mode: String? = try String.fetchOne(db, sql: "PRAGMA journal_mode=DELETE")
//                logDebug("[DB-DEBUG] set journal_mode=\(mode ?? "nil")")
//                // 写入稳健性
//                try db.execute(sql: "PRAGMA synchronous=FULL")
//                try db.execute(sql: "PRAGMA fullfsync=ON")
//            }
//            // `q` 作用域结束即关闭该连接
//        }
//
//        // 7) Phase B：真正的连接池（Pool）
//        var poolConfig = baseConfig
//        poolConfig.maximumReaderCount = 2 // 降点并发，拔盘更稳
//        let pool = try DatabasePool(path: dbURL.path, configuration: poolConfig)
//
//        // 8) 跑迁移（不会再动 journal_mode）
//        try LXDatabaseMigrator.runMigrations(on: pool)
//
//        // 9) 验证当前模式 & 版本（仅日志）
//        let modeNow: String? = try pool.read { db in
//            try String.fetchOne(db, sql: "PRAGMA journal_mode")
//        }
//        let cipherVer: String? = try pool.read { db in
//            try String.fetchOne(db, sql: "PRAGMA cipher_version")
//        }
//        logDebug("[DB-DEBUG] cipher=\(cipherVer ?? "nil"), mode=\(modeNow ?? "nil")") // 期望看到 delete
//
//        // 10) 挂到单例
//        LXDatabaseManager.shared.dbPool = pool
//        logDebug("[DB-DEBUG] ✅ Database setup at: \(dbURL.path)")
//    }
    
    /// 最终版 setup：不用 WAL，固定 DELETE
    func setupDatabase(usbURL: URL) throws {
        guard usbURL.startAccessingSecurityScopedResource() else {
            throw NSError(domain: "LXDB", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Failed to access the security-scoped resource."])
        }
        defer { usbURL.stopAccessingSecurityScopedResource() }
        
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
        self.dbPool  = nil
        logDebug("[DB-DEBUG] ✅ Database setup at: \(dbURL.path)")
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
