//
//  LXPhotosAccess.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import Photos
import UIKit
import MMKV
import SDWebImageWebPCoder

// 专用错误码
enum LXRestoreError: Int {
    case missingFileOnExternalDrive = 90111
}

struct Album: Codable {
    let title: String
    let localIdentifier: String
    var select: Bool
    var coverAssetIdentifier: String? // 用于存储封面资源的 localIdentifier
    var photoCount: Int

    // 自定义计算属性，动态获取 `PHAsset`
    var coverAsset: PHAsset? {
        guard let identifier = coverAssetIdentifier else { return nil }
        
        let options = PHFetchOptions()
        options.includeAllBurstAssets = true // 确保包括连拍的所有照片
        options.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced] // 包括本地和同步的照片
        options.fetchLimit = 1 // 限制只取一个结果，优化性能
        
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: options)
        return fetchResult.firstObject
    }
}

struct MediaSection {
    let title: String       // Original title (e.g., "YYYY-MM-DD")
    let displayTitle: String  // New property to display the formatted date
    var items: [MediaItem]   // Grouped media items
}

enum MediaItemType {
    case MediaItem_unknow
    case MediaItem_image
    case MediaItem_livephoto
    case MediaItem_video
    case MediaItem_audio
}

// 定义资产数据状态
enum AssetDataState {
    case unbacked  // 待备份数据
    case backed    // 已备份数据
}

extension MediaItemType {
    // 从整数值初始化
    init(intValue: Int) {
        switch intValue {
        case 1: self = .MediaItem_image
        case 2: self = .MediaItem_livephoto
        case 3: self = .MediaItem_video
        case 4: self = .MediaItem_audio
        default: self = .MediaItem_unknow
        }
    }
    
    var intValue: Int {
        switch self {
        case .MediaItem_unknow: return 0
        case .MediaItem_image: return 1
        case .MediaItem_livephoto: return 2
        case .MediaItem_video: return 3
        case .MediaItem_audio: return 4
        }
    }
}

enum MediaItemBackupStatus {
    case unknown // 未知状态
    case waitingForBackup // 等待备份（自动备份开启）
    case pending // 未开自动备份(已经计算完成了)
    case backupCompleted // 备份完成
    case backupFailed // 备份失败
    case isInCloud // 原文件在云端，不在本地
}

class LXPhotosAccess {
//    static let shared = LXPhotosAccess()
    static var shared: LXPhotosAccess?
    
    private let imageManager = PHCachingImageManager()
    
    // 保存到系统相册名
    static let lexarAlbumName = "Lexar"
    
    // 定义一个全局常量作为批次大小
    let DEFAULT_BATCH_SIZE = 1000
    
    // 缓存媒体数据
    private var cachedMediaItems: [MediaItem] = [] // 用于相册列表
    
    var needToUpdateCache: Bool = false
    
//    // 新增 isCancelled 属性
//    private var isCancelled: Bool = false
//    private var isInitializing = false

    private let scaleFactor = UIScreen.main.scale
    var assetsFetchResults: [PHFetchResult<PHAsset>] = [] // 保存 FetchResult 列表
    
    // 改用串行队列管理
    private let stateQueue = DispatchQueue(label: "com.lexar.stateQueue")
    private var _isCancelled = false
    private var _isInitializing = false

    var isCancelled: Bool {
        get { stateQueue.sync { _isCancelled } }
        set { stateQueue.sync { _isCancelled = newValue } }
    }

    var isInitializing: Bool {
        get { stateQueue.sync { _isInitializing } }
        set { stateQueue.sync { _isInitializing = newValue } }
    }
    
    
//    // 全局的缩略图信号量
//    private let thumbnailSemaphore: DispatchSemaphore = {
//        let processorCount = ProcessInfo.processInfo.processorCount
//        let maxConcurrentOperations = min(processorCount, 4)
//        return DispatchSemaphore(value: maxConcurrentOperations)
//    }()
    
    // 1️⃣ 用 OperationQueue 代替 semaphore 控制并发
    private let thumbnailQueue: OperationQueue = {
        let q = OperationQueue()
        q.name = "com.lexar.thumbnailQueue"
        q.qualityOfService = .userInitiated
        q.maxConcurrentOperationCount = min(ProcessInfo.processInfo.processorCount, 4)
        return q
    }()
    
    // 请求照片库访问权限
    static func requestSystemAlbumAccess(completion: @escaping (PHAuthorizationStatus) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
            completion(status)
        }
    }
    
    // 获取媒体类型
    static func getAssetType(asset: PHAsset) -> MediaItemType {
        switch asset.mediaType {
        case .unknown:
            return .MediaItem_unknow
        case .image:
            if asset.mediaSubtypes.contains(.photoLive) {
                return .MediaItem_livephoto
            } else {
                return .MediaItem_image
            }
        case .video:
            return .MediaItem_video
        case .audio:
            return .MediaItem_audio
        default:
            return .MediaItem_unknow
        }
    }
    
    // 创建实例
    static func createInstance() {
        if shared == nil {
            shared = LXPhotosAccess()
            logInfo("[LXPhotosAccess] Instance created at: \(Unmanaged.passUnretained(shared!).toOpaque())")
        }
    }
    
    // 释放单例
    static func releaseInstance() {
        guard let s = shared else {
            logInfo("[LXPhotosAccess] releaseInstance called but shared is already nil.")
            return
        }
        s.cancel() // isCancelled = true + stopCaching + 清缓存
        s.thumbnailQueue.cancelAllOperations() // 取消队列任务（无需 wait）
        logInfo("[LXPhotosAccess(\(Unmanaged.passUnretained(s).toOpaque()))] Instance released.")
        shared = nil
    }

    private init() {}
    
    // 加载所有相册
    func loadAlbums() -> [Album] {
        var albumsWithAssets: [Album] = []
        let albums = fetchAllAlbums()
        
        for album in albums {
            if let coverAsset = fetchCoverAsset(in: album) { // 获取封面资源
                let photoCount = fetchPhotoCount(in: album) // 获取相册照片数量
                let albumData = Album(
                    title: album.localizedTitle ?? "-",
                    localIdentifier: album.localIdentifier,
                    select: false, // 取消最近相册默认选中
                    coverAssetIdentifier: coverAsset.localIdentifier,
                    photoCount: photoCount
                )
                albumsWithAssets.append(albumData)
            }
        }
        
        return albumsWithAssets
    }
    
    // 获取相册的第一张图（封面）：
    func fetchCoverAsset(in collection: PHAssetCollection) -> PHAsset? {
        let options = PHFetchOptions()
        options.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced]
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 1 // 只取一张作为封面
        
        let fetchResult = PHAsset.fetchAssets(in: collection, options: options)
        return fetchResult.firstObject
    }
    
    // 高效获取每个相册的照片数量
    func fetchPhotoCount(in collection: PHAssetCollection) -> Int {
        let options = PHFetchOptions()
        // 只获取本地资源（不包括 iCloud）
        options.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced]
        
        // 使用 PHAsset 的 fetchCount 属性获取照片数量
        return PHAsset.fetchAssets(in: collection, options: options).count
    }
    
    // 获取单个相册中所有的图片视频资源（不包括 iCloud）
    func fetchAssetsResult(from collection: PHAssetCollection) -> PHFetchResult<PHAsset> {
        let options = PHFetchOptions()
        options.includeHiddenAssets = false
        options.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced, .typeCloudShared]
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

        let assets = PHAsset.fetchAssets(in: collection, options: options)
        
