//
//  LXDatabaseMigrator.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/12/30.
//

import GRDB

struct LXDatabaseMigrator {
    
    static let databaseTableName = "lx_media_backup" // 表名变量
    
    static func runMigrations(on dbPool: DatabasePool) throws {
        var migrator = GRDB.DatabaseMigrator()
        
        // MARK: - v1: 创建 files 表
        migrator.registerMigration("v1_create_lx_media_backup") { db in
            try db.create(table: LXDatabaseMigrator.databaseTableName) { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("disk_id", .text).notNull()
                t.column("file_path", .text).notNull()
                t.column("file_name", .text).notNull()
                t.column("file_size", .integer).notNull()
                t.column("file_creation_time", .integer).notNull()
                t.column("media_item_type", .integer).notNull().defaults(to: 0)
                t.column("is_deleted", .boolean).notNull().defaults(to: false)
                t.column("from_resource", .integer).notNull().defaults(to: 0) // 新增字段
                t.column("file_asset_identifier", .text).notNull() // 新增字段,存储系统相册asset.localIdentifier
            }
        }
        
        // 创建复合索引 ["file_creation_time", "id"]
        migrator.registerMigration("v1_add_composite_index") { db in
            try db.create(index: "index_file_creation_time_id", on: LXDatabaseMigrator.databaseTableName, columns: ["file_creation_time", "id"])
        }
        
        // MARK: - v2: 添加 duration 字段到 files 表
        migrator.registerMigration("v2_add_duration_to_files") { db in
            try db.alter(table: LXDatabaseMigrator.databaseTableName) { t in
                t.add(column: "duration", .double).notNull().defaults(to: 0.0) // 默认值为 0.0
            }
        }
        
        // MARK: - v3: 添加 file_name 索引
//        migrator.registerMigration("v3_add_index_on_file_name") { db in
//            try db.create(index: "index_file_name", on: "files", columns: ["file_name"])
//        }
                
        try migrator.migrate(dbPool)
    }
}
