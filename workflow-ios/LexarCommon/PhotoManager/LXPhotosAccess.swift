//
//  LXPhotosAccess.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import Photos
import UIKit
import MMKV

struct Album: Codable {
    let title: String
    let localIdentifier: String
    var select: Bool
}

//struct MediaItem {
//    let asset: PHAsset?
//    let imgUrl: URL?
//    let creationDate: Date
//    var isSelected: Bool = false
//    var videoUrl: URL?
//    var videoDuration: Double = 0.0
//    var mediaItemType: MediaItemType?
//   
//    // 新增变量，用于存储媒体项的备份状态
//    var backupStatus: MediaItemBackupStatus = .unknown
//    
//    mutating func updateBackupStatus(_ newStatus: MediaItemBackupStatus) {
//        self.backupStatus = newStatus
//    }
//}

struct MediaSection {
    let title: String  // "YYYY-MM-DD" 或其他分组方式
    var items: [MediaItem]
}

enum MediaItemType {
    case MediaItem_unknow
    case MediaItem_image
    case MediaItem_livephoto
    case MediaItem_video
    case MediaItem_audio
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
    
    // 定义相册名常量
    static let lexarAlbumName = "Lexar"
    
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
    
    /// 获取collection的 assets
    func fetchAssets(in collection: PHAssetCollection) -> [PHAsset] {
        var assets: [PHAsset] = []
        
        let fetchResult = PHAsset.fetchAssets(in: collection, options: nil)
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
        
//    // 方法：加载用户已选的相册，如果有缓存则使用缓存，同时判断是否需要刷新缓存
//    func fetchAlbumsWithSelectedAlbums(albums: [Album], completion: @escaping ([MediaItem]) -> Void) {
//        // 如果缓存存在且有效，且不需要更新缓存，则直接返回缓存
//        if !cachedMediaItems.isEmpty && !needToUpdateCache {
//            completion(cachedMediaItems)
//            return
//        }
//        
//        // 如果需要更新缓存或缓存不存在，开始加载相册数据
//        DispatchQueue.global(qos: .userInitiated).async {
//            var mediaItems: [MediaItem] = []
//            var processedAssets = Set<String>() // Set to track processed assets to avoid duplicates
//            
//            for album in albums {
//                guard let assetCollection = self.fetchAlbum(with: album.localIdentifier) else { continue }
//                let assets = self.fetchAssets(in: assetCollection)
//                
//                for item in assets {
//                    // Check if the asset's localIdentifier has already been processed
//                    if !processedAssets.contains(item.localIdentifier) {
//                        let mediaItem = MediaItem(
//                            asset: item,
//                            imgUrl: URL(string: "-"),
//                            creationDate: item.creationDate ?? Date(),
//                            mediaItemType: LXPhotosAccess.getAssetType(asset: item)
//                        )
//                        mediaItems.append(mediaItem)
//                        
//                        // Mark the asset as processed by adding its localIdentifier to the set
//                        processedAssets.insert(item.localIdentifier)
//                    }
//                }
//            }
//            
//            // 在后台线程中完成数据处理后，切换到主线程进行UI更新和缓存
//            DispatchQueue.main.async {
//                self.cachedMediaItems = mediaItems // 更新缓存
//                self.needToUpdateCache = false // 重置缓存更新标志
//                completion(mediaItems)
//            }
//        }
//    }
    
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
            DispatchQueue.global(qos: .userInitiated).async {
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
        DispatchQueue.global(qos: .userInitiated).async {
            var mediaItems: [MediaItem] = []
            var processedAssets = Set<String>() // Set to track processed assets to avoid duplicates
            
            for album in albums {
                guard let assetCollection = self.fetchAlbum(with: album.localIdentifier) else { continue }
                let assets = self.fetchAssets(in: assetCollection)
                
                for item in assets {
                    // 检查资源的 localIdentifier 是否已经被处理过，避免重复
                    if !processedAssets.contains(item.localIdentifier) {
                        let mediaItem = MediaItem(
                            asset: item,
                            imgUrl: URL(string: "-"),
                            creationDate: item.creationDate ?? Date(),
                            mediaItemType: LXPhotosAccess.getAssetType(asset: item)
                        )
                        
                        mediaItems.append(mediaItem) // 始终添加到原始媒体项列表
                        processedAssets.insert(item.localIdentifier)
                    }
                }
            }
            
            // 更新缓存：仅缓存完整的、未过滤的原始媒体项
            self.cachedMediaItems = mediaItems
            self.needToUpdateCache = false
            
            // 异步处理过滤操作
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
    
    // 强制更新缓存
    func forceUpdateCache() {
        needToUpdateCache = true
    }
    
    // 清除缓存的方法
    func clearCache() {
        cachedMediaItems.removeAll()
    }
    
    
//    // 获取collection的 assets，异步执行
//    func fetchAssets(in collection: PHAssetCollection, completion: @escaping ([PHAsset]) -> Void) {
//        DispatchQueue.global(qos: .userInitiated).async {
//            let fetchOptions = PHFetchOptions()
//            // 例如，可以设置排序或过滤条件
//            fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
//
//            let fetchResult = PHAsset.fetchAssets(in: collection, options: fetchOptions)
//            var assets: [PHAsset] = []
//            fetchResult.enumerateObjects { asset, _, _ in
//                assets.append(asset)
//            }
//            DispatchQueue.main.async {
//                completion(assets)
//            }
//        }
//    }
//
//    // 根据 localIdentifier 获取 PHAssetCollection，包含错误处理
//    func fetchAlbum(with localIdentifier: String, completion: @escaping (Result<PHAssetCollection, Error>) -> Void) {
//        DispatchQueue.global(qos: .userInitiated).async {
//            let fetchResult = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [localIdentifier], options: nil)
//            guard let collection = fetchResult.firstObject else {
//                DispatchQueue.main.async {
//                    completion(.failure(NSError(domain: "com.example.photosaccess", code: -1, userInfo: [NSLocalizedDescriptionKey: "Collection not found."])))
//                }
//                return
//            }
//            DispatchQueue.main.async {
//                completion(.success(collection))
//            }
//        }
//    }
    
    // 获取所有相册
    private func fetchAllAlbums() -> [PHAssetCollection] {
        var albums: [PHAssetCollection] = []
        let smartAlbums = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .albumRegular, options: nil)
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
        
        //           let scaleFactor = UIScreen.main.scale
        let scaleFactor = 1.0
        let scaledTargetSize = CGSize(width: targetSize.width * scaleFactor, height: targetSize.height * scaleFactor)
        
        imageManager.requestImage(for: asset, targetSize: scaledTargetSize, contentMode: contentMode, options: options) { image, _ in
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }
       
    // 获取低分辨率图片，适用于缩略图或列表显示
    func getThumbnailImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        requestImage(from: asset, targetSize: targetSize, deliveryMode: .highQualityFormat, contentMode: .aspectFill, completion: completion)
    }
    
    // 获取高分辨率图片，适用于详细预览
    func getHighQualityImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        requestImage(from: asset, targetSize: targetSize, deliveryMode: .highQualityFormat, contentMode: .aspectFit, completion: completion)
    }
    
    // 获取
    func getLivePhoto(from asset: PHAsset, targetSize: CGSize, completion: @escaping (PHLivePhoto?, [AnyHashable: Any]?) -> Void) {
        let options = PHLivePhotoRequestOptions()
//        options.isNetworkAccessAllowed = true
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
//        options.isNetworkAccessAllowed = true  // 允许网络获取，如果视频未在设备上
        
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
    private func fetchAlbum(named: String) -> PHAssetCollection? {
        let fetchOptions = PHFetchOptions()
        fetchOptions.predicate = NSPredicate(format: "title = %@", named)
        let fetchResult = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: fetchOptions)
        return fetchResult.firstObject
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
    
}
