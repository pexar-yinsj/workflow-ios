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
    
    
    
    // ========== 新 API：传入 usbURL，创建/打开外接盘数据库 ==========
    /// 在外接盘备份根目录下创建（或复用）`.lexar_db/db.sqlite` 并打开数据库（不做旧库迁移）
    /// - Parameter usbURL: 用户选中的外接盘 URL（安全作用域）
    func setupDatabase_old(usbURL: URL) throws {
        // 1) 申请安全作用域
        guard usbURL.startAccessingSecurityScopedResource() else {
            throw NSError(domain: "LXDB", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to access the security-scoped resource."])
        }
        defer { usbURL.stopAccessingSecurityScopedResource() }
        
        // 2) 计算外盘 DB 路径（不存在则创建必要目录）
        let dbURL = try externalDatabasePath(usbURL: usbURL) // .../<BackupRoot>/.lexar_db/db.sqlite
        
        // 3) 打开/创建数据库（与之前逻辑一致）
        var config = Configuration()
        // 如需 SQL TRACE，可开启：
        // config.prepareDatabase { db in db.trace { print("[SQL TRACE] \($0)") } }
        
        let pool = try DatabasePool(path: dbURL.path, configuration: config)
//        dbPool = try DatabasePool(path: dbURL.path, configuration: config)
        
        // 4) 执行迁移（沿用你现有的 migrator）
        try LXDatabaseMigrator.runMigrations(on: pool)
        
        // 5) 针对外接盘的更稳妥 PRAGMA（避免 WAL，拔盘更安全）
        try pool.write { db in
            try? db.execute(sql: "PRAGMA journal_mode=DELETE")
            try? db.execute(sql: "PRAGMA foreign_keys=ON")
            try? db.execute(sql: "PRAGMA synchronous=FULL")   // 需要更快可改 NORMAL
            try? db.execute(sql: "PRAGMA fullfsync=ON")
        }
        
        // 最后再赋值给 dbPool
        dbPool = pool
        
        print("✅ Database setup successfully at (external): \(dbURL.path)")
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
    func setupDatabase(usbURL: URL) throws {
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


//extension LXDatabaseManager {
//    /// 读文件头是否是 "SQLite format 3\0"
//    private func isPlainSQLiteHeader(_ url: URL) -> Bool {
//        guard let fh = try? FileHandle(forReadingFrom: url) else { return false }
//        defer { try? fh.close() }
//        let header = try? fh.read(upToCount: 16)
//        return header == "SQLite format 3\u{0}".data(using: .utf8)
//    }
//
//    /// 尝试用 SQLCipher 口令打开；能返回 cipher_version 则说明“已加密且口令正确”
//    // 用给定口令尝试打开；能读到 cipher_version 即“已加密且口令正确”
//    private func canOpenAsEncrypted(path: String, passphrase: Data) -> Bool {
//        var cfg = Configuration()
//        cfg.prepareDatabase { db in
//            try db.usePassphrase(passphrase)
//            // 与桌面工具“SQLCipher 4 defaults”保持一致
//            try db.execute(sql: "PRAGMA cipher_compatibility = 4")
//            // （可选）如果你在创建库时固定了迭代与页大小，也在这里声明，避免误差
//            try db.execute(sql: "PRAGMA kdf_iter = 256000")
//            try db.execute(sql: "PRAGMA cipher_page_size = 4096")
//        }
//        do {
//            let q = try DatabaseQueue(path: path, configuration: cfg)
//            let v = try q.read { db in
//                try String.fetchOne(db, sql: "PRAGMA cipher_version")
//            }
//            return (v?.isEmpty == false)
//        } catch {
//            return false
//        }
//    }
//
//    // 将“明文库”原位升级为 SQLCipher 加密库（SQLCipher 4 默认参数）
//    private func encryptPlainDatabaseInPlace(sourcePath: String,
//                                             destTmpPath: String,
//                                             passphrase: Data) throws {
//        // 1) 以“明文”方式打开旧库（注意：不要 set key）
//        let plain = try DatabaseQueue(path: sourcePath)
//
//        try plain.inDatabase { db in
//            // 2) 附加一个“加密目标库”
//            try db.execute(
//                sql: "ATTACH DATABASE ? AS encrypted KEY ?",
//                arguments: [destTmpPath, passphrase]
//            )
//            // 3) 目标库使用 SQLCipher 4 默认兼容参数
//            try db.execute(sql: """
//                PRAGMA encrypted.cipher_compatibility = 4;
//                PRAGMA encrypted.cipher_page_size      = 4096;
//                PRAGMA encrypted.kdf_iter              = 256000;
//                """)
//            // 4) 导出所有内容到加密库
//            try db.execute(sql: "SELECT sqlcipher_export('encrypted')")
//            // 5) 分离目标库
//            try db.execute(sql: "DETACH DATABASE encrypted")
//        }
//
//        // 6) 原子替换源文件
//        let fm = FileManager.default
//        let bak = sourcePath + ".bak"
//
//        // 清理遗留文件
//        try? fm.removeItem(atPath: bak)
//        try? fm.removeItem(atPath: destTmpPath) // 若外层没删，这里再确保
//        try? fm.removeItem(atPath: sourcePath + "-wal")
//        try? fm.removeItem(atPath: sourcePath + "-shm")
//
//        // 把明文库备份为 .bak
//        try fm.moveItem(atPath: sourcePath, toPath: bak)
//        do {
//            // 用加密后的临时库替换原库
//            try fm.moveItem(atPath: destTmpPath, toPath: sourcePath)
//            try? fm.removeItem(atPath: bak) // 成功后删除备份
//        } catch {
//            // 失败回滚
//            try? fm.removeItem(atPath: destTmpPath)
//            try? fm.moveItem(atPath: bak, toPath: sourcePath)
//            throw error
//        }
//    }
//}
