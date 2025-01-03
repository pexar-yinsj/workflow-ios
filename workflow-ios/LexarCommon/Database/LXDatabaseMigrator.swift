//
//  LXDatabaseMigrator.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/12/30.
//

import GRDB

struct LXDatabaseMigrator {
    
    static func runMigrations(on dbPool: DatabasePool) throws {
        var migrator = GRDB.DatabaseMigrator()
        
        // MARK: - v1: 创建 files 表
        migrator.registerMigration("v1_create_files") { db in
            try db.create(table: "files") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("disk_id", .text).notNull()
                t.column("file_path", .text).notNull()
                t.column("file_name", .text).notNull()
                t.column("file_size", .integer).notNull()
                t.column("file_creation_time", .integer).notNull()
                t.column("media_item_type", .integer).notNull().defaults(to: 0)
                t.column("is_deleted", .boolean).notNull().defaults(to: false)
                
                // 其他字段...
            }
        }
        
        // 如果将来要添加新字段或新表，可再加 registerMigration("v2_...")
        // ...
        
        try migrator.migrate(dbPool)
    }
}
