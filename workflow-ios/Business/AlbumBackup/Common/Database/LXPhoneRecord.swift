//
//  LXPhoneRecord.swift
//  workflow-ios
//
//  Created by Comic Zhang on 3/23/26.
//

import Foundation
import GRDB

/// 数据模型，对应 lx_phone_info 表的一行
struct LXPhoneRecord {
    var id: Int64?
    var uniqueDeviceId: String              // UIDevice.persistentVendorID
    var deviceType: String                  // iOS / Android / macOS...
    var deviceModel: String                 // 例如 iPhone16,1
    var modelName: String                   // 例如 iPhone 15 Pro
    var systemVersion: String               // 例如 18.1
    var appVersion: String                  // App 版本号
    var appBuild: String                    // Build 号
    var storageTotalMB: Int?                // 总容量 MB
    var createdAt: Int64
    var updatedAt: Int64
}

// MARK: - GRDB Mapping
extension LXPhoneRecord: FetchableRecord, PersistableRecord {
    static let databaseTableName = LXDatabaseMigrator.phoneTable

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

// 判断是不是当前本机
extension LXPhoneRecord {
    var isCurrentDevice: Bool {
        uniqueDeviceId == UIDevice.persistentVendorID
    }
    
    var displayTitle: String {
        isCurrentDevice ? modelName + " (" + "app_album_this_device".lx_localized() + ")" : modelName
    }
}
