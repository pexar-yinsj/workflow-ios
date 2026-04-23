//
//  LXRestoreRecordDAO.swift
//  workflow-ios
//
//  Created by Comic Zhang on 4/17/26.
//

import Foundation
import GRDB

/// 对 LXRestoreRecord 进行常规增删改查（精简版）
/// 特点：
/// 1. 单个成功 restore 后先放入 pendingRecords
/// 2. 批次结束时通过 flushNow() 强制落库
/// 3. 依赖数据库唯一索引 + INSERT OR IGNORE 防止重复写入
final class LXRestoreRecordDAO {
    
    static let shared = LXRestoreRecordDAO()
    private init() {}
    
    // MARK: - DB
    private var dbQueue: DatabaseQueue? {
        LXDatabaseManager.shared.dbQueue
    }
    
    // MARK: - Pending Insert
    private var pendingRecords = [LXRestoreRecord]()
    private let pendingQueue = DispatchQueue(label: "com.lxrestorerecorddao.pendingQueue", qos: .utility)
    
    // MARK: - CREATE
    
    /// 外部插入单个记录 -> 放入 pendingRecords
    func insertRecord(_ record: LXRestoreRecord, completion: (() -> Void)? = nil) {
        pendingQueue.async {
            self.pendingRecords.append(record)
            completion?()
        }
    }
    
    /// 从 MediaItem 生成 restore 记录并放入 pendingRecords
    func insertRecord(with mediaItem: MediaItem, completion: (() -> Void)? = nil) {
        let record = convertMediaItemToRestoreRecord(mediaItem)
        insertRecord(record, completion: completion)
    }
    
    /// 强制 flush（批次结束时调用）
    func flushNow(completion: (() -> Void)? = nil) {
        pendingQueue.sync {
            self.flushPendingRecords(completion: completion)
        }
    }
    
    private func flushPendingRecords(completion: (() -> Void)?) {
        let toInsert = self.pendingRecords
        self.pendingRecords.removeAll()
        
        guard !toInsert.isEmpty else {
            logDebug("[LXRestoreRecordDAO] flushPendingRecords: no records to process.")
            completion?()
            return
        }
        
        self.processRecords(toInsert: toInsert, completion: completion)
    }
    
    private func processRecords(toInsert: [LXRestoreRecord], completion: (() -> Void)?) {
        do {
            try self.dbQueue.safeWrite { db in
                for record in toInsert {
                    try db.execute(
                        sql: """
                        INSERT OR IGNORE INTO \(LXRestoreRecord.databaseTableName)
                        (disk_id, from_unique_device_id, from_file_asset_identifier, to_unique_device_id, media_item_type, restored_at)
                        VALUES (?, ?, ?, ?, ?, ?)
                        """,
                        arguments: [
                            record.diskId,
                            record.fromUniqueDeviceId,
                            record.fromFileAssetIdentifier,
                            record.toUniqueDeviceId,
                            record.mediaItemType,
                            record.restoredAt
                        ]
                    )
                }
            }
            
            DispatchQueue.main.async {
                logDebug("[LXRestoreRecordDAO] processRecords completed. count: \(toInsert.count)")
                completion?()
            }
        } catch {
            logError("[LXRestoreRecordDAO] processRecords error: \(error)")
        }
    }
    
    // MARK: - READ
    
    /// 获取某个 source device -> target device 已恢复的 source identifiers 集合
    func fetchRestoredSourceIdentifierSet(
        diskId: String,
        fromUniqueDeviceId: String,
        toUniqueDeviceId: String = UIDevice.persistentVendorID
    ) -> Set<String> {
        do {
            let identifiers = try dbQueue.safeRead(defaultValue: []) { db in
                try String.fetchAll(
                    db,
                    sql: """
                    SELECT from_file_asset_identifier
                    FROM \(LXRestoreRecord.databaseTableName)
                    WHERE disk_id = ?
                      AND from_unique_device_id = ?
                      AND to_unique_device_id = ?
                    """,
                    arguments: [diskId, fromUniqueDeviceId, toUniqueDeviceId]
                )
            }
            return Set(identifiers)
        } catch {
            logError("[LXRestoreRecordDAO] fetchRestoredSourceIdentifierSet error: \(error)")
            return []
        }
    }
    
