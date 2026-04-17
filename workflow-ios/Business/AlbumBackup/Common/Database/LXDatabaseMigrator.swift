//
//  LXDatabaseMigrator.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/12/30.
//

import GRDB

struct LXDatabaseMigrator {
    static let mediaTable = "lx_media_backup"
    static let phoneTable = "lx_phone_info"
    static let restoreTable = "lx_media_restore_record"
    
    static func runMigrations(on dbWriter: DatabaseWriter) throws {
        var migrator = GRDB.DatabaseMigrator()
        
        // MARK: - v1: 创建备份表
        migrator.registerMigration("v1_create_lx_media_backup") { db in
            try db.create(table: mediaTable) { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("disk_id", .text).notNull()
                t.column("file_path", .text).notNull()
                t.column("file_name", .text).notNull()
                t.column("file_size", .integer).notNull()
                t.column("file_creation_time", .integer).notNull()
                t.column("media_item_type", .integer).notNull().defaults(to: 0)
                t.column("is_deleted", .boolean).notNull().defaults(to: false)
                t.column("from_resource", .integer).notNull().defaults(to: 0)
                t.column("file_asset_identifier", .text).notNull()
            }
        }
        
        // MARK: - v1_add: 复合索引
        migrator.registerMigration("v1_add_composite_index") { db in
            try db.create(index: "index_file_creation_time_id",
                          on: mediaTable,
                          columns: ["file_creation_time", "id"])
        }
        
        // MARK: - v2: 添加 duration
        migrator.registerMigration("v2_add_duration_to_files") { db in
            try db.alter(table: mediaTable) { t in
                t.add(column: "duration", .double).notNull().defaults(to: 0.0)
            }
        }
        
        // MARK: - v3: 给备份表新增 unique_device_id，并为历史数据回填
        migrator.registerMigration("v3_add_unique_device_id_to_media_backup") { db in
            try db.alter(table: mediaTable) { t in
                t.add(column: "unique_device_id", .text).notNull().defaults(to: "")
            }
            try db.create(index: "index_media_unique_device_id",
                          on: mediaTable,
                          columns: ["unique_device_id"])
            
            // 使用我们实现的持久ID回填空值
            let uid = UIDevice.persistentVendorID
            try db.execute(
                sql: "UPDATE \(mediaTable) SET unique_device_id = ? WHERE unique_device_id = ''",
                arguments: [uid]
            )
        }
        
        // MARK: - v4: 创建 lx_phone_info 并种子当前设备
        migrator.registerMigration("v4_create_lx_phone_info_and_seed") { db in
            try db.create(table: phoneTable) { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("unique_device_id", .text).notNull().unique()
                t.column("device_type", .text).notNull().defaults(to: "iOS")
                t.column("device_model", .text).notNull()     // 硬件标识: iPhone16,1
                t.column("model_name", .text).notNull()       // 友好名: iPhone 15 Pro
                t.column("system_version", .text).notNull()
                t.column("app_version", .text).notNull()
                t.column("app_build", .text).notNull()
                t.column("storage_total_mb", .integer)        // 可为 NULL
                t.column("created_at", .integer).notNull().defaults(to: 0)
                t.column("updated_at", .integer).notNull().defaults(to: 0)
            }
            try db.create(index: "index_phone_unique_device_id",
                          on: phoneTable,
                          columns: ["unique_device_id"])
            
            // ====== 种子：插入当前设备一条（若不存在）======
            let uid  = UIDevice.persistentVendorID
            let modelName = UIDevice.current.modelName
            let deviceModel = UIDevice.hardwareIdentifier()
            let sysVer = UIDevice.current.systemVersion
            let appVer = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
            let appBuild = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
            let storageMB = UIDevice.totalStorageMB()
            let now = Int(Date().timeIntervalSince1970)
            
            let exists = try Bool.fetchOne(
                db,
                sql: "SELECT EXISTS(SELECT 1 FROM \(phoneTable) WHERE unique_device_id = ?)",
                arguments: [uid]
            ) ?? false
            
            if !exists {
                try db.execute(
                    sql: """
                        INSERT INTO \(phoneTable)
                        (unique_device_id, device_type, device_model, model_name, system_version,
                         app_version, app_build, storage_total_mb, created_at, updated_at)
                        VALUES (?, 'iOS', ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                    arguments: [uid, deviceModel, modelName, sysVer, appVer, appBuild, storageMB ?? NSNull(), now, now]
                )
            } else {
                // 可选：存在则更新动态字段
                try db.execute(
                    sql: """
                        UPDATE \(phoneTable)
                        SET device_model = ?, model_name = ?, system_version = ?,
                            app_version = ?, app_build = ?, storage_total_mb = ?, updated_at = ?
                        WHERE unique_device_id = ?
                        """,
                    arguments: [deviceModel, modelName, sysVer, appVer, appBuild, storageMB ?? NSNull(), now, uid]
                )
            }
        }
        
        // v5：导入去重的唯一索引（仅此一条，先不加其他索引）
        migrator.registerMigration("v5_unique_index_media_uid_asset_disk") { db in
            try db.create(
                index: "idx_media_uid_asset_disk",
                on: mediaTable,
                columns: ["unique_device_id", "file_asset_identifier", "disk_id"],
                unique: true,
                ifNotExists: true
            )
        }
        
        // MARK: - v6：创建 restore record 表
        migrator.registerMigration("v6_create_lx_media_restore_record") { db in
            try db.create(table: restoreTable) { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("disk_id", .text).notNull()
                t.column("from_unique_device_id", .text).notNull()
                t.column("from_file_asset_identifier", .text).notNull()
                t.column("to_unique_device_id", .text).notNull()
                t.column("media_item_type", .integer).notNull().defaults(to: 0)
                t.column("restored_at", .integer).notNull().defaults(to: 0)
            }
            
            // 唯一索引：用于防止重复 restore
            try db.create(
                index: "idx_restore_disk_fromuid_asset_touid",
                on: restoreTable,
                columns: ["disk_id", "from_unique_device_id", "from_file_asset_identifier", "to_unique_device_id"],
                unique: true,
                ifNotExists: true
            )
            
            // 查询优化索引（按目标设备）
            try db.create(
                index: "idx_restore_to_unique_device_id",
                on: restoreTable,
                columns: ["to_unique_device_id"],
                ifNotExists: true
            )
        }
        
        try migrator.migrate(dbWriter)
    }
}
