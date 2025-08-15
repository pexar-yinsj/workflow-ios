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
    func setupDatabase(usbURL: URL) throws {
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
        
        // 备份根目录（与 createOrRetrieveBackupFolderInSSD 逻辑保持一致）
        let rootBackupFolderName = LXPhotoBackupManager.getBackupRootFolderName()
        let rootBackupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName, isDirectory: true)
        if !fm.fileExists(atPath: rootBackupFolderURL.path) {
            try fm.createDirectory(at: rootBackupFolderURL, withIntermediateDirectories: true, attributes: nil)
            print("[LXDatabaseManager] Root backup folder created at \(rootBackupFolderURL)")
        }
        
        // 可选：若你有 configureBackupFolder(...)，可在此调用
        // try? configureBackupFolder(backupFolderURL: rootBackupFolderURL)
        
        // 隐藏数据库目录 .lexar_db/
        let hiddenDBFolderURL = rootBackupFolderURL.appendingPathComponent(".lexar_db", isDirectory: true)
        if !fm.fileExists(atPath: hiddenDBFolderURL.path) {
            try fm.createDirectory(at: hiddenDBFolderURL, withIntermediateDirectories: true, attributes: nil)
            print("[LXDatabaseManager] Hidden DB folder created at \(hiddenDBFolderURL)")
        }
        
        // 数据库文件路径
        return hiddenDBFolderURL.appendingPathComponent("LexarDatabase_external.sqlite", isDirectory: false)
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
