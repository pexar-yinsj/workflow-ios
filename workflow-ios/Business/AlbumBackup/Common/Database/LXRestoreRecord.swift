//
//  LXRestoreRecord.swift
//  workflow-ios
//
//  Created by Comic Zhang on 4/17/26.
//

import Foundation
import GRDB

/// 数据模型，对应 restore records 表的一行
struct LXRestoreRecord {
    var id: Int64?                 // autoIncrement
    var diskId: String
    var fromUniqueDeviceId: String
    var fromFileAssetIdentifier: String
    var toUniqueDeviceId: String
    var mediaItemType: Int
    var restoredAt: Int64
}

// MARK: - 数据库映射
extension LXRestoreRecord: FetchableRecord, PersistableRecord {
    static let databaseTableName = LXDatabaseMigrator.restoreTable
    
    enum Columns: String, ColumnExpression {
        case id
        case disk_id
        case from_unique_device_id
        case from_file_asset_identifier
        case to_unique_device_id
        case media_item_type
        case restored_at
    }
    
    init(row: Row) {
        id = row[Columns.id]
        diskId = row[Columns.disk_id]
        fromUniqueDeviceId = row[Columns.from_unique_device_id]
        fromFileAssetIdentifier = row[Columns.from_file_asset_identifier]
        toUniqueDeviceId = row[Columns.to_unique_device_id]
        mediaItemType = row[Columns.media_item_type]
        restoredAt = row[Columns.restored_at]
    }
    
    func encode(to container: inout PersistenceContainer) {
        container[Columns.id] = id
        container[Columns.disk_id] = diskId
        container[Columns.from_unique_device_id] = fromUniqueDeviceId
        container[Columns.from_file_asset_identifier] = fromFileAssetIdentifier
        container[Columns.to_unique_device_id] = toUniqueDeviceId
        container[Columns.media_item_type] = mediaItemType
        container[Columns.restored_at] = restoredAt
    }
}
