//
//  LXFileDAO.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/12/30.
//

import GRDB
import Foundation

/// 对 FileRecord 进行常规增删改查
final class LXFileDAO {
    
    static let shared = LXFileDAO()
    private init() {}
    
    /// 获取 DatabasePool
    private var dbPool: DatabasePool {
        return LXDatabaseManager.shared.dbPool
    }
    
    // 用来批量插入
    private var pendingRecords = [FileRecord]()
    private var currentBatchSize = 5 // 初始批量大小
    private let maxBatchSize = 50 // 最大批量大小
    private let pendingQueue = DispatchQueue(label: "com.lxfiledao.pendingQueue", qos: .utility)
    
    private var bulkInsertQueue = DispatchQueue(label: "com.lxfiledao.bulkInsertQueue", qos: .background)
    
    /// 外部插入单个记录 -> 放入pendingRecords -> 达到threshold就flush
    func insertRecord(_ record: FileRecord, completion: (() -> Void)? = nil) {
        pendingQueue.async {
            self.pendingRecords.append(record)
            if self.pendingRecords.count >= self.currentBatchSize {
                self.flushPendingRecords(completion: completion)
                self.adjustBatchSize() // 动态调整批量大小
            }
        }
    }
    
    // 强制flush(有时想在离开页面前，手动写库)
    func flushNow(completion: (() -> Void)? = nil) {
        pendingQueue.async {
            self.flushPendingRecords(completion: completion)
        }
    }
    
    private func flushPendingRecords(completion: (() -> Void)?) {
        let toInsert = self.pendingRecords
        self.pendingRecords.removeAll()
        
        guard !toInsert.isEmpty else {
            print("[flushPendingRecords] No records to process.")
            completion?()
            return
        }

        self.processRecords(toInsert: toInsert, completion: completion)
    }
    
    private func processRecords(toInsert: [FileRecord], completion: (() -> Void)?) {
        DispatchQueue.global(qos: .utility).async {
            do {
                try self.dbPool.write { db in
                    let fileNames = toInsert.map { $0.fileName }
                    let existingRecords = try FileRecord
                        .filter(fileNames.contains(Column("file_name")))
                        .filter(Column("disk_id") == toInsert.first?.diskId)
                        .fetchAll(db)
                    
                    let existingRecordsDict = Dictionary(uniqueKeysWithValues: existingRecords.map { ($0.fileName, $0) })
                    
                    var recordsToUpdate: [Int64] = []
                    var recordsToInsert: [FileRecord] = []
                    
                    for record in toInsert {
                        if let existing = existingRecordsDict[record.fileName] {
                            if existing.isDeleted {
                                recordsToUpdate.append(existing.id ?? 0)
                            }
                        } else {
                            recordsToInsert.append(record)
                        }
                    }
                    
                    if !recordsToUpdate.isEmpty {
                        try FileRecord
                            .filter(recordsToUpdate.contains(Column("id")))
                            .updateAll(db, Column("is_deleted").set(to: false))
                        print("[processRecords] Updated \(recordsToUpdate.count) records.")
                    }
                    
                    if !recordsToInsert.isEmpty {
                        for var record in recordsToInsert {
                            try record.insert(db)
                        }
                        print("[processRecords] Inserted \(recordsToInsert.count) new records.")
                    }
                }
                
                DispatchQueue.main.async {
                    print("[processRecords] Batch processing completed.")
                    completion?()
                }
            } catch {
                print("[processRecords] Batch processing error: \(error)")
            }
        }
    }
    
