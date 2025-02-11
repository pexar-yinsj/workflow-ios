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
}

class LXPhotosAccess {
    static let shared = LXPhotosAccess()
    private let imageManager = PHCachingImageManager()
    
    // 保存到系统相册名
    static let lexarAlbumName = "Lexar"
    
    // 定义一个全局常量作为批次大小
    let DEFAULT_BATCH_SIZE = 1000
    
    // 缓存媒体数据
    private var cachedMediaItems: [MediaItem] = [] // 用于相册列表
    
    var needToUpdateCache: Bool = false
    
    // 新增 isCancelled 属性
    private var isCancelled: Bool = false
    
    private let scaleFactor = UIScreen.main.scale
    
    var assetsFetchResults: [PHFetchResult<PHAsset>] = [] // 保存 FetchResult 列表
    
    // 请求照片库访问权限
    static func requestPhotoLibraryAccess(completion: @escaping (Bool) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus()
        if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization { newStatus in
                completion(newStatus == .authorized)
            }
        } else {
            completion(status == .authorized)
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
                    select: isRecentsAlbum(album), // 最近相册默认选中
                    coverAssetIdentifier: coverAsset.localIdentifier,
                    photoCount: photoCount
                )
                if albumData.select {
                    albumsWithAssets.insert(albumData, at: 0) // 最近项目放在首位
                } else {
                    albumsWithAssets.append(albumData)
                }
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
        options.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced]
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        return PHAsset.fetchAssets(in: collection, options: options)
    }
    
    
    /// 根据 localIdentifier 获取相册
    func fetchAlbum(with localIdentifier: String) -> PHAssetCollection? {
        let fetchResult = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [localIdentifier], options: nil)
        return fetchResult.firstObject
    }
    
    /// 根据 localIdentifiers 数组获取所有 PHAssetCollection
    func fetchAlbum_v2(with localIdentifiers: [String]) -> [PHAssetCollection] {
        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
            return [] // 没有权限，直接返回空
        }
        
        let fetchResult = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: localIdentifiers, options: nil)
        
        // 将 fetchResult 转换为数组并返回
        var collections: [PHAssetCollection] = []
        fetchResult.enumerateObjects { (collection, _, _) in
            collections.append(collection)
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
            PhotoBackupQueueManager.photobackTransferQueue.async {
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
    }
     
    
    
    // 共享逻辑：加载用户已选的相册，并按传入的备份状态进行过滤
    private func fetchMediaItems(albums: [Album], withBackupStatuses backupStatuses: [MediaItemBackupStatus]?, completion: @escaping ([MediaItem],[MediaItem]) -> Void) {
        
        // 检查缓存是否存在，并根据是否需要状态过滤返回数据
        if !cachedMediaItems.isEmpty && !needToUpdateCache {
            print(message: "[fetchMediaItems] needToUpdateCache:\(needToUpdateCache) cachedMediaItems:\(cachedMediaItems.count)")
            
            // 这里直接放入异步线程进行过滤
            PhotoBackupQueueManager.photobackTransferQueue.async {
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
        PhotoBackupQueueManager.photobackTransferQueue.async {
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
    func mergeAndDeduplicateAssets(_ fetchResults: [PHFetchResult<PHAsset>]) -> [PHAsset] {
        var mergedAssets: [PHAsset] = []
        var seenIdentifiers = Set<String>() // 用于去重

        // 合并所有 fetchResults
        for fetchResult in fetchResults {
            fetchResult.enumerateObjects { asset, _, _ in
                if !seenIdentifiers.contains(asset.localIdentifier) {
                    seenIdentifiers.insert(asset.localIdentifier)
                    mergedAssets.append(asset)
                }
            }
        }

        // 保持最终数组按 creationDate 排序
        mergedAssets.sort { ($0.creationDate ?? Date()) > ($1.creationDate ?? Date()) }

        return mergedAssets
    }
    
    
    // 【初始化设置】初始化系统相册数据，并生成 cachedMediaItems, 并通过查询数据库对比，筛选出 unbackedMediaItems
    func initializeAllSystemAlbumMediaItems(selectedAlbums: [Album],
                                             completion: @escaping ([MediaItem]) -> Void) {
        // 1. 异步查询数据库，获取已备份的文件标识符
        DispatchQueue.global(qos: .userInitiated).async {            
            // 获取当前磁盘 ID
            guard let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId(), diskId != "-" else {
                print("[initializeAllSystemAlbumMediaItems] -- Invalid or missing diskId. Operation skipped.")
                DispatchQueue.main.async {
                    completion([]) // Early exit if diskId is invalid
                }
                return
            }
            
            var backedUpFileIdentifiers = Set<String>()
            do {
                let backedUpFileNames = try LXFileDAO.shared.fetchAllAssetIdentifiersFromDatabase(diskId: diskId)
                backedUpFileIdentifiers = Set(backedUpFileNames)
            } catch {
                print(message:"[initializeAllSystemAlbumMediaItems] Error fetching backed-up file identifiers: \(error)")
                DispatchQueue.main.async {
                    completion([])
                }
                return
            }
            
            print(message: "[initializeAllSystemAlbumMediaItems-fetchAllAssetIdentifiersFromDatabase] --diskId:\(diskId) backedUpFileIdentifiers:\(backedUpFileIdentifiers.count)")

            // 2.1 获取所有唯一的媒体标识符
            let selectedLocalAlbumIdentifiers = selectedAlbums.map { $0.localIdentifier }
            var uniqueAssetIdentifiers = Set<String>()
            let assetCollections = self.fetchAlbum_v2(with: selectedLocalAlbumIdentifiers)
            for assetCollection in assetCollections {
                let assets = PHAsset.fetchAssets(in: assetCollection, options: nil)
                assets.enumerateObjects { asset, _, _ in
                    uniqueAssetIdentifiers.insert(asset.localIdentifier)
                }
            }
            
            // 2.2. If cachedAlbumIdentifier exists, filter out the photos from that album
            // Retrieve the cached album's localIdentifier from MMKV
            let cachedAlbumIdentifier = LXAlbumBackupSetManager.shared.getCachedPhoneAlbumLocalIdentifier()
            if let cachedAlbumIdentifier = cachedAlbumIdentifier {
                var cachedAlbumAssetsIdentifiers = Set<String>()
                
                // Fetch assets from the album identified by cachedAlbumIdentifier
                let assetCollections = self.fetchAlbum_v2(with: [cachedAlbumIdentifier])
                for assetCollection in assetCollections {
                    let assets = PHAsset.fetchAssets(in: assetCollection, options: nil)
                    assets.enumerateObjects { asset, _, _ in
                        // Collect the local identifiers of assets in the cached album
                        cachedAlbumAssetsIdentifiers.insert(asset.localIdentifier)
                        
                    }
                }
                
                // Print the cached album's assets identifiers
                print(message: "[initializeAllSystemAlbumMediaItems]--Cached album assets identifiers: \(cachedAlbumAssetsIdentifiers.count)")
                
                // Filter out the photos in this album from uniqueAssetIdentifiers
                uniqueAssetIdentifiers.subtract(cachedAlbumAssetsIdentifiers)
            }
            
            // 3. 计算 unbackedIdentifiers
            let unbackedIdentifiers = uniqueAssetIdentifiers.subtracting(backedUpFileIdentifiers)

            // 4. 使用 unbackedIdentifiers 来获取并更新缓存媒体项的备份状态
            PhotoBackupQueueManager.photobackTransferQueue.async {
//                let assetCollections = self.fetchAlbum_v2(with: selectedLocalAlbumIdentifiers)
                let fetchResults = assetCollections.map { self.fetchAssetsResult(from: $0) }
                let uniqueAssets = self.mergeAndDeduplicateAssets(fetchResults)

                let cachedItemsDict = Dictionary(uniqueKeysWithValues: self.cachedMediaItems.map { ($0.asset?.localIdentifier ?? "", $0) })

                // 5. 遍历新获取的 assets，进行差量更新
                let updatedMediaItems = uniqueAssets.compactMap { asset -> MediaItem? in
                    let backupStatus: MediaItemBackupStatus = unbackedIdentifiers.contains(asset.localIdentifier) ? .unknown : .backupCompleted
                    var newItem: MediaItem

                    // 创建所有 MediaItem， 不过滤 backupFilterType
                    if let existingItem = cachedItemsDict[asset.localIdentifier] {
                        // 如果缓存中已存在该 asset，复用该 MediaItem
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

                // 7. 过滤 unbackedMediaItems，并根据 backupFilterType 筛选出照片或视频
                var unbackedMediaItems = updatedMediaItems.filter { $0.backupStatus != .backupCompleted }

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

                // 8. 返回 unbackedMediaItems，并完成回调
                DispatchQueue.main.async {
                    completion(unbackedMediaItems)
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
    
    func resetCancel() {
        isCancelled = false
        print("[LXPhotosAccess] Cancel operation reset.")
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
    func getThumbnailImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        DispatchQueue.global(qos: .utility).async {
            // 生成缓存键
            let cacheKey = "\(LXPhotoBackupManager.shared.safeFileName(asset: asset))-thumbnail"
            
            // 优先从缓存中获取
            if let cachedImage = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
                DispatchQueue.main.async {
                    completion(cachedImage)
                }
                return
            }
            
            // 未命中缓存，发起请求
            let scaledTargetSize = CGSize(width: targetSize.width * self.scaleFactor, height: targetSize.height * self.scaleFactor)
            let isVideo = asset.mediaType == .video
            
            self.requestImage(from: asset, targetSize: scaledTargetSize, deliveryMode: .highQualityFormat, contentMode: .aspectFill) { image in
                if let image = image {
                    // 缓存图片
                    DispatchQueue.global(qos: .background).async {
                        SDImageCache.shared.store(image, forKey: cacheKey, toDisk: true)
                    }
                    
                    // 更新页面
                    DispatchQueue.main.async {
                        completion(image)
                    }
                }
                else {
                    // 当前没有生成缩略图
                    DispatchQueue.main.async {
                        completion(UIImage(named: "listview_thumbImage_placeholder")) // 返回占位图

                    }
                }
                
            }
        }
    }

    // 获取高分辨率原始图片，适用于大图或全屏查看
    func getHighQualityImage(from asset: PHAsset, completion: @escaping (UIImage?) -> Void) {
        // 生成缓存键
        let cacheKey = "\(LXPhotoBackupManager.shared.safeFileName(asset: asset))-original"
        
        // 优先从缓存中获取
        if let cachedImage = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
            DispatchQueue.main.async {
                completion(cachedImage)
            }
            return
        }
        
        // 未命中缓存，发起请求
        requestImage(from: asset, targetSize: PHImageManagerMaximumSize, deliveryMode: .highQualityFormat, contentMode: .aspectFit) { image in
            if let image = image {
                // 缓存图片
                SDImageCache.shared.store(image, forKey: cacheKey, completion: nil)
            }
            completion(image)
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
        options.deliveryMode = .fastFormat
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
        
        // 移除缓存中的 MediaItem
        cachedMediaItems.removeAll { item in
            mediaItems.contains(where: { $0.asset?.localIdentifier == item.asset?.localIdentifier })
        }
        
        PHPhotoLibrary.shared().performChanges({
            // 尝试删除多个照片
            PHAssetChangeRequest.deleteAssets(assetsToDelete as NSArray)
        }) { success, error in
            DispatchQueue.main.async {
                if success {
                    print("Photos deleted successfully.")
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
            if let imgUrl = mediaItem.imgUrl {
                saveImageToAlbum(imageUrl: imgUrl, albumName: albumName, completion: completion)
            } else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 2, userInfo: [NSLocalizedDescriptionKey: "Image URL is missing"]))
            }
        case .MediaItem_livephoto:
            if let imgUrl = mediaItem.imgUrl, let videoUrl = mediaItem.videoUrl {
                saveLivePhotoToAlbum(imageUrl: imgUrl, videoUrl: videoUrl, albumName: albumName, completion: completion)
            } else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 3, userInfo: [NSLocalizedDescriptionKey: "Live photo resources are missing"]))
            }
        case .MediaItem_video:
            if let videoUrl = mediaItem.videoUrl {
                saveVideoToAlbum(videoUrl: videoUrl, albumName: albumName, completion: completion)
            } else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 4, userInfo: [NSLocalizedDescriptionKey: "Video URL is missing"]))
            }
        default:
            completion(false, NSError(domain: "LXPhotosAccess", code: 5, userInfo: [NSLocalizedDescriptionKey: "Unsupported media type"]))
        }
    }
    
    // 请求相册访问权限
    private func requestAuthorizationIfNeeded(completion: @escaping (PHAuthorizationStatus) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus()
        if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization { newStatus in
                completion(newStatus)
            }
        } else {
            completion(status)
        }
    }
    
    // 保存图片到系统相册
    private func saveImageToAlbum(imageUrl: URL, albumName: String = lexarAlbumName, completion: @escaping (Bool, Error?) -> Void) {
        requestAuthorizationIfNeeded { status in
            guard status == .authorized else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 1, userInfo: [NSLocalizedDescriptionKey: "No permission to access the photo library."]))
                return
            }
            
            // First, create or fetch the custom album
            self.createAlbumIfNeeded(albumName: albumName) { album in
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
        requestAuthorizationIfNeeded { status in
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
        requestAuthorizationIfNeeded { status in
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
        }) { success, error in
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
    
    // 统计相册中资源文件并去重，以及数量和所有文件大小totalSize
    func fetchUniqueAssetCountAndAssets(
        localIdentifiers: [String],
        pageCompletion: @escaping ([PHAsset], Bool, AssetDataState) -> Void,
        countCompletion: @escaping (Int) -> Void,
        sizeCalculationCompletion: @escaping (Int64) -> Void // New callback for size calculation
    ) {
        // Check photo library authorization
        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
            pageCompletion([], true,.unbacked)
            countCompletion(0)
            return
        }
        
        let options = PHFetchOptions()
        options.includeAllBurstAssets = false // 排除连拍照片
        
        var uniqueAssetIdentifiers = Set<String>() // Store unique asset identifiers
        
        // Fetch album collections and gather unique asset identifiers
        let assetCollections = self.fetchAlbum_v2(with: localIdentifiers)
        for assetCollection in assetCollections {
            guard !self.isCancelled else {
                print("[fetchUniqueAssetCountAndAssets] Cancelled during album collection fetch.")
                pageCompletion([], true,.unbacked)
                countCompletion(0)
                sizeCalculationCompletion(0)
                return
            }
            
            let assetsFetchResult = PHAsset.fetchAssets(in: assetCollection, options: options)
            
            assetsFetchResult.enumerateObjects { asset, _, _ in
                uniqueAssetIdentifiers.insert(asset.localIdentifier)
            }
        }
        
        // 从数据库中获取已备份的文件标识符
        let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() ?? "unknown"
        var backedUpFileIdentifiers = Set<String>()
        do {
            let backedUpFileNames = try LXFileDAO.shared.fetchAllAssetIdentifiersFromDatabase(diskId: diskId)
            backedUpFileIdentifiers = Set(backedUpFileNames)
        } catch {
            print("[fetchUniqueAssetCountAndAssets] Error fetching backed up file identifiers: \(error)")
        }
        
        // 获取 unbackedAssetIdentifiers
        let unbackedIdentifiers = uniqueAssetIdentifiers.subtracting(backedUpFileIdentifiers)

        // Use the unique identifiers to fetch assets directly
        let uniqueIdentifiersArray = Array(uniqueAssetIdentifiers)
        let totalAssetCount = unbackedIdentifiers.count
        countCompletion(totalAssetCount) // Trigger count completion with the unique count
        print("[fetchUniqueAssetCountAndAssets] totalAssetCount-\(uniqueIdentifiersArray.count) unbackedIdentifiers: \(unbackedIdentifiers.count) backedUpFileIdentifiers:\(backedUpFileIdentifiers.count) cachedMediaItems:\(self.cachedMediaItems.count)")
        
        
        // **Start size calculation as early as possible**
        DispatchQueue.global(qos: .userInitiated).async {
            var totalSize: Int64 = 0
            autoreleasepool {
                for identifier in unbackedIdentifiers {
                    guard !self.isCancelled else {
                        print("[fetchUniqueAssetCountAndAssets] Cancelled while estimating asset size.")
                        sizeCalculationCompletion(0)
                        return
                    }
                    
                    let assets = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
                    assets.enumerateObjects { asset, _, _ in
                        totalSize += LXPhotoBackupManager.shared.estimateAssetSize(asset)
                    }
                }
            }
            
            // Trigger size calculation completion on the main thread
            DispatchQueue.main.async {
                sizeCalculationCompletion(totalSize)
            }
        }

        // Fetch assets by unique identifiers in pages
//        let batchSize = self.DEFAULT_BATCH_SIZE
//        print("[fetchUniqueAssetCountAndAssets--batchStart] countCompletion-\(uniqueIdentifiersArray.count)")
//        for batchStart in stride(from: 0, to: uniqueIdentifiersArray.count, by: batchSize) {
//            guard !self.isCancelled else {
//                print("[fetchUniqueAssetCountAndAssets] Cancelled during pagination.")
//                pageCompletion([], true,unbackedIdentifiers)
//                return
//            }
//            
//            let batchIdentifiers = Array(uniqueIdentifiersArray[batchStart..<min(batchStart + batchSize, uniqueIdentifiersArray.count)])
//            
//            let options = PHFetchOptions()
//            options.includeAllBurstAssets = true // 确保包括连拍的所有照片
//            options.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced] // 包括本地和同步的照片
//            let batchAssets = PHAsset.fetchAssets(withLocalIdentifiers: batchIdentifiers, options: options)
//            
//            print("[fetchUniqueAssetCountAndAssets] -- batchIdentifiers.count: \(batchIdentifiers.count), batchAssets.count: \(batchAssets.count)")
//            
//            var assetsArray: [PHAsset] = []
//            batchAssets.enumerateObjects { asset, _, _ in
//                assetsArray.append(asset)
////                // Estimate size for each asset
////                totalSize += LXPhotoBackupManager.shared.estimateAssetSize(asset)
//            }
//            
//            print(message: "[fetchUniqueAssetCountAndAssets] -- assetsArray:\(assetsArray.count)")
//            
//            // Call page completion for each batch
//            let isLastBatch = (batchStart + batchSize >= uniqueIdentifiersArray.count)
//            pageCompletion(assetsArray, isLastBatch,unbackedIdentifiers)
//        }
        
        // 准备分页数据
        let backedIdentifiers = backedUpFileIdentifiers
        let unbackedIdentifiersArray = Array(unbackedIdentifiers)
        let backedIdentifiersArray = Array(backedIdentifiers)
        
        // 先处理待备份数据
        if unbackedIdentifiersArray.isEmpty {
            // 如果没有待备份数据，仍然触发回调，通知上层
            pageCompletion([], true, .unbacked)
        } else {
            processIdentifiers(unbackedIdentifiersArray, state: .unbacked, pageCompletion: pageCompletion)
        }
        
        // 处理已备份数据
        processIdentifiers(backedIdentifiersArray, state: .backed, pageCompletion: pageCompletion)
    }
    
    
    // 处理标识符数据
    func processIdentifiers(_ identifiers: [String], state: AssetDataState, pageCompletion: @escaping ([PHAsset], Bool, AssetDataState) -> Void) {
        let batchSize = self.DEFAULT_BATCH_SIZE
        print("[processIdentifiers--batchStart] countCompletion-\(identifiers.count) AssetDataState:\(state)")
        
        for batchStart in stride(from: 0, to: identifiers.count, by: batchSize) {
            guard !self.isCancelled else {
                print("[processIdentifiers] Cancelled during pagination.")
                pageCompletion([], true, state)
                return
            }
            
            let batchIdentifiers = Array(identifiers[batchStart..<min(batchStart + batchSize, identifiers.count)])
            
            let options = PHFetchOptions()
            options.includeAllBurstAssets = true // 确保包括连拍的所有照片
            options.includeAssetSourceTypes = [.typeUserLibrary, .typeiTunesSynced] // 包括本地和同步的照片
            let batchAssets = PHAsset.fetchAssets(withLocalIdentifiers: batchIdentifiers, options: options)
            
            print("[processIdentifiers] -- batchIdentifiers.count: \(batchIdentifiers.count), batchAssets.count: \(batchAssets.count) AssetDataState:\(state)")
            
            var assetsArray: [PHAsset] = []
            batchAssets.enumerateObjects { asset, _, _ in
                assetsArray.append(asset)
            }
            
            // Call page completion for each batch
            let isLastBatch = (batchStart + batchSize >= identifiers.count)
            pageCompletion(assetsArray, isLastBatch, state)
        }
    }
    
    // 获取所选相册的Asset,并生成Media,分页返回
    func fetchAlbumsWithSelectedAlbums_V2(
        albums: [Album],
        backupfilterType: FilterRuleType, // Add backup filter type parameter
        pageCompletion: @escaping ([MediaItem],[MediaItem],Bool) -> Void, // Paging callback
        completion: @escaping ([MediaItem]) -> Void, // Final data completion callback
        countCompletion: @escaping (Int) -> Void, // Total asset count callback
        sizeCalculationCompletion: @escaping (Int64) -> Void // New callback for size calculation
    ) {
        // 确认开启了相册权限
        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
            // 未开启权限时直接返回空
            pageCompletion([], [],true)
            completion([])
            countCompletion(0)
            return
        }
        
        resetCancel() // 每次调用前重置取消状态
        
//        var cachedMediaItems: [MediaItem] = []
        var processedAssets = Set<String>()
        
        func handleBatchCompletion(mediaItems: [MediaItem], isLastBatch: Bool, assetDataState: AssetDataState) {
            if isCancelled {
                print("[fetchAlbumsWithSelectedAlbums_V2] Cancelled during batch processing.")
                completion([]) // 返回空结果，终止任务
                return
            }

            print(message:"[fetchAlbumsWithSelectedAlbums_V2-handleBatchCompletion--before] mediaItems:\(mediaItems.count) assetDataState:\(assetDataState) cachedMediaItems:\(cachedMediaItems.count)")
            
            cachedMediaItems.append(contentsOf: mediaItems)
            // 分批更新 cachedMediaItems
            mergeMediaItemsIntoCachedSource(with: mediaItems)
            
            print(message:"[fetchAlbumsWithSelectedAlbums_V2-handleBatchCompletion--after] mediaItems:\(mediaItems.count) assetDataState:\(assetDataState) cachedMediaItems:\(cachedMediaItems.count)")
            
            // 只返回待备份的mediaItems
//            if assetDataState == .unbacked && mediaItems.count > 0 {
//                // 切换到更高优先级的队列，避免阻塞主备份队列
//                DispatchQueue.global(qos: .default).async {
//                    pageCompletion(mediaItems,self.cachedMediaItems, isLastBatch)
//                }
//            }
            
            if assetDataState == .unbacked {
                // 判断是否是最后一批任务并且没有待备份的文件
                if isLastBatch && mediaItems.isEmpty {
                    DispatchQueue.global(qos: .default).async {
                        pageCompletion(mediaItems, self.cachedMediaItems, isLastBatch)
                    }
                } else if mediaItems.count > 0 {
                    // 切换到更高优先级的队列，避免阻塞主备份队列
                    DispatchQueue.global(qos: .default).async {
                        pageCompletion(mediaItems, self.cachedMediaItems, isLastBatch)
                    }
                }
            }
        
            // 备份完成的数据最后一页处理完，返回才是所有数据处理完
            if assetDataState == .backed && isLastBatch {
                print("[fetchAlbumsWithSelectedAlbums_V2] cachedMediaItems.count:\(cachedMediaItems.count).")
                completion(cachedMediaItems)
            }
        }
        
        PhotoBackupQueueManager.photobackTransferQueue.async {
            let localIdentifiers = albums.map { $0.localIdentifier }
            
            // Fetch total count of assets and notify with countCompletion
            self.fetchUniqueAssetCountAndAssets(
                localIdentifiers: localIdentifiers,
                pageCompletion: {[weak self] assets, isLastBatch ,assetDataState in
                    guard let self = self else { return }
                    
                    // 检查取消状态
                    if self.isCancelled {
                        print("[fetchUniqueAssetCountAndAssets] Cancelled during page fetch.")
                        
                        // 终止分页并通知调用方任务已取消
                        completion([])
                        return
                    }
                    
                    print(message: "[fetchUniqueAssetCountAndAssets] assetDataState:\(assetDataState) assets:\(assets.count)")
                    
                    let mediaItems = assets.compactMap { asset -> MediaItem? in
                        if processedAssets.contains(asset.localIdentifier) {
                            print("[fetchUniqueAssetCountAndAssets]--相同localIdentifier :\(asset.localIdentifier)")
                            return nil
                        }
                        
                        let resources = PHAssetResource.assetResources(for: asset)
//                        
//                        // Ensure all resources are locally available
//                        // iClound 的图片会在系统最近添加的相册里展示，但是备份的时候找不到原图，所以这里要剔除。最终展示在扫描后的结果中的图片可能比相册中展示的个数要少
                        guard resources.allSatisfy({ $0.value(forKey: "locallyAvailable") as? Bool != false }) else {
                            print("[fetchUniqueAssetCountAndAssets]-- not locallyAvailable，不在本地，不能备份.")
                            return nil
                        }
                        
                        let mediaItemType = LXPhotosAccess.getAssetType(asset: asset)
                        
                        // Filter media items based on backup rules
                        switch backupfilterType {
                        case .rule_photo where mediaItemType != .MediaItem_image && mediaItemType != .MediaItem_livephoto:
                            return nil // Exclude non-photo and non-livephoto items
                        case .rule_video where mediaItemType != .MediaItem_video:
                            return nil // Exclude non-video items
                        case .rule_photo_video:
                            break // Include all types for rule_photo_video
                        default:
                            break
                        }
                        
                        // 实始化mediaItem
                        let mediaItem = MediaItem(
                            asset: asset,
                            imgUrl: URL(string: "-"),
                            creationDate: asset.creationDate ?? Date(),
                            mediaItemType: mediaItemType,
                            backupStatus: assetDataState == .unbacked ? .unknown : .backupCompleted
                        )
                        
                        processedAssets.insert(asset.localIdentifier)
                        return mediaItem
                    }
                    
                    // Process each batch of media items
                    handleBatchCompletion(mediaItems: mediaItems, isLastBatch: isLastBatch,assetDataState: assetDataState)
                },
                countCompletion: countCompletion, // Provide total count through countCompletion
                sizeCalculationCompletion: { totalSize in
                    // TODO:Comic 先不放到主线程
                    sizeCalculationCompletion(totalSize)
                }
            )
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