//        // ✅ 仅访问 `creationDate` 触发 PhotoKit 缓存
//        // ✅ 预取 creationDate
//        // ✅ 预取 originalFilename
//        DispatchQueue.global(qos: .background).async {
//            assets.enumerateObjects { asset, _, _ in
//                autoreleasepool {
////                    _ = asset.creationDate
//                    
//                    // 预取 originalFilename
//                    let resources = PHAssetResource.assetResources(for: asset)
//                    _ = resources.first?.originalFilename
//                }
//            }
//        }
        
        return assets
    }
    
    
    /// 根据 localIdentifier 获取相册
    func fetchAlbum(with localIdentifier: String) -> PHAssetCollection? {
        let fetchResult = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [localIdentifier], options: nil)
        return fetchResult.firstObject
    }
    
    /// 根据 localIdentifiers 数组获取所有 PHAssetCollection
    func fetchAlbum_v2(with localIdentifiers: [String]) -> [PHAssetCollection] {
        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
        
        // 确保用户授权了照片访问权限
        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
            print("[fetchAlbum_v2] No permission to access photo library.")
            return [] // 没有权限，返回空数组
        }
        
        // 处理 localIdentifiers 为空的情况
        guard !localIdentifiers.isEmpty else {
            print("[fetchAlbum_v2] Warning: Empty localIdentifiers array.")
            return []
        }
        
        let fetchResult = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: localIdentifiers, options: nil)
        
        // 避免 fetchResult 为空时返回 nil
        var collections: [PHAssetCollection] = []
        fetchResult.enumerateObjects { (collection, _, _) in
            collections.append(collection)
        }
        
        // 记录日志，方便排查问题
        if collections.isEmpty {
            print("[fetchAlbum_v2] Warning: No matching albums found for identifiers: \(localIdentifiers)")
        }
        
        return collections
    }
    
    // 原始方法：加载用户已选的相册（不进行过滤）
    func fetchAlbumsWithSelectedAlbums(albums: [Album], completion: @escaping ([MediaItem],[MediaItem]) -> Void) {
        // 调用共享逻辑来加载相册数据，但不进行状态过滤
        fetchMediaItems(albums: albums, withBackupStatuses: nil, completion: completion)
    }
    
    // 新增方法：加载用户已选的相册，并按传入的备份状态进行过滤
    func fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(albums: [Album], withBackupStatuses backupStatuses: [MediaItemBackupStatus]? = nil, completion: @escaping ([MediaItem],[MediaItem]) -> Void) {
        
        // TODO:Comic
        // 调用共享逻辑来加载相册数据，并按状态过滤
//        fetchMediaItems(albums: albums, withBackupStatuses: backupStatuses, completion: completion)
                
        // 只从本地拉
        fetchMediaItemsFromlocal(albums: albums, withBackupStatuses: backupStatuses, completion: completion)
        
    }
    
    
    // 共享逻辑：加载用户已选的相册，并按传入的备份状态进行过滤
    private func fetchMediaItemsFromlocal(albums: [Album], withBackupStatuses backupStatuses: [MediaItemBackupStatus]?, completion: @escaping ([MediaItem],[MediaItem]) -> Void) {
        
        // 检查缓存是否存在，并根据是否需要状态过滤返回数据
        if !cachedMediaItems.isEmpty{
            print(message: "[fetchMediaItemsFromlocal] needToUpdateCache:\(needToUpdateCache) cachedMediaItems:\(cachedMediaItems.count)")
            
            // 这里直接放入异步线程进行过滤
            PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
                guard let self = self else { return }
                
                let filteredItems: [MediaItem]
                if let statuses = backupStatuses, !statuses.isEmpty {
                    // 只有当 backupStatuses 存在且非空时才进行过滤
                    filteredItems = self.cachedMediaItems.filter { statuses.contains($0.backupStatus) }
                } else {
                    // 如果 backupStatuses 为 nil 或为空，直接返回缓存的所有数据
                    filteredItems = self.cachedMediaItems
                }
                
                // 回到主线程完成数据返回
                DispatchQueue.main.async {
                    completion(filteredItems,[])
                }
            }
            return
        }else{
            // cachedMediaItems 为空当前用户备份相册为空
            // 回到主线程完成数据返回
            DispatchQueue.main.async {
                completion([],[])
            }
        }
        
    }
     
    
    
    // 共享逻辑：加载用户已选的相册，并按传入的备份状态进行过滤
    private func fetchMediaItems(albums: [Album], withBackupStatuses backupStatuses: [MediaItemBackupStatus]?, completion: @escaping ([MediaItem],[MediaItem]) -> Void) {
        
        // 检查缓存是否存在，并根据是否需要状态过滤返回数据
        if !cachedMediaItems.isEmpty && !needToUpdateCache {
            print(message: "[fetchMediaItems] needToUpdateCache:\(needToUpdateCache) cachedMediaItems:\(cachedMediaItems.count)")
            
            // 这里直接放入异步线程进行过滤
            PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
                guard let self = self else { return }
                
                let filteredItems: [MediaItem]
                if let statuses = backupStatuses, !statuses.isEmpty {
                    // 只有当 backupStatuses 存在且非空时才进行过滤
                    filteredItems = self.cachedMediaItems.filter { statuses.contains($0.backupStatus) }
                } else {
                    // 如果 backupStatuses 为 nil 或为空，直接返回缓存的所有数据
                    filteredItems = self.cachedMediaItems
                }
                
                // 回到主线程完成数据返回
                DispatchQueue.main.async {
                    completion(filteredItems,[])
                }
            }
            return
        }
        
        // 如果缓存无效或需要更新，则从头加载媒体项
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            guard let self = self else { return }
            
            let assetCollections = self.fetchAlbum_v2(with: albums.map { $0.localIdentifier })
            let fetchResults = assetCollections.map { self.fetchAssetsResult(from: $0) } // [PHFetchResult<PHAsset>]
            // 保存到全局的 assetsFetchResults 中
            self.assetsFetchResults = fetchResults
            
            // 合并并去重
            let uniqueAssets = self.mergeAndDeduplicateAssets(fetchResults)
            var newMediaItems: [MediaItem] = []
            
            // 创建查找表，存储已缓存的 MediaItem
            let cachedItemsDict = Dictionary(uniqueKeysWithValues: self.cachedMediaItems.map { ($0.asset?.localIdentifier ?? "", $0) })
            
            // 遍历新获取的 assets，进行差量更新
            let updatedMediaItems = uniqueAssets.compactMap { asset -> MediaItem in
                if let existingItem = cachedItemsDict[asset.localIdentifier] {
                    return existingItem  // 复用已有的 MediaItem，保留备份状态
                } else {
                    // 如果缓存中不存在，则创建新的 MediaItem
                    let newItem = MediaItem(
                        asset: asset,
                        imgUrl: URL(string: "-"),
                        creationDate: asset.creationDate ?? Date(),
                        mediaItemType: LXPhotosAccess.getAssetType(asset: asset)
                    )
                    // 仅在缓存不为空时才收集 newMediaItems
                    if !self.cachedMediaItems.isEmpty {
                        newMediaItems.append(newItem)
                    }
                    return newItem
                    
                }
            }
            
            print("[fetchMediaItems--newMediaItems] newMediaItems count: \(newMediaItems.count)")
            
            // 过滤掉已删除的 assets（仅保留存在于 uniqueAssets 中的项）
            self.cachedMediaItems = updatedMediaItems
            
            self.needToUpdateCache = false
            
            print("[didSaveMediaItemsAndRefreshSystemAlbum--fetchMediaItems] Updated cachedMediaItems count: \(self.cachedMediaItems.count)")
            
            // 根据状态过滤
            let filteredItems: [MediaItem]
            if let statuses = backupStatuses, !statuses.isEmpty {
                // 只有当 backupStatuses 存在且非空时才进行过滤
                filteredItems = updatedMediaItems.filter { statuses.contains($0.backupStatus) }
            } else {
                // 如果 backupStatuses 为 nil 或为空，返回所有的媒体项
                filteredItems = updatedMediaItems
            }
            
            // 过滤完成后，在主线程中调用 completion 返回数据
            DispatchQueue.main.async {
                completion(filteredItems,newMediaItems)
            }
        }
    }
    
    /// 合并多个有序数组并去重