    // 外部磁盘的扫描，统计和同步未在数据库中记录的文件
    private func processRecords_ExternalScan(toInsert: [FileRecord], completion: (() -> Void)?) {
        DispatchQueue.global(qos: .utility).async {
            do {
                try self.dbPool.write { db in
                    var recordsToInsert: [FileRecord] = []
                    var recordsToUpdate: [Int64] = []

                    for record in toInsert {
                        let baseFileName = record.fileName.deletingPathExtension
                        
                        // Step 1: 查找是否有来自 app 备份的记录
                        let appBackupExists = try FileRecord
                            .filter(Column("file_name") == baseFileName)
                            .filter(Column("disk_id") == record.diskId)
                            .filter(Column("from_resource") == 0)
                            .fetchOne(db) != nil
                        
                        if appBackupExists {
                            // 如果有来自 App 备份的记录，则跳过此记录
                            continue
                        }
                        
                        // Step 2: 检查是否已有同名（带后缀名）且同路径的外部磁盘记录
                        let externalRecordExists = try FileRecord
                            .filter(Column("file_name") == record.fileName)
                            .filter(Column("file_path") == record.filePath) // 增加路径检查
                            .filter(Column("disk_id") == record.diskId)
                            .filter(Column("from_resource") == 1)
                            .fetchOne(db)
                        
                        if let existingRecord = externalRecordExists {
                            // 如果存在记录并且是已删除，则更新 is_deleted
                            if existingRecord.isDeleted {
                                recordsToUpdate.append(existingRecord.id ?? 0)
                            }
                            // 如果记录未删除，无需再插入
                            continue
                        } else {
                            // 不存在记录，添加到插入列表
                            recordsToInsert.append(record)
                        }
                    }

                    // Step 3: 批量更新已删除的记录
//                    if !recordsToUpdate.isEmpty {
//                        try FileRecord
//                            .filter(recordsToUpdate.contains(Column("id")))
//                            .updateAll(db, Column("is_deleted").set(to: false))
//                        print("[processRecords_V2] Updated \(recordsToUpdate.count) records.")
//                    }

                    // Step 4: 批量插入新的记录
                    if !recordsToInsert.isEmpty {
                        for var record in recordsToInsert {
                            try record.insert(db)
                        }
                        print("[processRecords_V2] Inserted \(recordsToInsert.count) new records.")
                    }
                }

                DispatchQueue.main.async {
                    print("[processRecords_V2] Batch processing completed.")
                    completion?()
                }
            } catch {
                print("[processRecords_V2] Batch processing error: \(error)")
            }
        }
    }
    
    /// 批量插入记录，并在后台低优先级执行
    /// - Parameters:
    ///   - records: 待插入的 FileRecord 数组
    ///   - completion: 插入完成后的回调
    func bulkInsertRecords(_ records: [FileRecord], completion: (() -> Void)? = nil) {
        bulkInsertQueue.async {
            guard !records.isEmpty else {
                print("[bulkInsertRecords] No records to process.")
                DispatchQueue.main.async { completion?() }
                return
            }

            self.processRecords_ExternalScan(toInsert: records) {
                print("[bulkInsertRecords] Bulk insert completed. Total: \(records.count)")
                completion?()
            }
        }
    }
    
    // MARK: - CREATE
    func insert(records: [FileRecord]) throws {
        try dbPool.write { db in
            for var record in records {
                try record.insert(db)
            }
        }
    }
    
    // MARK: - READ
    /// 分页获取未删除记录
    func fetchPage(diskId: String, offset: Int, limit: Int, ascending: Bool = false) throws -> [FileRecord] {
        try dbPool.read { db in
            let order = ascending ? Column("file_creation_time").asc : Column("file_creation_time").desc
            return try FileRecord
                .order(order)
                .filter(Column("disk_id") == diskId && Column("is_deleted") == false)
                .limit(limit, offset: offset)
                .fetchAll(db)
        }
    }
    
    /// 获取指定磁盘下所有未删除记录的 ID
    func fetchAllIDs(diskId: String) throws -> [Int64] {
        try dbPool.read { db in
            // 查询所有符合条件的记录的 ID 列表
            try FileRecord
                .filter(FileRecord.Columns.disk_id == diskId)
                .filter(FileRecord.Columns.is_deleted == false)
                .select(FileRecord.Columns.id)
                .asRequest(of: Int64.self)
                .fetchAll(db)
            
        }
    }
    
    func fetchAllRecords(diskId: String) throws -> (maxID: Int64?, records: [FileRecord]) {
        try dbPool.read { db in
            // 查询所有符合条件的记录
            let records = try FileRecord
                .filter(FileRecord.Columns.disk_id == diskId)
                .filter(FileRecord.Columns.is_deleted == false)
                .order(FileRecord.Columns.file_creation_time.desc) // 按 fileCreationTime 倒序
                .fetchAll(db)
            
            // 获取最大 ID
            let maxID = records.max(by: { $0.id ?? 0 < $1.id ?? 0 })?.id
            
            return (maxID: maxID, records: records)
        }
    }
    
