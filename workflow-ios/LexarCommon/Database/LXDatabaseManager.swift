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
    
    private(set) var dbPool: DatabasePool!
    
    private init() {}
    
    /// 数据库初始化
    /// - Parameter dbPath: 数据库文件路径
    func setupDatabase(dbPath: String? = nil) throws {
        var config = Configuration()
        config.prepareDatabase { db in
            // 启用 SQL TRACE，打印 SQL 语句
            db.trace { print("[SQL TRACE] \($0)") }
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
        dbPool = try DatabasePool(path: databasePath, configuration: config)
        
        // 执行迁移
        try LXDatabaseMigrator.runMigrations(on: dbPool)
        
        print("Database setup successfully at: \(databasePath)")
    }
    
    /// 获取默认的数据库文件路径
    private func getDatabasePath() throws -> String {
        let fileManager = FileManager.default
        let documentsURL = try fileManager.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return documentsURL.appendingPathComponent("LexarDatabase.sqlite").path
    }
}
