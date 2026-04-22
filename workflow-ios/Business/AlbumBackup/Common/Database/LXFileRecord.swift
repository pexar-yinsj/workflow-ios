//
//  LXFileRecord.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/12/30.
//

import GRDB
import Foundation

/// 数据模型，对应 files 表的一行
struct FileRecord {
    var id: Int64?       // autoIncrement
    var diskId: String
    var filePath: String
    var fileName: String
    var fileSize: Int64
    var fileCreationTime: Int64 // 原来的 creationTime 改为 fileCreationTime
    var mediaItemType: Int
    var isDeleted: Bool
    var fromResource: Int // 0: 来自app备份 1: 来自外部磁盘扫描
    var duration: Double // 新增字段，记录视频时长
    var fileAssetIdentifier: String // 新增字段，记录系统原始asset的Identifier
    
    // ✅ 新增：逻辑上的设备唯一标识
    var uniqueDeviceId: String = UIDevice.persistentVendorID
}

// MARK: - 数据库映射
extension FileRecord: FetchableRecord, PersistableRecord {
    static let databaseTableName = LXDatabaseMigrator.mediaTable
    
    enum Columns: String, ColumnExpression {
        case id, disk_id, file_path, file_name, file_size, file_creation_time, media_item_type, is_deleted, from_resource, duration,file_asset_identifier,unique_device_id
    }
    
    init(row: Row) {
        id = row[Columns.id]
        diskId = row[Columns.disk_id]
        filePath = row[Columns.file_path]
        fileName = row[Columns.file_name]
        fileSize = row[Columns.file_size]
        fileCreationTime = row[Columns.file_creation_time] // 从数据库中映射字段
        mediaItemType = row[Columns.media_item_type]
        isDeleted = row[Columns.is_deleted]
        fromResource = row[Columns.from_resource]
        duration = row[Columns.duration] // 新增字段映射
        fileAssetIdentifier = row[Columns.file_asset_identifier]
        uniqueDeviceId     = row[Columns.unique_device_id] ?? UIDevice.persistentVendorID
    }
    
    func encode(to container: inout PersistenceContainer) {
        container[Columns.id] = id
        container[Columns.disk_id] = diskId
        container[Columns.file_path] = filePath
        container[Columns.file_name] = fileName
        container[Columns.file_size] = fileSize
        container[Columns.file_creation_time] = fileCreationTime // 写入数据库字段
        container[Columns.media_item_type] = mediaItemType
        container[Columns.is_deleted] = isDeleted
        container[Columns.from_resource] = fromResource
        container[Columns.duration] = duration // 新增字段写入
        container[Columns.file_asset_identifier] = fileAssetIdentifier // 新增字段写入
        container[Columns.unique_device_id]    = uniqueDeviceId.isEmpty ? UIDevice.persistentVendorID : uniqueDeviceId
    }
}

/// 数据模型，对应 lx_phone_info 表的一行
struct PhoneInfoRecord {
    var id: Int64?                          // 自增主键
    var uniqueDeviceId: String              // 逻辑唯一设备ID（UIDevice.persistentVendorID）
    var deviceType: String                  // 设备类型：iOS / Android / macOS / Windows...
    var deviceModel: String                 // 硬件标识，例如 "iPhone16,1"
    var modelName: String                   // 友好机型名，例如 "iPhone 15 Pro"
    var systemVersion: String               // 系统版本，例如 "iOS 18.1"
    var appVersion: String                  // App 版本号
    var appBuild: String                    // App 构建号
    var storageTotalMB: Int?                 // 总存储容量（MB）
    var createdAt: Int64                    // 创建时间戳（秒）
    var updatedAt: Int64                    // 最近更新时间戳（秒）
}

// MARK: - 数据库映射
extension PhoneInfoRecord: FetchableRecord, PersistableRecord {
    static let databaseTableName = "lx_phone_info"
    
    enum Columns: String, ColumnExpression {
        case id
        case unique_device_id
        case device_type
        case device_model
        case model_name
        case system_version
        case app_version
        case app_build
        case storage_total_mb
        case created_at
        case updated_at
    }
    
    init(row: Row) {
        id = row[Columns.id]
        uniqueDeviceId = row[Columns.unique_device_id]
        deviceType = row[Columns.device_type]
        deviceModel = row[Columns.device_model]
        modelName = row[Columns.model_name]
        systemVersion = row[Columns.system_version]
        appVersion = row[Columns.app_version]
        appBuild = row[Columns.app_build]
        storageTotalMB = row[Columns.storage_total_mb]
        createdAt = row[Columns.created_at]
        updatedAt = row[Columns.updated_at]
    }
    
    func encode(to container: inout PersistenceContainer) {
        container[Columns.id] = id
        container[Columns.unique_device_id] = uniqueDeviceId
        container[Columns.device_type] = deviceType
        container[Columns.device_model] = deviceModel
        container[Columns.model_name] = modelName
        container[Columns.system_version] = systemVersion
        container[Columns.app_version] = appVersion
        container[Columns.app_build] = appBuild
        container[Columns.storage_total_mb] = storageTotalMB
        container[Columns.created_at] = createdAt
        container[Columns.updated_at] = updatedAt
    }
}
