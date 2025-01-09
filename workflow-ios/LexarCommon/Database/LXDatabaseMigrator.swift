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
                t.column("from_resource", .integer).notNull().defaults(to: 0) // 新增字段
            }
        }
        
//        // 如果将来要添加新字段或新表，可再加 registerMigration("v2_...")
//        migrator.registerMigration("v2_add_from_resource_to_files") { db in
//            try db.alter(table: "files") { t in
//                t.add(column: "from_resource", .integer).notNull().defaults(to: 0)
//            }
//        }
        
        // 创建复合索引 ["file_creation_time", "id"]
        migrator.registerMigration("v1_add_composite_index") { db in
            try db.create(index: "index_file_creation_time_id", on: "files", columns: ["file_creation_time", "id"])
        }
        
        try migrator.migrate(dbPool)
    }
}
