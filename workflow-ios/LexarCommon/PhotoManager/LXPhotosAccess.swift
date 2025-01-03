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
    case pending // 未开自动备份
    case backupCompleted // 备份完成
    case backupFailed // 备份失败
}

class LXPhotosAccess {
    static let shared = LXPhotosAccess()
    private let imageManager = PHCachingImageManager()
    
    // 保存到系统相册名
    static let lexarAlbumName = "Lexar"
    
    // 定义一个全局常量作为批次大小
    let DEFAULT_BATCH_SIZE = 500
    
    // 缓存媒体数据
    private var cachedMediaItems: [MediaItem] = []
    private var needToUpdateCache: Bool = false
    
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
            let assets = fetchAssets(in: album)
            var albumData = Album(title: album.localizedTitle ?? "-", localIdentifier: album.localIdentifier, select: false)
            if assets.count > 0 {
                if isRecentsAlbum(album) {
                    albumData.select = true
                    if albumsWithAssets.count > 0 {
                        albumsWithAssets.insert(albumData, at: 0)
                    } else {
                        albumsWithAssets.append(albumData)
                    }
                } else {
                    albumsWithAssets.append(albumData)
                }
            }
        }
        return albumsWithAssets
    }
    
    func fetchAssets(in collection: PHAssetCollection) -> [PHAsset] {
        var assets: [PHAsset] = []
        
        let options = PHFetchOptions()
        // 只获取本地的资源（不包括 iCloud 和共享相册）
        options.includeAssetSourceTypes = [.typeUserLibrary]
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)] // 按时间倒序
        
        let fetchResult = PHAsset.fetchAssets(in: collection, options: options)
        fetchResult.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }
        
        return assets
    }
    
    /// 根据 localIdentifier 获取 PHAssetCollection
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
    func fetchAlbumsWithSelectedAlbums(albums: [Album], completion: @escaping ([MediaItem]) -> Void) {
        // 调用共享逻辑来加载相册数据，但不进行状态过滤
        fetchMediaItems(albums: albums, withBackupStatuses: nil, completion: completion)
    }
    
    // 新增方法：加载用户已选的相册，并按传入的备份状态进行过滤
    func fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(albums: [Album], withBackupStatuses backupStatuses: [MediaItemBackupStatus]? = nil, completion: @escaping ([MediaItem]) -> Void) {
        // 调用共享逻辑来加载相册数据，并按状态过滤
        fetchMediaItems(albums: albums, withBackupStatuses: backupStatuses, completion: completion)
    }
    
    // 共享逻辑：加载用户已选的相册，并按传入的备份状态进行过滤
    private func fetchMediaItems(albums: [Album], withBackupStatuses backupStatuses: [MediaItemBackupStatus]?, completion: @escaping ([MediaItem]) -> Void) {
        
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
                    completion(filteredItems)
                }
            }
            return
        }
        
        // 如果缓存无效或需要更新，则从头加载媒体项
        PhotoBackupQueueManager.photobackTransferQueue.async {
//            var mediaItems: [MediaItem] = []
//            var processedAssets = Set<String>() // Set to track processed assets to avoid duplicates
//            
//            for album in albums {
//                guard let assetCollection = self.fetchAlbum(with: album.localIdentifier) else { continue }
//                let assets = self.fetchAssets(in: assetCollection)
//                
//                for item in assets {
//                    // Check if the asset has already been processed
//                    if !processedAssets.contains(item.localIdentifier) {
//                        // Check if the asset is locally available (i.e., not stored in iCloud)
//                        let resources = PHAssetResource.assetResources(for: item)
//                        if !resources.contains(where: { $0.value(forKey: "locallyAvailable") as? Bool == false }) {
//                            // The asset is available locally, proceed to create a MediaItem
//                            let mediaItem = MediaItem(
//                                asset: item,
//                                imgUrl: URL(string: "-"),
//                                creationDate: item.creationDate ?? Date(),
//                                mediaItemType: LXPhotosAccess.getAssetType(asset: item)
//                            )
//                            
//                            mediaItems.append(mediaItem)
//                            processedAssets.insert(item.localIdentifier)
//                        } else {
//                            print("Asset--[locallyAvailable] \(item.localIdentifier) is only available on iCloud and cannot be backed up.")
//                        }
//                        
//                    }
//                }
//                
//            }
//            
//            // 更新缓存：仅缓存完整的、未过滤的原始媒体项
//            self.cachedMediaItems = mediaItems
//            self.needToUpdateCache = false
//            
//            // 异步处理过滤操作
//            let filteredItems: [MediaItem]
//            if let statuses = backupStatuses, !statuses.isEmpty {
//                // 只有当 backupStatuses 存在且非空时才进行过滤
//                filteredItems = mediaItems.filter { statuses.contains($0.backupStatus) }
//            } else {
//                // 如果 backupStatuses 为 nil 或为空，返回所有的媒体项
//                filteredItems = mediaItems
//            }
            
            let assetCollections = self.fetchAlbum_v2(with: albums.map { $0.localIdentifier })
            let allAssets = assetCollections.map { self.fetchAssets(in: $0) } // 获取所有有序 assets
            
            // 合并排序并去重
            let uniqueAssets = self.mergeAndDeduplicateAssets(allAssets)
            
            // 转换为 MediaItem
            let mediaItems = uniqueAssets.map { asset in
                MediaItem(
                    asset: asset,
                    imgUrl: URL(string: "-"),
                    creationDate: asset.creationDate ?? Date(),
                    mediaItemType: LXPhotosAccess.getAssetType(asset: asset)
                )
            }
            
            // 缓存数据
            self.cachedMediaItems = mediaItems
            self.needToUpdateCache = false
            
            // 根据状态过滤
            let filteredItems: [MediaItem]
            if let statuses = backupStatuses, !statuses.isEmpty {
                // 只有当 backupStatuses 存在且非空时才进行过滤
                filteredItems = mediaItems.filter { statuses.contains($0.backupStatus) }
            } else {
                // 如果 backupStatuses 为 nil 或为空，返回所有的媒体项
                filteredItems = mediaItems
            }

            // 过滤完成后，在主线程中调用 completion 返回数据
            DispatchQueue.main.async {
                completion(filteredItems)
            }
        }
    }
    
    
    /// 合并多个有序数组并去重
    func mergeAndDeduplicateAssets(_ arrays: [[PHAsset]]) -> [PHAsset] {
        var mergedAssets: [PHAsset] = []
        var seenIdentifiers = Set<String>() // 用于去重
        
        // 合并所有数组
        for array in arrays {
            for asset in array {
                if !seenIdentifiers.contains(asset.localIdentifier) {
                    seenIdentifiers.insert(asset.localIdentifier)
                    mergedAssets.append(asset)
                }
            }
        }
        
        // 保持最终数组按 creationDate 排序（如果单个数组已排序，只需一次全局排序）
        mergedAssets.sort { ($0.creationDate ?? Date()) > ($1.creationDate ?? Date()) }
        
        return mergedAssets
    }
    
    // 强制更新缓存
    func forceUpdateCache() {
        needToUpdateCache = true
    }
    
    // 清除缓存的方法
    func clearCache() {
        cachedMediaItems.removeAll()
        needToUpdateCache = false
    }
    
    
    // 关闭访问并取消
    func cancel() {

    }
    
    // 获取所有相册
    private func fetchAllAlbums() -> [PHAssetCollection] {
        var albums: [PHAssetCollection] = []
        let smartAlbums = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .smartAlbumUserLibrary, options: nil)
        smartAlbums.enumerateObjects { collection, _, _ in
            albums.append(collection)
        }
        
        let userAlbums = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: nil)
        userAlbums.enumerateObjects { collection, _, _ in
            albums.append(collection)
        }
        
        return albums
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
        
        imageManager.requestImage(for: asset, targetSize: targetSize, contentMode: contentMode, options: options) { image, _ in
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }

    // 获取低分辨率缩略图，适用于列表显示，使用 UIScreen.main.scale 调整缩略图尺寸
    func getThumbnailImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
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
            let scaleFactor = UIScreen.main.scale
            let scaledTargetSize = CGSize(width: targetSize.width * scaleFactor, height: targetSize.height * scaleFactor)
            
            self.requestImage(from: asset, targetSize: scaledTargetSize, deliveryMode: .highQualityFormat, contentMode: .aspectFill) { image in
                if let image = image {
                    // 缓存图片
                    SDImageCache.shared.store(image, forKey: cacheKey, completion: nil)
                }
                DispatchQueue.main.async {
                    completion(image)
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
        
        let scaleFactor = UIScreen.main.scale
        let scaledTargetSize = CGSize(width: targetSize.width * scaleFactor, height: targetSize.height * scaleFactor)
        
        imageManager.requestLivePhoto(for: asset, targetSize: scaledTargetSize, contentMode: .aspectFit, options: options) { livePhoto, info in
            DispatchQueue.main.async {
                completion(livePhoto, info)
            }
        }
    }
    
    func getVideo(from asset: PHAsset, completion: @escaping (AVAsset?, AVAudioMix?, [AnyHashable : Any]?) -> Void) {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .automatic
        options.isNetworkAccessAllowed = false  // 不允许网络获取，如果视频未在设备上
        
        imageManager.requestAVAsset(forVideo: asset, options: options) { avAsset, audioMix, info in
            DispatchQueue.main.async {
                completion(avAsset, audioMix, info)
            }
        }
    }
    
    func fetchAndStoreAllAssets(completion: @escaping ([PHAsset]) -> Void) {
        var allAssets: [PHAsset] = []
        
        // A set to keep track of already processed asset localIdentifiers
        var processedAssets = Set<String>()
        
        // Get all albums
        let allAlbums = fetchAllAlbums()
        
        // Iterate through each album
        for album in allAlbums {
            let assets = fetchAssets(in: album)
            
            // Iterate through each asset in the album
            for asset in assets {
                // Check if the asset's localIdentifier has already been processed
                if !processedAssets.contains(asset.localIdentifier) {
                    // Add the asset to the allAssets array
                    allAssets.append(asset)
                    
                    // Mark the asset as processed by adding its localIdentifier to the set
                    processedAssets.insert(asset.localIdentifier)
                }
            }
        }
        
        // Store all unique PHAssets' localIdentifiers
        storeAllSystemAssets(allAssets)
        
        // Completion callback with unique assets
        completion(allAssets)
    }
    
    // 存储所有 PHAsset 的 localIdentifier 用于后续比对
    private func storeAllSystemAssets(_ assets: [PHAsset]) {
        let assetIdentifiers = assets.map { $0.localIdentifier }
        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
        
        // Encode the array into JSON before storing
        if let jsonData = try? JSONEncoder().encode(assetIdentifiers),
           let jsonString = String(data: jsonData, encoding: .utf8) {
            mmkv.set(jsonString, forKey: Module_FilesManager_keys.k_photos_all_system_assets)
        }
    }
    
    // 读取存储的 PHAsset localIdentifier 用于对比
    private func getAllSystemStoredAssets() -> [String]? {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
        
        // Retrieve the JSON string
        if let jsonString = mmkv.string(forKey: Module_FilesManager_keys.k_photos_all_system_assets),
           let jsonData = jsonString.data(using: .utf8) {
            // Decode the JSON string into an array of Strings
            if let assetIdentifiers = try? JSONDecoder().decode([String].self, from: jsonData) {
                return assetIdentifiers
            }
        }
        return nil
    }
    
    
    // MARK: -- 操作系统相册方法
    // 删除系统相册中多个资源
    func deletePhotos(assets: [PHAsset], completion: @escaping (Bool, Error?) -> Void) {
        PHPhotoLibrary.shared().performChanges({
            // 尝试删除多个照片
            PHAssetChangeRequest.deleteAssets(assets as NSArray)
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
    
    // 获取指定名称的相册
//    private func fetchAlbum(named: String) -> PHAssetCollection? {
//        let fetchOptions = PHFetchOptions()
//        fetchOptions.predicate = NSPredicate(format: "title = %@", named)
//        let fetchResult = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: fetchOptions)
//        return fetchResult.firstObject
//    }
    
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
    

    // Method to create an album if it doesn't exist
    private func createAlbumIfNeeded(albumName: String, completion: @escaping (PHAssetCollection?) -> Void) {
        // Fetch the album if it already exists
        let fetchOptions = PHFetchOptions()
        fetchOptions.predicate = NSPredicate(format: "title = %@", albumName)
        
        let collection = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: fetchOptions)
        if let album = collection.firstObject {
            // Album already exists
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
                completion(fetchResult.firstObject)
            } else {
                completion(nil)
            }
        }
    }
    
    //MARK:-- 分页优化
    // 调整后的 fetchAssetsFromAlbums_v2 方法
//    func fetchAssetsFromAlbums_v2(
//        localIdentifiers: [String],
//        pageCompletion: @escaping ([PHAsset], Bool) -> Void
//    ) {
//        // 检查照片库权限
//        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
//        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
//            // 如果没有权限，直接调用回调返回空数组
//            pageCompletion([], true)
//            return
//        }
//        
//        DispatchQueue.global(qos: .userInitiated).async {
//            var allAssets: [PHAsset] = []
//            var currentBatch: [PHAsset] = []
//            var processedAssets = Set<String>() // 用于去重的 Set
//            var isLastBatch = false
//
//            // 使用 fetchAlbum_v2 一次性获取所有相册
//            let assetCollections = self.fetchAlbum_v2(with: localIdentifiers)
//            
//            
//            // 遍历所有相册集合
//            for assetCollection in assetCollections {
//                let assets = self.fetchAssets(in: assetCollection)
//                
//                // 遍历相册中的所有资源
//                for asset in assets {
//                    // 跳过重复的资源
//                    if processedAssets.contains(asset.localIdentifier) {
//                        continue
//                    }
//                    
//                    // 标记此资源已处理
//                    processedAssets.insert(asset.localIdentifier)
//                    currentBatch.append(asset)
//
//                    // 如果当前批次达到 DEFAULT_BATCH_SIZE，调用 pageCompletion 回调并清空当前批次
//                    if currentBatch.count >= self.DEFAULT_BATCH_SIZE {
//                        isLastBatch = false
//                        pageCompletion(currentBatch, isLastBatch)
//                        currentBatch.removeAll()
//                    }
//                }
//            }
//
//            // 处理剩余未满批次的数据
//            if !currentBatch.isEmpty {
//                isLastBatch = true
//                pageCompletion(currentBatch, isLastBatch)
//            }
//        }
//    }
    
//    func fetchAssetsFromAlbums_v2(
//        localIdentifiers: [String],
//        pageCompletion: @escaping ([PHAsset], Bool) -> Void,
//        countCompletion: @escaping (Int) -> Void // New parameter for total asset count
//    ) {
//        // Check photo library authorization
//        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
//        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
//            // If unauthorized, directly call back with empty data
//            pageCompletion([], true)
//            countCompletion(0)
//            return
//        }
//        
//        PhotoBackupQueueManager.photobackTransferQueue.async {
//            var allAssets: [PHAsset] = []
//            var currentBatch: [PHAsset] = []
//            var processedAssets = Set<String>() // Set to track processed assets
//            var isLastBatch = false
//            var totalAssetCount = 0 // Variable to hold total asset count
//            
//            // Fetch all album collections at once
//            let assetCollections = self.fetchAlbum_v2(with: localIdentifiers)
//            
//            // Use the system API to count all assets in the specified albums
//            for assetCollection in assetCollections {
//                let assetsFetchResult = PHAsset.fetchAssets(in: assetCollection, options: nil)
//                totalAssetCount += assetsFetchResult.count // Accumulate asset count
//            }
//            
//            // Trigger countCompletion immediately with the total count
//            countCompletion(totalAssetCount)
//            
//            // Use the system API to count all assets in the specified albums
//            for assetCollection in assetCollections {
//                let assetsFetchResult = PHAsset.fetchAssets(in: assetCollection, options: nil)
//                
//                // Iterate through assets within each album
//                assetsFetchResult.enumerateObjects { asset, _, _ in
//                    // Skip duplicates
//                    if processedAssets.contains(asset.localIdentifier) {
//                        return
//                    }
//                    
//                    // Mark this asset as processed
//                    processedAssets.insert(asset.localIdentifier)
//                    currentBatch.append(asset)
//
//                    // If the batch reaches the DEFAULT_BATCH_SIZE, trigger the pageCompletion callback
//                    if currentBatch.count >= self.DEFAULT_BATCH_SIZE {
//                        isLastBatch = false
//                        pageCompletion(currentBatch, isLastBatch)
//                        currentBatch.removeAll()
//                    }
//                }
//            }
//            
//            // Handle any remaining assets in the batch
//            if !currentBatch.isEmpty {
//                isLastBatch = true
//                pageCompletion(currentBatch, isLastBatch)
//            }
//        }
//    }
    
    // 统计相册中文件的数量
    func fetchUniqueAssetCountAndAssets(
        localIdentifiers: [String],
        pageCompletion: @escaping ([PHAsset], Bool) -> Void,
        countCompletion: @escaping (Int) -> Void,
        sizeCalculationCompletion: @escaping (Int64) -> Void // New callback for size calculation
    ) {
        // Check photo library authorization
        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
            pageCompletion([], true)
            countCompletion(0)
            return
        }
        
        var uniqueAssetIdentifiers = Set<String>() // Store unique asset identifiers
        
        // Fetch album collections and gather unique asset identifiers
        let assetCollections = self.fetchAlbum_v2(with: localIdentifiers)
        for assetCollection in assetCollections {
            let assetsFetchResult = PHAsset.fetchAssets(in: assetCollection, options: nil)
            assetsFetchResult.enumerateObjects { asset, _, _ in
                uniqueAssetIdentifiers.insert(asset.localIdentifier)
            }
        }
        
        // Use the unique identifiers to fetch assets directly
        let uniqueIdentifiersArray = Array(uniqueAssetIdentifiers)
        let totalAssetCount = uniqueIdentifiersArray.count
        countCompletion(totalAssetCount) // Trigger count completion with the unique count
        
        // Fetch assets by unique identifiers in pages
        var totalSize: Int64 = 0
        let batchSize = self.DEFAULT_BATCH_SIZE
        for batchStart in stride(from: 0, to: uniqueIdentifiersArray.count, by: batchSize) {
            let batchIdentifiers = Array(uniqueIdentifiersArray[batchStart..<min(batchStart + batchSize, uniqueIdentifiersArray.count)])
            let batchAssets = PHAsset.fetchAssets(withLocalIdentifiers: batchIdentifiers, options: nil)
            
            var assetsArray: [PHAsset] = []
            batchAssets.enumerateObjects { asset, _, _ in
                assetsArray.append(asset)
                // Estimate size for each asset
                totalSize += LXPhotoBackupManager.shared.estimateAssetSize(asset)
            }
            
            print(message: "[fetchUniqueAssetCountAndAssets] -- assetsArray:\(assetsArray.count) totalSize:\(totalSize)")
            
            // Call page completion for each batch
            let isLastBatch = (batchStart + batchSize >= uniqueIdentifiersArray.count)
            pageCompletion(assetsArray, isLastBatch)
        }
        
        //TODO:Comic  DispatchQueue.main.async
        sizeCalculationCompletion(totalSize)
        
    }
    
//    
//    func fetchUniqueAssetCountAndAssets_V3(
//        localIdentifiers: [String],
//        pageCompletion: @escaping ([PHAsset], Bool, Int64) -> Void, // Adding totalSize to completion
//        countCompletion: @escaping (Int) -> Void
//    ) {
//        // Check photo library authorization
//            guard PHPhotoLibrary.authorizationStatus() == .authorized || PHPhotoLibrary.authorizationStatus() == .limited else {
//                pageCompletion([], true, 0)
//                countCompletion(0)
//                return
//            }
//
//            var uniqueAssetIdentifiers = Set<String>() // To store unique asset identifiers
//            var totalSize: Int64 = 0
//
//            // Fetch album collections and gather unique asset identifiers
//            let assetCollections = self.fetchAlbum_v2(with: localIdentifiers)
//            
//            // 1. Cache assets from all collections
//            var allAssets: [PHAsset] = []
//            for assetCollection in assetCollections {
//                let assetsFetchResult = PHAsset.fetchAssets(in: assetCollection, options: nil)
//                assetsFetchResult.enumerateObjects { asset, _, _ in
//                    uniqueAssetIdentifiers.insert(asset.localIdentifier)
//                    allAssets.append(asset)
//                }
//            }
//
//            // 2. Cache assets to avoid re-fetching
//            let uniqueIdentifiersArray = Array(uniqueAssetIdentifiers)
//            countCompletion(uniqueIdentifiersArray.count)
//
//            // 3. Process assets in batches (Optimized approach for batching)
//            let batchSize = self.DEFAULT_BATCH_SIZE
//            for batchStart in stride(from: 0, to: uniqueIdentifiersArray.count, by: batchSize) {
//                let batchIdentifiers = Array(uniqueIdentifiersArray[batchStart..<min(batchStart + batchSize, uniqueIdentifiersArray.count)])
//                let batchAssets = allAssets.filter { asset in
//                    batchIdentifiers.contains(asset.localIdentifier)
//                }
//
//                var assetsArray: [PHAsset] = []
//                let syncQueue = DispatchQueue(label: "com.example.assetsSyncQueue")
//
//                DispatchQueue.concurrentPerform(iterations: batchAssets.count) { index in
//                    let asset = batchAssets[index]
//                    
//                    // Synchronize access to assetsArray
//                    syncQueue.sync {
//                        assetsArray.append(asset)
//                        totalSize += LXPhotoBackupManager.shared.estimateAssetSize(asset)
//                    }
//                }
//
//                // Call page completion for each batch
//                let isLastBatch = (batchStart + batchSize >= uniqueIdentifiersArray.count)
//                pageCompletion(assetsArray, isLastBatch, totalSize)
//            }
//    }
    
    
    // 调整后的 fetchAlbumsWithSelectedAlbums_V2 方法
//    func fetchAlbumsWithSelectedAlbums_V2(
//        albums: [Album],
//        backupfilterType: FilterRuleType, // Add backup filter type parameter
//        pageCompletion: @escaping ([MediaItem], Bool) -> Void, // 分页回调
//        completion: @escaping ([MediaItem]) -> Void // 最终数据完成回调
//    ) {
//        // 检查照片库权限
//        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
//        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
//            // 如果没有权限，直接调用回调返回空数组
//            pageCompletion([], true)
//            completion([])
//            return
//        }
//        
//        var cachedMediaItems: [MediaItem] = []
//        var processedAssets = Set<String>()
//   
//        func handleBatchCompletion(mediaItems: [MediaItem], isLastBatch: Bool) {
//            cachedMediaItems.append(contentsOf: mediaItems)
//            
//            // 调用分页回调，将每一批分页数据返回出去
//            pageCompletion(mediaItems, isLastBatch)
//
//            // 如果是最后一批数据，调用最终的 completion 回调
//            if isLastBatch {
//                completion(cachedMediaItems)
//            }
//        }
//
//        DispatchQueue.global(qos: .userInitiated).async {
//            let localIdentifiers = albums.map { $0.localIdentifier }
//            self.fetchAssetsFromAlbums_v2(localIdentifiers: localIdentifiers) { assets, isLastBatch in
//                let mediaItems = assets.compactMap { asset -> MediaItem? in
//                    if processedAssets.contains(asset.localIdentifier) {
//                        return nil
//                    }
//
//                    let resources = PHAssetResource.assetResources(for: asset)
////                    if resources.contains(where: { $0.value(forKey: "locallyAvailable") as? Bool == false }) {
////                        return nil
////                    }
//                    
//                    guard resources.allSatisfy({ $0.value(forKey: "locallyAvailable") as? Bool != false }) else {
//                        return nil
//                    }
//
//                    let mediaItemType = LXPhotosAccess.getAssetType(asset: asset)
//                    
//                    // Filter media items based on the new backup rules
//                    switch backupfilterType {
//                    case .rule_photo where mediaItemType != .MediaItem_image && mediaItemType != .MediaItem_livephoto:
//                        // Skip non-photo and non-livephoto items when rule_photo is active
//                        return nil
//                    case .rule_video where mediaItemType != .MediaItem_video:
//                        // Skip non-video items when rule_video is active
//                        return nil
//                    case .rule_photo_video:
//                        break // Include all types for rule_photo_video
//                    default:
//                        break
//                    }
//                    
//                    let mediaItem = MediaItem(
//                        asset: asset,
//                        imgUrl: URL(string: "-"),
//                        creationDate: asset.creationDate ?? Date(),
//                        mediaItemType: mediaItemType
//                    )
//                    
//                    processedAssets.insert(asset.localIdentifier)
//                    return mediaItem
//                }
//                
//                handleBatchCompletion(mediaItems: mediaItems, isLastBatch: isLastBatch)
//            }
//        }
//    }
    
    func fetchAlbumsWithSelectedAlbums_V2(
        albums: [Album],
        backupfilterType: FilterRuleType, // Add backup filter type parameter
        pageCompletion: @escaping ([MediaItem], Bool) -> Void, // Paging callback
        completion: @escaping ([MediaItem]) -> Void, // Final data completion callback
        countCompletion: @escaping (Int) -> Void, // Total asset count callback
        sizeCalculationCompletion: @escaping (Int64) -> Void // New callback for size calculation
    ) {
        // 确认开启了相册权限
        let authorizationStatus = PHPhotoLibrary.authorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .limited else {
            // 未开启权限时直接返回空
            pageCompletion([], true)
            completion([])
            countCompletion(0)
            return
        }
        
        var cachedMediaItems: [MediaItem] = []
        var processedAssets = Set<String>()
        
        func handleBatchCompletion(mediaItems: [MediaItem], isLastBatch: Bool) {
            cachedMediaItems.append(contentsOf: mediaItems)
            
            // Call pageCompletion to return each batch of data
            pageCompletion(mediaItems, isLastBatch)
            
            // If this is the last batch, call final completion
            if isLastBatch {
                completion(cachedMediaItems)
            }
        }
        
        PhotoBackupQueueManager.photobackTransferQueue.async {
            let localIdentifiers = albums.map { $0.localIdentifier }
            
            // Fetch total count of assets and notify with countCompletion
            self.fetchUniqueAssetCountAndAssets(
                localIdentifiers: localIdentifiers,
                pageCompletion: { assets, isLastBatch in
                    let mediaItems = assets.compactMap { asset -> MediaItem? in
                        if processedAssets.contains(asset.localIdentifier) {
                            return nil
                        }
                        
                        let resources = PHAssetResource.assetResources(for: asset)
                        
                        // Ensure all resources are locally available
                        guard resources.allSatisfy({ $0.value(forKey: "locallyAvailable") as? Bool != false }) else {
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
                        
                        let mediaItem = MediaItem(
                            asset: asset,
                            imgUrl: URL(string: "-"),
                            creationDate: asset.creationDate ?? Date(),
                            mediaItemType: mediaItemType
                        )
                        
                        processedAssets.insert(asset.localIdentifier)
                        return mediaItem
                    }
                    
                    print(message: "[handleBatchCompletion] -- assetsArray:\(mediaItems.count)")
                    // Process each batch of media items
                    handleBatchCompletion(mediaItems: mediaItems, isLastBatch: isLastBatch)
                },
                countCompletion: countCompletion, // Provide total count through countCompletion
                sizeCalculationCompletion: { totalSize in
                    // TODO:Comic 先不放到主线程
                    sizeCalculationCompletion(totalSize)
                }
            )
        }
    }
}