//    func mergeAndDeduplicateAssets(_ fetchResults: [PHFetchResult<PHAsset>]) -> [PHAsset] {
//        var mergedAssets: [PHAsset] = []
//        var seenIdentifiers = Set<String>() // 用于去重
//
//        // 合并所有 fetchResults
//        for fetchResult in fetchResults {
//            fetchResult.enumerateObjects { asset, _, _ in
//                if !seenIdentifiers.contains(asset.localIdentifier) {
//                    seenIdentifiers.insert(asset.localIdentifier)
//                    mergedAssets.append(asset)
//                }
//            }
//        }
//
//        // 保持最终数组按 creationDate 排序
//        mergedAssets.sort { ($0.creationDate ?? Date()) > ($1.creationDate ?? Date()) }
//
//        return mergedAssets
//    }
    
    /// 合并多个有序数组并去重
    func mergeAndDeduplicateAssets(_ fetchResults: [PHFetchResult<PHAsset>]) -> [PHAsset] {
        var seenIdentifiers = Set<String>() // 用于去重
        var assetsWithDates: [(PHAsset, Date)] = [] // 存储有效日期的资源
        
        for fetchResult in fetchResults {
            fetchResult.enumerateObjects { asset, _, _ in
                let identifier = asset.localIdentifier
                guard !seenIdentifiers.contains(identifier) else { return }
                
                seenIdentifiers.insert(identifier)
                if let creationDate = asset.creationDate {
                    assetsWithDates.append((asset, creationDate)) // 仅存储有 `creationDate` 的项
                } else {
                    assetsWithDates.append((asset, Date.distantPast)) // 避免动态创建 `Date()`
                }
            }
        }

        // 保持最终数组按 creationDate 排序
        return assetsWithDates.sorted { $0.1 > $1.1 }.map { $0.0 }
    }
    
    
    // 【初始化设置】初始化系统相册数据，并生成 cachedMediaItems, 并通过查询数据库对比，筛选出 unbackedMediaItems
    func initializeAllSystemAlbumMediaItems(selectedAlbums: [Album],
                                             completion: @escaping ([MediaItem]) -> Void) {
        // 先检查任务是否已经在执行
        guard !isInitializing else {
            logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--任务正在执行中，跳过此次调用")
            return
        }
        
        // 任务开始，标记 isInitializing 为 true
        isInitializing = true
        
        // 0. 确认数据库是否可用（外接盘已连则尝试按需建立）
        if LXPhotoBackupManager.shared?.isExternalDriveConnected == true {
            logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--resetupDatabaseIfNeeded")
            LXDatabaseManager.shared.resetupDatabaseIfNeeded()  // 内部已做 isOpen 幂等判断
        }
        
        logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--isExternalDriveConnected:\(LXPhotoBackupManager.shared?.isExternalDriveConnected)")
        
        // 1. 异步查询数据库，获取已备份的文件标识符
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            defer { self.isInitializing = false } // 确保任务完成后重置 isInitializing
            
            if self.isCancelled {
                logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Cancelled-1")
                DispatchQueue.main.async {
                    completion([])
                }
                return
            }
            
            // 获取当前磁盘 ID
            let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() ?? "-"
            var invalidDiskId = false
            
            if diskId == "-" || diskId == nil {
                logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems] -- Invalid or missing diskId. Operation skipped.")
                // Mark the disk as invalid
                invalidDiskId = true
            }
            
            // ✅ 在查询已备份标识符之前先做一次“旧库导入 → 新库”（仅本次页面生命周期第一次）
            if !invalidDiskId , !LXDatabaseManager.shared.hasKickedLegacyImport{
                LXDatabaseManager.shared.hasKickedLegacyImport = true
                // 导入是同步的，但只做一次（由 UserDefaults 标记控制），放在后台队列不会卡 UI
                LXDatabaseManager.shared.importIfNeeded(for: diskId)
                if self.isCancelled {
                    logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Cancelled-2")
                    DispatchQueue.main.async {
                        completion([])
                    }
                    return
                } // 导入后再次检查取消状态
            }
            
            var backedUpFileIdentifiers = Set<String>()
            var unbackedIdentifiers = Set<String>()
            if !invalidDiskId {
                do {
                    let backedUpFileNames = try LXFileDAO.shared.fetchAllAssetIdentifiersFromDatabase(diskId: diskId)
                    backedUpFileIdentifiers = Set(backedUpFileNames)
                } catch {
                    logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems] -- Error fetching backed-up file identifiers: \(error)")
                    DispatchQueue.main.async { [weak self] in
                        guard let self = self, !self.isCancelled else { return }
                        
                        if !self.isCancelled {
                            logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Cancelled-3")
                            completion([]) } // 🚀 Prevent callback if canceled
                    }
                    return
                }
            }
            
            logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--fetchAllAssetIdentifiersFromDatabase --diskId:\(diskId) backedUpFileIdentifiers:\(backedUpFileIdentifiers.count)")
            // 数据库任务执行完，检查一下当前任务是不是取消了
            if self.isCancelled {
                logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Cancelled-4")
                DispatchQueue.main.async {
                    completion([])
                }
                return
            } // 🚀 Quick exit before processing assets

            // 2.1 获取所有唯一的媒体标识符
            let selectedLocalAlbumIdentifiers = selectedAlbums.map { $0.localIdentifier }
            var uniqueAssetIdentifiers = Set<String>()
            let assetCollections = self.fetchAlbum_v2(with: selectedLocalAlbumIdentifiers)
            
            // 获取相册也检查一下