    func fetchRecords(after maxId: Int64?, diskId: String) throws -> (maxID: Int64?, records: [FileRecord]) {
        if let maxId = maxId {
            // 查询比指定 maxId 更大的记录
            return try dbPool.read { db in
                let query = FileRecord
                    .filter(FileRecord.Columns.disk_id == diskId) // 确保是同一个磁盘
                    .filter(FileRecord.Columns.is_deleted == false) // 排除已删除的记录
                    .filter(FileRecord.Columns.id > maxId) // 比 maxId 更大的记录
                    .order(FileRecord.Columns.file_creation_time.desc) // 按创建时间倒序排列
                
                let records = try query.fetchAll(db)
                let newMaxID = records.max(by: { $0.id ?? 0 < $1.id ?? 0 })?.id
                          
                // 如果 newMaxID 为 nil 或 0，返回之前的 maxId
                return (newMaxID ?? maxId, records)
            }
        } else {
            // 如果 maxId 为 nil，直接返回所有记录
            return try fetchAllRecords(diskId: diskId)
        }
    }
    
    // Mark: -- 分页
    func fetchInitialPage(diskId: String, pageSize: Int) throws -> (maxID: Int64?, lastCreationTime: Int64?, beginId: Int64?, hasPrevious: Bool, records: [FileRecord]) {
        try dbPool.read { db in
            // 查询全局最大 ID 和记录总数
            let globalMaxIDAndCount = try Row.fetchOne(
                db,
                sql: """
                SELECT MAX(id) AS maxId, COUNT(*) AS totalCount
                FROM lx_media_backup
                WHERE disk_id = ? AND is_deleted = ?
                """,
                arguments: [diskId, false]
            )
            
            // 提取 maxID 和 totalCount
            guard let maxID = globalMaxIDAndCount?["maxId"] as? Int64,
                  let totalCount = globalMaxIDAndCount?["totalCount"] as? Int else {
                return (nil, nil, nil, false, [])
            }
            
            // 按 file_creation_time DESC, id DESC 拉取第一页
            let initialRecords = try FileRecord
                .filter(FileRecord.Columns.disk_id == diskId)
                .filter(FileRecord.Columns.is_deleted == false)
                .order(FileRecord.Columns.file_creation_time.desc, FileRecord.Columns.id.desc)
                .limit(pageSize)
                .fetchAll(db)
            
            // 获取分页标识
            let beginId = initialRecords.last?.id
            let lastCreationTime = initialRecords.last?.fileCreationTime
            
            // 判断是否还有向前分页的数据
            let hasPrevious = totalCount > pageSize
            
            return (maxID, lastCreationTime, beginId, hasPrevious, initialRecords)
        }
    }
    
    // 分页拉取，向前拉并排序
    func loadPreviousPage(diskId: String, lastCreationTime: Int64, lastId: Int64, pageSize: Int) throws -> (newLastCreationTime: Int64?, newBeginId: Int64?, records: [FileRecord]) {
        try dbPool.read { db in
            // 按照 file_creation_time 和 id 分页查询
            let records = try FileRecord
                .filter(FileRecord.Columns.disk_id == diskId)
                .filter(FileRecord.Columns.is_deleted == false)
                .filter(
                    FileRecord.Columns.file_creation_time < lastCreationTime ||
                    (FileRecord.Columns.file_creation_time == lastCreationTime && FileRecord.Columns.id < lastId)
                )
                .order(FileRecord.Columns.file_creation_time.desc, FileRecord.Columns.id.desc)
                .limit(pageSize)
                .fetchAll(db)
            
            // 获取新的分页标识
            let newLastCreationTime = records.last?.fileCreationTime
            let newBeginId = records.last?.id
            
            return (newLastCreationTime, newBeginId, records)
        }
    }

    func fetchPagedRecords(diskId: String, maxId: Int64?, pageSize: Int) throws -> (maxID: Int64?, beginId: Int64?, records: [FileRecord]) {
        try dbPool.read { db in
            var query = FileRecord
                .filter(FileRecord.Columns.disk_id == diskId)
                .filter(FileRecord.Columns.is_deleted == false)
                .order(FileRecord.Columns.file_creation_time.desc)
                .limit(pageSize)
            
            if let maxId = maxId {
                query = query.filter(FileRecord.Columns.id <= maxId)
            }
            
            let records = try query.fetchAll(db)
            let beginId = records.last?.id
            return (maxID: maxId, beginId: beginId, records: records)
        }
    }
    
    
    /// 根据主键 id 获取
    func fetchByID(_ id: Int64) throws -> FileRecord? {
        try dbPool.read { db in
            try FileRecord.fetchOne(db, key: id)
        }
    }
    