    /// 获取某个 source device -> target device 已恢复的 source identifiers 列表
    func fetchRestoredSourceIdentifiers(
        diskId: String,
        fromUniqueDeviceId: String,
        toUniqueDeviceId: String = UIDevice.persistentVendorID
    ) -> [String] {
        do {
            return try dbQueue.safeRead(defaultValue: []) { db in
                try String.fetchAll(
                    db,
                    sql: """
                    SELECT from_file_asset_identifier
                    FROM \(LXRestoreRecord.databaseTableName)
                    WHERE disk_id = ?
                      AND from_unique_device_id = ?
                      AND to_unique_device_id = ?
                    """,
                    arguments: [diskId, fromUniqueDeviceId, toUniqueDeviceId]
                )
            }
        } catch {
            logError("[LXRestoreRecordDAO] fetchRestoredSourceIdentifiers error: \(error)")
            return []
        }
    }
    
    /// 判断某条记录是否已 restore
    func exists(
        diskId: String,
        fromUniqueDeviceId: String,
        fromFileAssetIdentifier: String,
        toUniqueDeviceId: String = UIDevice.persistentVendorID
    ) -> Bool {
        do {
            return try dbQueue.safeRead(defaultValue: false) { db in
                let count = try Int.fetchOne(
                    db,
                    sql: """
                    SELECT COUNT(*)
                    FROM \(LXRestoreRecord.databaseTableName)
                    WHERE disk_id = ?
                      AND from_unique_device_id = ?
                      AND from_file_asset_identifier = ?
                      AND to_unique_device_id = ?
                    """,
                    arguments: [diskId, fromUniqueDeviceId, fromFileAssetIdentifier, toUniqueDeviceId]
                ) ?? 0
                return count > 0
            }
        } catch {
            logError("[LXRestoreRecordDAO] exists error: \(error)")
            return false
        }
    }
    
    /// 获取当前目标设备下、指定磁盘中的所有 restore 记录映射
    /// 返回结构： [fromUniqueDeviceId: Set<fromFileAssetIdentifier>]
    func fetchRestoredIdentifierMap(
        diskId: String,
        toUniqueDeviceId: String = UIDevice.persistentVendorID
    ) -> [String: Set<String>] {
        do {
            return try dbQueue.safeRead(defaultValue: [:]) { db in
                let rows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT from_unique_device_id, from_file_asset_identifier
                    FROM \(LXRestoreRecord.databaseTableName)
                    WHERE disk_id = ?
                      AND to_unique_device_id = ?
                    """,
                    arguments: [diskId, toUniqueDeviceId]
                )
                
                var result: [String: Set<String>] = [:]
                
                for row in rows {
                    let fromUniqueDeviceId: String = row["from_unique_device_id"]
                    let fromFileAssetIdentifier: String = row["from_file_asset_identifier"]
                    
                    result[fromUniqueDeviceId, default: []].insert(fromFileAssetIdentifier)
                }
                
                return result
            }
        } catch {
            logError("[LXRestoreRecordDAO] fetchRestoredIdentifierMap error: \(error)")
            return [:]
        }
    }
}

extension LXRestoreRecordDAO {
    
    /// 将 MediaItem 转为 LXRestoreRecord
    func convertMediaItemToRestoreRecord(_ mediaItem: MediaItem) -> LXRestoreRecord {
        let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() ?? "unknown"
        
        return LXRestoreRecord(
            id: nil,
            diskId: diskId,
            fromUniqueDeviceId: mediaItem.uniqueDeviceId,
            fromFileAssetIdentifier: mediaItem.fileAssetIdentifier,
            toUniqueDeviceId: UIDevice.persistentVendorID,
            mediaItemType: mediaItem.mediaItemType?.intValue ?? 0,
            restoredAt: Int64(Date().timeIntervalSince1970)
        )
    }
}
