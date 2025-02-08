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
}

// MARK: - 数据库映射
extension FileRecord: FetchableRecord, PersistableRecord {
    static let databaseTableName = "lx_media_backup"
    
    enum Columns: String, ColumnExpression {
        case id, disk_id, file_path, file_name, file_size, file_creation_time, media_item_type, is_deleted, from_resource, duration,file_asset_identifier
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
    }
}