    // MARK: - UPDATE
    func update(record: FileRecord) throws {
        try dbPool.write { db in
            try record.update(db)
        }
    }
    
    /// 软删除单条或多条记录
    func softDelete(recordIDs: [Int64]) throws {
        guard !recordIDs.isEmpty else { return } // 空数组直接返回
        try dbPool.write { db in
            // 根据传入的 ID 数量处理单条或批量更新
            if recordIDs.count == 1 {
                // 单条记录更新
                try FileRecord
                    .filter(Column("id") == recordIDs.first!)
                    .updateAll(db, Column("is_deleted").set(to: true))
            } else {
                // 批量记录更新
                try FileRecord
                    .filter(recordIDs.contains(Column("id")))
                    .updateAll(db, Column("is_deleted").set(to: true))
            }
        }
    }
    
    // 查找出所有满足已经备份的文件名
    func fetchAllAssetIdentifiersFromDatabase(diskId: String) throws -> [String] {
        try dbPool.read { db in
            try String.fetchAll(
                db,
                sql: """
                SELECT file_asset_identifier FROM lx_media_backup WHERE disk_id = ? AND is_deleted = ? AND from_resource = 0
                """,
                arguments: [diskId, false]
            )
        }
    }
    
    // 删除文件的同时，称除数据库记录，软删除
    func softDeleteByFilename(filenames: [String], diskId: String) throws {
        guard !filenames.isEmpty else { return }
        
        try dbPool.write { db in
            try FileRecord
                .filter(filenames.contains(Column("file_name")) && Column("disk_id") == diskId)
                .updateAll(db, Column("is_deleted").set(to: true))
        }
    }
    
    // 删除文件的同时，称除数据库记录，软删除
    func softDeleteByFileRecords(fileRecords: [FileRecord]) throws {
        guard !fileRecords.isEmpty else {
            print("[softDeleteByFileRecords] No file records provided. Nothing to delete.")
            return
        }
        
        let startTime = CFAbsoluteTimeGetCurrent() // 记录开始时间
        
        try dbPool.write { db in
            for fileRecord in fileRecords {
                do {
                    try db.execute(
                        sql: """
                        UPDATE lx_media_backup
                        SET is_deleted = 1
                        WHERE file_name = ? AND disk_id = ? AND from_resource = ?
                        """,
                        arguments: [fileRecord.fileName, fileRecord.diskId, fileRecord.fromResource]
                    )
                    print("[softDeleteByFileRecords] Successfully updated record for fileName: \(fileRecord.fileName), diskId: \(fileRecord.diskId), fromResource: \(fileRecord.fromResource)")
                } catch {
                    print("[softDeleteByFileRecords] Failed to update record for fileName: \(fileRecord.fileName), diskId: \(fileRecord.diskId), fromResource: \(fileRecord.fromResource). Error: \(error)")
                    throw error
                }
            }
        }
        
        let endTime = CFAbsoluteTimeGetCurrent() // 记录结束时间
        let duration = endTime - startTime // 计算耗时
        print("[softDeleteByFileRecords] Time taken: \(duration) seconds")
    }
    
    // MARK: - HARD DELETE
    /// 真正物理删除数据库记录
    func deleteByFileRecords(fileRecords: [FileRecord]) throws {
        guard !fileRecords.isEmpty else {
            print("[deleteByFileRecords] No file records provided. Nothing to delete.")
            return
        }
        
        let startTime = CFAbsoluteTimeGetCurrent() // 记录开始时间
        
        try dbPool.write { db in
            for fileRecord in fileRecords {
                do {
                    // 执行删除操作，而不是更新为软删除
                    try db.execute(
                        sql: """
                        DELETE FROM lx_media_backup
                        WHERE file_name = ? AND disk_id = ? AND from_resource = ?
                        """,
                        arguments: [fileRecord.fileName, fileRecord.diskId, fileRecord.fromResource]
                    )
                    print("[deleteByFileRecords] Successfully deleted record for fileName: \(fileRecord.fileName), diskId: \(fileRecord.diskId), fromResource: \(fileRecord.fromResource)")
                } catch {
                    print("[deleteByFileRecords] Failed to delete record for fileName: \(fileRecord.fileName), diskId: \(fileRecord.diskId), fromResource: \(fileRecord.fromResource). Error: \(error)")
                    throw error
                }
            }
        }
        
        let endTime = CFAbsoluteTimeGetCurrent() // 记录结束时间
        let duration = endTime - startTime // 计算耗时
        print("[deleteByFileRecords] Time taken for deletion: \(duration) seconds")
    }
    
    
    // MARK: - DELETE
    /// 真正物理删除
    func deleteByID(_ id: Int64) throws {
        try dbPool.write { db in
            try FileRecord.deleteOne(db, key: id)
        }
    }
    
