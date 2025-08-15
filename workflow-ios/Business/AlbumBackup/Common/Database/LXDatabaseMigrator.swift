//
//  LXDatabaseMigrator.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/12/30.
//

import GRDB

//struct LXDatabaseMigrator {
//    
//    static let mediaTable = "lx_media_backup" // 表名变量
//    static let phoneTable = "lx_phone_info"
//    
//    static func runMigrations(on dbPool: DatabasePool) throws {
//        var migrator = GRDB.DatabaseMigrator()
//        
//        // MARK: - v1: 创建 files 表
//        migrator.registerMigration("v1_create_lx_media_backup") { db in
//            try db.create(table: LXDatabaseMigrator.mediaTable) { t in
//                t.autoIncrementedPrimaryKey("id")
//                t.column("disk_id", .text).notNull()
//                t.column("file_path", .text).notNull()
//                t.column("file_name", .text).notNull()
//                t.column("file_size", .integer).notNull()
//                t.column("file_creation_time", .integer).notNull()
//                t.column("media_item_type", .integer).notNull().defaults(to: 0)
//                t.column("is_deleted", .boolean).notNull().defaults(to: false)
//                t.column("from_resource", .integer).notNull().defaults(to: 0) // 新增字段
//                t.column("file_asset_identifier", .text).notNull() // 新增字段,存储系统相册asset.localIdentifier
//            }
//        }
//        
//        // 创建复合索引 ["file_creation_time", "id"]
//        migrator.registerMigration("v1_add_composite_index") { db in
//            try db.create(index: "index_file_creation_time_id", on: LXDatabaseMigrator.mediaTable, columns: ["file_creation_time", "id"])
//        }
//        
//        // MARK: - v2: 添加 duration 字段到 files 表
//        migrator.registerMigration("v2_add_duration_to_files") { db in
//            try db.alter(table: LXDatabaseMigrator.mediaTable) { t in
//                t.add(column: "duration", .double).notNull().defaults(to: 0.0) // 默认值为 0.0
//            }
//        }
//        
//        // MARK: - v3: 添加 file_name 索引
////        migrator.registerMigration("v3_add_index_on_file_name") { db in
////            try db.create(index: "index_file_name", on: "files", columns: ["file_name"])
////        }
//                
//        try migrator.migrate(dbPool)
//    }
//}

struct LXDatabaseMigrator {
    static let mediaTable = "lx_media_backup"
    static let phoneTable = "lx_phone_info"
    
    static func runMigrations(on dbPool: DatabasePool) throws {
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
            let deviceModel = Self.hardwareIdentifier()
            let sysVer = UIDevice.current.systemVersion
            let appVer = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
            let appBuild = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
            let storageMB = Self.totalStorageMB()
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
        
        try migrator.migrate(dbPool)
    }
    
    // MARK: - Helpers
    /// 获取硬件标识（如 iPhone16,1）
    private static func hardwareIdentifier() -> String {
        var sysinfo = utsname(); uname(&sysinfo)
        return Mirror(reflecting: sysinfo.machine).children.reduce("") { acc, elem in
            guard let v = elem.value as? Int8, v != 0 else { return acc }
            return acc + String(UnicodeScalar(UInt8(v)))
        }
    }
    
    /// 设备总容量（MB）
    private static func totalStorageMB() -> Int? {
        do {
            let attrs = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
            if let total = (attrs[.systemSize] as? NSNumber)?.int64Value {
                return Int(total / 1024 / 1024)
            }
        } catch { }
        return nil
    }
}