//            if self.isCancelled {
//                logInfo("[LXPhtotoAccess]--[initializeAllSystemAlbumMediaItems]--Cancelled-5")
//                return
//            } // 🚀 Quick exit before fetching assets
            
            let fetchOptions = PHFetchOptions()
            fetchOptions.includeHiddenAssets = false
            fetchOptions.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced,.typeCloudShared] // 确保 iCloud 资源也能获取
            fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)] // ✅ 预取 `creationDate`
            
            for assetCollection in assetCollections {
                let assets = PHAsset.fetchAssets(in: assetCollection, options: fetchOptions)
                //  有可能为空，添加保护
                assets.enumerateObjects { asset, _, _ in
                    let localId = asset.localIdentifier
                    guard !localId.isEmpty else {
                        logError("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--asset.localIdentifier 为空，跳过")
                        return
                    }
                    uniqueAssetIdentifiers.insert(localId)
                }
            }
            
            
            if self.isCancelled {
                logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Cancelled-6")
                DispatchQueue.main.async {
                    completion([])
                }
                return
            } // 🚀 Quick exit before processing unbacked identifiers
            
            // 3. 计算 unbackedIdentifiers
            if !invalidDiskId {
                unbackedIdentifiers = uniqueAssetIdentifiers.subtracting(backedUpFileIdentifiers)
            }

            // 4. 使用 unbackedIdentifiers 来获取并更新缓存媒体项的备份状态
            PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
                guard let self = self else { return }
                if self.isCancelled {
                    logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Cancelled-7")
                    DispatchQueue.main.async {
                        completion([])
                    }
                    return
                } // 🚀 Quick exit before further processing
                
                let fetchResults = assetCollections.map { self.fetchAssetsResult(from: $0) }
                let uniqueAssets = self.mergeAndDeduplicateAssets(fetchResults)
                
                //                if self.isCancelled {
                //                    logInfo("[LXPhtotoAccess]--[initializeAllSystemAlbumMediaItems]--Cancelled-8")
                //                    return
                //                } // 🚀 Quick exit before processing assets
                
                let cachedItemsDict = Dictionary(uniqueKeysWithValues: self.cachedMediaItems.map { ($0.asset?.localIdentifier ?? "", $0) })
                
                // 5. 遍历新获取的 assets，进行差量更新
                let updatedMediaItems = uniqueAssets.compactMap { asset -> MediaItem? in
                    // 磁盘无效的情况下，不能判断是否备份，修正这里的状态
                    let backupStatus: MediaItemBackupStatus = (invalidDiskId || unbackedIdentifiers.contains(asset.localIdentifier)) ? .unknown : .backupCompleted
                    var newItem: MediaItem
                    // 创建所有 MediaItem， 不过滤 backupFilterType
                    if let existingItem = cachedItemsDict[asset.localIdentifier] {
                        // 如果缓存中已存在该 asset，复用该 MediaItem
                        // 更新缓存中的 backupStatus
                        existingItem.backupStatus = backupStatus
                        newItem = existingItem
                    } else {
                        // 否则，创建新的 MediaItem
                        let mediaItemType = LXPhotosAccess.getAssetType(asset: asset)
                        newItem = MediaItem(
                            asset: asset,
                            imgUrl: URL(string: "-"),
                            creationDate: asset.creationDate ?? Date(),
                            mediaItemType: mediaItemType,
                            backupStatus: backupStatus
                        )
                    }
                    return newItem
                }
                
                // 6. 更新 cachedMediaItems，无需额外过滤，直接更新
                self.cachedMediaItems = updatedMediaItems.compactMap { $0 }
                
                logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--cachedMediaItems.count :\(self.cachedMediaItems.count)")
                
                if self.isCancelled {
                    logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Cancelled-9")
                    DispatchQueue.main.async {
                        completion([])
                    }
                    return
                } // 🚀 Quick exit before further processing
                
                // 7. 过滤 unbackedMediaItems，并根据 backupFilterType 筛选出照片或视频
                var unbackedMediaItems: [MediaItem] = []
                
                // 无效盘的时候，不处理和过滤
                if !invalidDiskId {
                    
                    // isIncloude的文件也不能备份
                    unbackedMediaItems = updatedMediaItems.filter {
                        $0.backupStatus != .backupCompleted && $0.backupStatus != .isInCloud
                    }
                    
                    // 获取 backupFilterType，并根据该类型过滤 unbackedMediaItems
                    let backupFilterType = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
                    
                    // Filter unbackedMediaItems based on backupFilterType
                    unbackedMediaItems = unbackedMediaItems.filter {
                        switch backupFilterType {
                        case .rule_photo:
                            return $0.mediaItemType == .MediaItem_image || $0.mediaItemType == .MediaItem_livephoto
                        case .rule_video:
                            return $0.mediaItemType == .MediaItem_video
                        case .rule_photo_video:
                            return true // Keep all types
                        default:
                            return true // Fallback, in case of unexpected types
                        }
                    }
                }
                
                // 8. 返回 unbackedMediaItems，并完成回调
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    
                    if !self.isCancelled {
                        logInfo("[LXPhtotoAccess(\(Unmanaged.passUnretained(self).toOpaque()))]--[initializeAllSystemAlbumMediaItems]--Finish without cancelling")
                        completion(unbackedMediaItems)
                    }
                }
            }
        }
    }
    
    // 强制更新缓存
    func forceUpdateCache() {
        needToUpdateCache = true
    }
    
    // 清除缓存的方法
    func clearCache() {
        imageManager.stopCachingImagesForAllAssets() // ✅ 释放图片缓存
        assetsFetchResults.removeAll()
        cachedMediaItems.removeAll()
        needToUpdateCache = false
    }

    // 关闭访问并取消
    func cancel() {
        isCancelled = true
        clearCache()
        print("[LXPhotosAccess] Cancel operation initiated.")
    }
    
    func reset() {
        isCancelled = false
        isInitializing = false
        print("[LXPhotosAccess] Cancel operation reset.")
    }
    
    deinit {
        print("[LXPhotosAccess] Instance is being deallocated.")
        cancel() // 确保正在运行的任务停止
    }
    
    // 获取所有相册
    private func fetchAllAlbums() -> [PHAssetCollection] {
        var albums: [PHAssetCollection] = []

        // 获取所有智能相册
        let smartAlbums = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .any, options: nil)
        smartAlbums.enumerateObjects { collection, _, _ in
            if !self.isBurstAlbum(collection) { // 调用过滤方法
                albums.append(collection)
            }
        }

        // 获取所有用户相册
        let userAlbums = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
        userAlbums.enumerateObjects { collection, _, _ in
            if !self.isBurstAlbum(collection) { // 调用过滤方法
                albums.append(collection)
            }
        }

        return albums
    }

    // 检查是否是 Bursts 相册
    private func isBurstAlbum(_ collection: PHAssetCollection) -> Bool {
        return collection.assetCollectionSubtype == .smartAlbumBursts
    }
    
    // 判断是否是"最近添加"相册
    private func isRecentsAlbum(_ collection: PHAssetCollection) -> Bool {
        return collection.assetCollectionType == .smartAlbum &&
        collection.assetCollectionSubtype == .smartAlbumUserLibrary
    }
    
    
    // 内部方法，用于请求图片
    private func requestImage(from asset: PHAsset, targetSize: CGSize, deliveryMode: PHImageRequestOptionsDeliveryMode, contentMode: PHImageContentMode, completion: @escaping (UIImage?) -> Void) {
        let options = PHImageRequestOptions()
        options.isSynchronous = false
        options.deliveryMode = deliveryMode
        options.resizeMode = .exact // 确保缩略图尺寸精确匹配
        
        imageManager.requestImage(for: asset, targetSize: targetSize, contentMode: contentMode, options: options) { image, _ in
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }
    
    // 获取低分辨率缩略图，适用于列表显示，使用 UIScreen.main.scale 调整缩略图尺寸
//    func getThumbnailImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        // **1️⃣ 生成缓存键**
//        let cacheKey = "\(LXPhotoBackupManager.shared?.safeFileName(asset: asset))-thumbnail"
//        
//        // **2️⃣ 先尝试从缓存加载**
//        if let cachedImage = SDImageCache.shared.imageFromMemoryCache(forKey: cacheKey) {
//            DispatchQueue.main.async {
//                completion(cachedImage)
//            }
//            return
//        }
//        
//        // **2️⃣ 控制并发任务数量**
//        DispatchQueue.global(qos: .userInitiated).async {[weak self] in
//            guard let self = self else { return }
//            
//            self.thumbnailSemaphore.wait() // **阻塞，等待可用的任务槽**
//            defer { self.thumbnailSemaphore.signal() } // **任务完成后释放任务槽**
//            
//            // **3️⃣ 计算 `targetSize`（考虑 Retina 屏幕）**
//            let baseSize = CGSize(width: targetSize.width * self.scaleFactor, height: targetSize.height * self.scaleFactor)
//            let highQualityTargetSize = CGSize(width: baseSize.width * 1, height: baseSize.height * 1) // 高清目标尺寸
//            let fastFormatTargetSize = CGSize(width: baseSize.width * 1.5, height: baseSize.height * 1.5) // `fastFormat` 目标尺寸，略大保证清晰度
//            
//            // **4️⃣ 尝试获取 `highQualityFormat` 高清缩略图**
//            self.requestImage(from: asset, targetSize: highQualityTargetSize, deliveryMode: .highQualityFormat, contentMode: .aspectFit) {  [weak self]  highResImage in
//                guard let self = self else { return }
//                
//                if let validImage = highResImage {
//                    // **缓存高清图**
//                    SDImageCache.shared.store(validImage, forKey: cacheKey, toDisk: false)
//                    DispatchQueue.main.async {
//                        completion(validImage)
//                    }
//                } else {
//                    // **5️⃣ 如果高清失败，请求 `fastFormat` 低清缩略图**
//                    self.requestImage(from: asset, targetSize: fastFormatTargetSize, deliveryMode: .fastFormat, contentMode: .aspectFit) { [weak self] lowResImage in
//                        guard let self = self else { return }
//                        
//                        let finalImage = lowResImage ?? UIImage(named: "listview_thumbImage_placeholder")
//                        
//                        // **缓存低清图**
//                        if let finalImage = finalImage {
//                            SDImageCache.shared.store(finalImage, forKey: cacheKey, toDisk: false)
//                        }
//                        
//                        DispatchQueue.main.async {
//                            completion(finalImage)
//                        }
//                    }
//                }
//            }
//        }
//    }
    
    
    // 2️⃣ 改造 getThumbnailImage
    func getThumbnailImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        let cacheKey = "\(LXPhotoBackupManager.shared?.safeFileName(asset: asset))-thumbnail"

        // 优先返回内存缓存
        if let cachedImage = SDImageCache.shared.imageFromMemoryCache(forKey: cacheKey) {
            DispatchQueue.main.async {
                completion(cachedImage)
            }
            return
        }

        // 使用 OperationQueue 控制并发
        let op = BlockOperation()
        op.addExecutionBlock { [weak self, weak op] in
            guard let self = self, let op = op else { return }
            
            // ✅ 只在开始时检查一次
            guard !op.isCancelled else { return }
            
            // **3️⃣ 计算 targetSize**
            let baseSize = CGSize(width: targetSize.width * self.scaleFactor, height: targetSize.height * self.scaleFactor)
            let highQualityTargetSize = baseSize
            let fastFormatTargetSize = CGSize(width: baseSize.width * 1.5, height: baseSize.height * 1.5)
            
            // **4️⃣ 先尝试获取高清图**
            self.requestImage(from: asset,
                              targetSize: highQualityTargetSize,
                              deliveryMode: .highQualityFormat,
                              contentMode: .aspectFit) { [weak self] highResImage in
                guard let self = self else { return }
                
                if let validImage = highResImage {
                    SDImageCache.shared.store(validImage, forKey: cacheKey, toDisk: false)
                    DispatchQueue.main.async { completion(validImage) }
                } else {
                    // **5️⃣ 如果高清失败，请求低清图**
                    self.requestImage(from: asset,
                                      targetSize: fastFormatTargetSize,
                                      deliveryMode: .fastFormat,
                                      contentMode: .aspectFit) { [weak self] lowResImage in
                        guard let self = self else { return }
                        
                        let finalImage = lowResImage ?? UIImage(named: "listview_thumbImage_placeholder")
                        if let finalImage = finalImage {
                            SDImageCache.shared.store(finalImage, forKey: cacheKey, toDisk: false)
                        }
                        DispatchQueue.main.async { completion(finalImage) }
                    }
                }
            }
        }

        thumbnailQueue.addOperation(op)
    }

    // 获取高分辨率原始图片，适用于大图或全屏查看
    func getHighQualityImage(from asset: PHAsset, completion: @escaping (UIImage?) -> Void) {
        
        // 先用模糊图，再加载原图
        let cacheKey = "\(LXPhotoBackupManager.shared?.safeFileName(asset: asset))-thumbnail"

        // **2️⃣ 先尝试从缓存加载**
        if let cachedImage = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
            DispatchQueue.main.async {
                completion(cachedImage)
            }
        }
        
        // 请求高清图
        self.requestImage(from: asset, targetSize: PHImageManagerMaximumSize, deliveryMode: .highQualityFormat, contentMode: .aspectFit) { [weak self] highResImage in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                if let validImage = highResImage {
                    completion(validImage)
                } else {
                    // **1️⃣ 先尝试从 `thumbnailCacheKey` 缓存获取**
                    let thumbnailCacheKey = "\(LXPhotoBackupManager.shared?.safeFileName(asset: asset))-thumbnail"
                    if let cachedImage = SDImageCache.shared.imageFromCache(forKey: thumbnailCacheKey) {
                        completion(cachedImage)
                    } else {
                        completion(UIImage(named: "listview_thumbImage_placeholder"))
                    }
                }
            }
        }
    }
    
    // 获取
    func getLivePhoto(from asset: PHAsset, targetSize: CGSize, completion: @escaping (PHLivePhoto?, [AnyHashable: Any]?) -> Void) {
        let options = PHLivePhotoRequestOptions()
        options.isNetworkAccessAllowed = false
        options.deliveryMode = .highQualityFormat
        
        let scaledTargetSize = CGSize(width: targetSize.width * scaleFactor, height: targetSize.height * scaleFactor)
        
        imageManager.requestLivePhoto(for: asset, targetSize: scaledTargetSize, contentMode: .aspectFit, options: options) { livePhoto, info in
            DispatchQueue.main.async {
                completion(livePhoto, info)
            }
        }
    }
    
    func getVideo(from asset: PHAsset, completion: @escaping (AVAsset?, AVAudioMix?, [AnyHashable : Any]?) -> Void) {
        let options = PHVideoRequestOptions()
//        options.deliveryMode = .fastFormat
        options.isNetworkAccessAllowed = false  // 不允许网络获取，如果视频未在设备上
        options.version = .current
        
        imageManager.requestAVAsset(forVideo: asset, options: options) { avAsset, audioMix, info in
            DispatchQueue.main.async {
                completion(avAsset, audioMix, info)
            }
        }
    }

    // MARK: -- 操作系统相册方法
    // 删除系统相册中多个资源
    func deletePhotos(mediaItems: [MediaItem], completion: @escaping (Bool, Error?) -> Void) {
        // 根据传入的 mediaItems 和 cachedMediaItems 找到需要删除的对象
        let assetsToDelete = mediaItems.compactMap { mediaItem in
            cachedMediaItems.first(where: { $0.asset?.localIdentifier == mediaItem.asset?.localIdentifier })?.asset
        }
        
        guard !assetsToDelete.isEmpty else {
            print("No valid assets to delete. Items may have already been removed from cache.")
            completion(false, nil)
            return
        }
        
        PHPhotoLibrary.shared().performChanges({
            // 尝试删除多个照片
            PHAssetChangeRequest.deleteAssets(assetsToDelete as NSArray)
        }) { [weak self]  success, error in
            guard let self = self else { return }
            
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                if success {
                    print("Photos deleted successfully.")
                    // 移除缓存中的 MediaItem
                    self.cachedMediaItems.removeAll { item in
                        mediaItems.contains(where: { $0.asset?.localIdentifier == item.asset?.localIdentifier })
                    }
                } else {
                    print("Failed to delete photos: \(error?.localizedDescription ?? "Unknown error")")
                }
                completion(success, error)
            }
        }
    }
    
    // 保存 MediaItem 到系统相册，根据类型调用不同的保存逻辑
    func saveMediaItemToAlbum(mediaItem: MediaItem, albumName: String = lexarAlbumName, completion: @escaping (Bool, Error?) -> Void) {
        guard let mediaType = mediaItem.mediaItemType else {
            completion(false, NSError(domain: "LXPhotosAccess", code: 1, userInfo: [NSLocalizedDescriptionKey: "Media type is unknown"]))
            return
        }
        
        switch mediaType {
        case .MediaItem_image:
//            if let imgUrl = mediaItem.imgUrl {
//                saveImageToAlbum(imageUrl: imgUrl, albumName: albumName, completion: completion)
//            } else {
//                completion(false, NSError(domain: "LXPhotosAccess", code: 2, userInfo: [NSLocalizedDescriptionKey: "Image URL is missing"]))
//            }
            
            guard let img = mediaItem.imgUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 2, userInfo: [NSLocalizedDescriptionKey: "Image URL is missing"]))
                return
            }
            guard fileExists(img) else {
                completion(false, NSError.lx_missingFileError(img.path))
                return
            }
            // 子方法里不再重复检查
            saveImageToAlbum(imageUrl: img, albumName: albumName, completion: completion)
            
        case .MediaItem_livephoto:
//            if let imgUrl = mediaItem.imgUrl, let videoUrl = mediaItem.videoUrl {
//                saveLivePhotoToAlbum(imageUrl: imgUrl, videoUrl: videoUrl, albumName: albumName, completion: completion)
//            } else {
//                completion(false, NSError(domain: "LXPhotosAccess", code: 3, userInfo: [NSLocalizedDescriptionKey: "Live photo resources are missing"]))
//            }
            
            guard let img = mediaItem.imgUrl, let vid = mediaItem.videoUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 3, userInfo: [NSLocalizedDescriptionKey: "Live photo resources are missing"]))
                return
            }
            // 两个都要在
            guard fileExists(img) else {
                completion(false, NSError.lx_missingFileError(img.path))
                return
            }
            guard fileExists(vid) else {
                completion(false, NSError.lx_missingFileError(vid.path))
                return
            }
            saveLivePhotoToAlbum(imageUrl: img, videoUrl: vid, albumName: albumName, completion: completion)
            
        case .MediaItem_video:
//            if let videoUrl = mediaItem.videoUrl {
//                saveVideoToAlbum(videoUrl: videoUrl, albumName: albumName, completion: completion)
//            } else {
//                completion(false, NSError(domain: "LXPhotosAccess", code: 4, userInfo: [NSLocalizedDescriptionKey: "Video URL is missing"]))
//            }
            
            guard let video = mediaItem.videoUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 4, userInfo: [NSLocalizedDescriptionKey: "Video URL is missing"]))
                return
            }
            guard fileExists(video) else {
                completion(false, NSError.lx_missingFileError(video.path))
                return
            }
            saveVideoToAlbum(videoUrl: video, albumName: albumName, completion: completion)
            
        default:
            completion(false, NSError(domain: "LXPhotosAccess", code: 5, userInfo: [NSLocalizedDescriptionKey: "Unsupported media type"]))
        }
    }
        
    // 保存图片到系统相册
    private func saveImageToAlbum(imageUrl: URL, albumName: String = lexarAlbumName, completion: @escaping (Bool, Error?) -> Void) {
        LXPhotosAccess.requestSystemAlbumAccess { status in
            guard status == .authorized else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 1, userInfo: [NSLocalizedDescriptionKey: "No permission to access the photo library."]))
                return
            }
            
            // First, create or fetch the custom album
            self.createAlbumIfNeeded(albumName: albumName) { [weak self] album in
                guard let self = self else { return }
                
                guard let album = album else {
                    completion(false, NSError(domain: "LXPhotosAccess", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create or fetch the album."]))
                    return
                }
                
                PHPhotoLibrary.shared().performChanges({
                    // Step 1: Create the asset in the general photo library
                    let creationRequest = PHAssetCreationRequest.forAsset()
                    creationRequest.addResource(with: .photo, fileURL: imageUrl, options: nil)
                    
                    // Step 2: Link the new asset to the specific album
                    if let assetPlaceholder = creationRequest.placeholderForCreatedAsset,
                       let albumChangeRequest = PHAssetCollectionChangeRequest(for: album) {
                        let fastEnumeration = NSArray(array: [assetPlaceholder]) // Create a list of assets
                        albumChangeRequest.addAssets(fastEnumeration)
                    }
                }) { success, error in
                    DispatchQueue.main.async {
                        completion(success, error)
                    }
                }
            }
        }
    }
    
    // 保存视频到系统相册
    private func saveVideoToAlbum(videoUrl: URL, albumName: String = lexarAlbumName, completion: @escaping (Bool, Error?) -> Void) {
        LXPhotosAccess.requestSystemAlbumAccess { status in
            guard status == .authorized else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 1, userInfo: [NSLocalizedDescriptionKey: "No permission to access the photo library."]))
                return
            }
            
            self.createAlbumIfNeeded(albumName: albumName) { album in
                guard let album = album else {
                    completion(false, NSError(domain: "LXPhotosAccess", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create or fetch the album."]))
                    return
                }
                
                PHPhotoLibrary.shared().performChanges({
                    // Step 1: Create the asset in the general photo library
                    let creationRequest = PHAssetCreationRequest.forAsset()
                    let options = PHAssetResourceCreationOptions()
                    creationRequest.addResource(with: .video, fileURL: videoUrl, options: options)
                    
                    // Step 2: Link the new asset to the specific album
                    if let assetPlaceholder = creationRequest.placeholderForCreatedAsset,
                       let albumChangeRequest = PHAssetCollectionChangeRequest(for: album) {
                        let fastEnumeration = NSArray(array: [assetPlaceholder]) // Create a list of assets
                        albumChangeRequest.addAssets(fastEnumeration)
                    }
                }) { success, error in
                    DispatchQueue.main.async {
                        completion(success, error)
                    }
                }
            }
        }
    }
    
    // 保存 Live Photos 到系统相册
    private func saveLivePhotoToAlbum(imageUrl: URL, videoUrl: URL, albumName: String = lexarAlbumName, completion: @escaping (Bool, Error?) -> Void) {
        LXPhotosAccess.requestSystemAlbumAccess { status in
            guard status == .authorized else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 1, userInfo: [NSLocalizedDescriptionKey: "No permission to access the photo library."]))
                return
            }
            
            self.createAlbumIfNeeded(albumName: albumName) { album in
                guard let album = album else {
                    completion(false, NSError(domain: "LXPhotosAccess", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create or fetch the album."]))
                    return
                }
                
                PHPhotoLibrary.shared().performChanges({
                    // Step 1: Create the Live Photo asset in the general photo library
                    let creationRequest = PHAssetCreationRequest.forAsset()
                    let options = PHAssetResourceCreationOptions()
                    creationRequest.addResource(with: .photo, fileURL: imageUrl, options: options)
                    creationRequest.addResource(with: .pairedVideo, fileURL: videoUrl, options: options)
                    
                    // Step 2: Link the new asset to the specific album
                    if let assetPlaceholder = creationRequest.placeholderForCreatedAsset,
                       let albumChangeRequest = PHAssetCollectionChangeRequest(for: album) {
                        let fastEnumeration = NSArray(array: [assetPlaceholder]) // Create a list of assets
                        albumChangeRequest.addAssets(fastEnumeration)
                    }
                }) { success, error in
                    DispatchQueue.main.async {
                        completion(success, error)
                    }
                }
            }
        }
    }
    
    // 监听收到通知，将新增Item加到当前数据源
    func didSaveMediaItemsAndRefreshSystemAlbum(
        mediaItems: [MediaItem],
        completion: @escaping ([Bool]) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            print("[didSaveMediaItemsAndRefreshSystemAlbum--before] Updated cachedMediaItems count: \(self.cachedMediaItems.count)")
            let results = mediaItems.map { mediaItem -> Bool in
                if self.cachedMediaItems.contains(where: { $0.asset?.localIdentifier == mediaItem.asset?.localIdentifier }) {
                    return false // 已存在
                } else {
                    self.cachedMediaItems.append(mediaItem) // 添加到缓存
                    return true // 新添加
                }
            }
            
            // 打印日志
            print("[didSaveMediaItemsAndRefreshSystemAlbum--after] Updated cachedMediaItems count: \(self.cachedMediaItems.count)")
            
            // 在主线程中返回结果
            DispatchQueue.main.async {
                completion(results)
            }
        }
    }
    
    // 删除了外接盘的数据后更新相册里 item 的状态
    func didDeleteSSDMediaItemsAndRefreshSystemAlbum(
        mediaItems: [MediaItem],
        completion: @escaping () -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let dispatchGroup = DispatchGroup()
            
            print("[didDeleteSSDMediaItemsAndRefreshSystemAlbum--before] Updated cachedMediaItems count: \(self.cachedMediaItems.count)")
            mediaItems.map { mediaItem in
                dispatchGroup.enter()
                if self.cachedMediaItems.contains(where: { $0.asset?.localIdentifier == mediaItem.fileAssetIdentifier }) {
                    self.cachedMediaItems.removeAll { $0 == mediaItem } // 删除
                    mediaItem.updateBackupStatus(.unknown, completion: {
                        print("========== didDelete status\(mediaItem.backupStatus)")
                        dispatchGroup.leave()
                    })
                } else {
                    dispatchGroup.leave()
                }
            }
            
            // 打印日志
            print("[didDeleteSSDMediaItemsAndRefreshSystemAlbum--after] Updated cachedMediaItems count: \(self.cachedMediaItems.count)")
            
            // 在主线程中返回结果
            dispatchGroup.notify(queue: .main) {
                completion()
            }
//            DispatchQueue.main.async {
//                completion(results)
//            }
        }
    }
    
    // Method to create an album if it doesn't exist
    private func createAlbumIfNeeded(albumName: String, completion: @escaping (PHAssetCollection?) -> Void) {
        // Fetch the album if it already exists
        let fetchOptions = PHFetchOptions()
        fetchOptions.predicate = NSPredicate(format: "title = %@", albumName)
        
        let collection = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: fetchOptions)
        if let album = collection.firstObject {
            // Album already exists
            // 缓存lexar保存到相册的localIdentifier
            LXAlbumBackupSetManager.shared.saveCachedPhoneAlbumLocalIdentifier(albumLocalIdentifier: album.localIdentifier)
            completion(album)
            return
        }
        
        // If the album doesn't exist, create it
        var placeholder: PHObjectPlaceholder?
        PHPhotoLibrary.shared().performChanges({
            let createAlbumRequest = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: albumName)
            placeholder = createAlbumRequest.placeholderForCreatedAssetCollection
        }) { [weak self] success, error in
            guard let self = self else { return }
            
            if success, let placeholder = placeholder {
                let fetchResult = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [placeholder.localIdentifier], options: nil)
                
                if let createdAlbum = fetchResult.firstObject {
                    // 缓存lexar保存到相册的localIdentifier
                    LXAlbumBackupSetManager.shared.saveCachedPhoneAlbumLocalIdentifier(albumLocalIdentifier: createdAlbum.localIdentifier)
                    completion(createdAlbum)
                } else {
                    completion(nil)
                }
                completion(fetchResult.firstObject)
            } else {
                completion(nil)
            }
        }
    }
    
    //用于备份列表，且backupCachedMediaItems 是cachedMediaItems的子集，当backupCachedMediaItems取完所有数据完，会我去替换cachedMediaItems中相同的数据，用于同步MediaItem.backupStatus, backupCachedMediaItems会跟随备份任务更新状态
    private func mergeMediaItemsIntoCachedSource(with mediaItems: [MediaItem]) {
        // 创建一个字典，基于传入的 mediaItems 进行局部更新
        let backupItemsDict = Dictionary(uniqueKeysWithValues: mediaItems.map { ($0.asset?.localIdentifier ?? "", $0) })

        cachedMediaItems = cachedMediaItems.map { item in
            if let updatedItem = backupItemsDict[item.asset?.localIdentifier ?? ""] {
                return updatedItem  // 替换为已更新的备份状态的 MediaItem
            }
            return item  // 不存在则保持原样
        }

        print("[updateCachedMediaItems] Replaced \(mediaItems.count) items in cachedMediaItems.")
        
        // 逐步更新 UI，减少主线程压力
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .mergeMediaItemsIntoCachedSourceUpdated, object: nil)
        }
    }
    
    // 判断资源文件是否存在
    private func fileExists(_ url: URL?) -> Bool {
        guard let url = url else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }
}


// ThumbnailQueueManager.swift
class LXThumbnailQueueManager {
    static let shared = LXThumbnailQueueManager()
    
    private let queue: DispatchQueue
    private let semaphore: DispatchSemaphore
    
    private init() {
        queue = DispatchQueue(label: "com.lexar.thumbnailQueue", qos: .userInitiated, attributes: .concurrent)
        semaphore = DispatchSemaphore(value: 20) // 根据硬件性能动态调整
    }
    
    func async(_ task: @escaping () -> Void) {
        queue.async {
            self.semaphore.wait()
            defer { self.semaphore.signal() }
            task()
        }
    }
}



extension NSError {
   static func lx_missingFileError(_ path: String) -> NSError {
        NSError(
            domain: "com.lexar.restore",
            code: LXRestoreError.missingFileOnExternalDrive.rawValue,
            userInfo: [NSLocalizedDescriptionKey: "Source file not found: \(path)"]
        )
    }
}