    /// 批量删除指定 ID 的文件记录（物理删除）
    /// - Parameter ids: 需要删除的 `FileRecord` ID 数组
    func deleteRecordsByIDs(_ ids: [Int64]) throws {
        guard !ids.isEmpty else {
            print("[deleteRecordsByIDs] No IDs provided. Nothing to delete.")
            return
        }
        
        try dbPool.write { db in
            try FileRecord
                .filter(ids.contains(Column("id")))
                .deleteAll(db)
        }
        
        print("[deleteRecordsByIDs] Successfully deleted \(ids.count) records.")
    }
    
    /// 删除指定磁盘下所有文件(物理删除)
    func deleteAll(diskId: String) throws {
        try dbPool.write { db in
            try FileRecord
                .filter(Column("disk_id") == diskId)
                .deleteAll(db)
        }
    }
    
    
    // 动态调整批量大小
    private func adjustBatchSize() {
        if currentBatchSize < maxBatchSize {
            if currentBatchSize < 10 {
                // 第一次调整增加 5
                currentBatchSize += 5
            } else {
                // 之后每次增加 10
                currentBatchSize += 10
            }
            
            // 确保不超过最大批量
            if currentBatchSize > maxBatchSize {
                currentBatchSize = maxBatchSize
            }
        }
    }}


extension LXFileDAO {
    /// 插入一个 MediaItem 到数据库（内部会转换成 FileRecord 并批量插入）
    func insertRecord(
        with mediaItem: MediaItem,
        completion: (() -> Void)? = nil
    ) {
        // 1. 先把 MediaItem 转成 FileRecord
        let fileRecord = convertMediaItemToFileRecord(mediaItem)
        
        // 2. 调用现有的 insertRecord(FileRecord) 批量插入逻辑
        insertRecord(fileRecord, completion: completion)
    }
    
    /// 将 MediaItem 转为 FileRecord
    func convertMediaItemToFileRecord(_ mediaItem: MediaItem) -> FileRecord {
        let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() ?? "unknown"

        // 根据媒体类型计算完整路径
        let fullPath: String?
        switch mediaItem.mediaItemType {
        case .MediaItem_image:
            fullPath = mediaItem.imgUrl?.path
        case .MediaItem_video:
            fullPath = mediaItem.videoUrl?.path
        case .MediaItem_livephoto:
            fullPath = mediaItem.imgUrl?.path
        default:
            fullPath = nil
        }

        // 计算 filePath 和 fileName
        let filePath = fullPath.flatMap { URL(fileURLWithPath: $0).deletingLastPathComponent().path } ?? ""
        var fileName = mediaItem.getFileName()
        
        if mediaItem.mediaItemType == .MediaItem_livephoto {
             let fileNameWithoutExtension = (fileName as NSString).deletingPathExtension
             fileName = "\(fileNameWithoutExtension).livephoto" // 统一改为 `.livephoto`
         }

        // 创建 FileRecord
        let record = FileRecord(
            id: nil, // autoIncrement
            diskId: diskId,
            filePath: filePath,
            fileName: fileName,
            fileSize: Int64(0), // 如果需要，添加获取实际文件大小的逻辑
            fileCreationTime: Int64(mediaItem.creationDate.timeIntervalSince1970), // 确保单位是秒
            mediaItemType: mediaItem.mediaItemType?.intValue ?? 0,
            isDeleted: false,
            fromResource: mediaItem.fromResource ,// 0: 来自app备份 1: 来自外部磁盘扫描
            duration: mediaItem.videoDuration,
            fileAssetIdentifier: mediaItem.asset?.localIdentifier ?? "unknown"
        )
        
        return record
    }
}
