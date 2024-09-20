//
//  LXPhotosAccess.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import Photos
import UIKit

struct Album: Codable {
    let title: String
    let localIdentifier: String
    var select: Bool
}

struct MediaItem {
    let asset: PHAsset?
    let imgUrl: URL?
    let creationDate: Date
    var isSelected: Bool = false
    var videoUrl: URL?
}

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

class LXPhotosAccess {
    static let shared = LXPhotosAccess()
    private let imageManager = PHCachingImageManager()
    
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
    
    // 根据资源获取图片 // TODO:Comic 待删除
//    func getImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let options = PHImageRequestOptions()
//        options.isSynchronous = false
//        options.deliveryMode = .highQualityFormat
//        
//        imageManager.requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFill, options: options) { image, _ in
//            completion(image)
//        }
//    }
    
    
//    // 获取低分辨率图片，适用于缩略图或列表显示
//    func getThumbnailImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let options = PHImageRequestOptions()
//        options.isSynchronous = false
//        options.deliveryMode = .fastFormat  // 快速加载低质量图片
//       
//        let scaleFactor = UIScreen.main.scale
//        let scaledTargetSize = CGSize(width: targetSize.width * scaleFactor, height: targetSize.height * scaleFactor)
//        
//        imageManager.requestImage(for: asset, targetSize: scaledTargetSize, contentMode: .aspectFill, options: options) { image, _ in
//            DispatchQueue.main.async {
//                completion(image)
//            }
//        }
//    }
//    
//    // 获取高分辨率图片，适用于详细预览
//    func getHighQualityImage(from asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let options = PHImageRequestOptions()
//        options.isSynchronous = false
//        options.deliveryMode = .highQualityFormat  // 加载高质量图片
//        
//        let scaleFactor = UIScreen.main.scale
//        let scaledTargetSize = CGSize(width: targetSize.width * scaleFactor, height: targetSize.height * scaleFactor)
//
//        imageManager.requestImage(for: asset, targetSize: scaledTargetSize, contentMode: .aspectFit, options: options) { image, _ in
//            DispatchQueue.main.async {
//                completion(image)
//            }
//        }
//    }
//    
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
    
    
//    // 存储用户选择备份的相册
//    func photosBackupAlbums_save(_ albums: [Album]) {
//        DispatchQueue.global(qos: .background).async {
//            let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
//            do {
//                let data = try JSONEncoder().encode(albums)
//                DispatchQueue.main.async {
//                    mmkv.set(data, forKey: Module_FilesManager_keys.k_photos_backup_albums)
//                }
//                print("Albums successfully saved.")
//            } catch {
//                print("Failed to encode albums: \(error)")
//            }
//        }
//    }
//    
//    // 读取用户选择备份的相册
//    func photosBackupAlbums_get(completion: @escaping ([Album]?) -> Void) {
//        DispatchQueue.global(qos: .background).async {
//            let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
//            guard let data = mmkv.data(forKey: Module_FilesManager_keys.k_photos_backup_albums) else {
//                DispatchQueue.main.async {
//                    print("No album data found.")
//                    completion(nil)
//                }
//                return
//            }
//            do {
//                let albums = try JSONDecoder().decode([Album].self, from: data)
//                DispatchQueue.main.async {
//                    print("Albums successfully retrieved.")
//                    completion(albums)
//                }
//            } catch {
//                DispatchQueue.main.async {
//                    print("Failed to decode albums: \(error)")
//                    completion(nil)
//                }
//            }
//        }
//    }
    
    // TODO:Comic,现在主线程运行，卡，待优化
    /// 存储 用户选择备份的相册
    func photosBackupAlbums_save(_ albums: [Album]) {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
        do {
            let data = try JSONEncoder().encode(albums)
            mmkv.set(data, forKey: Module_FilesManager_keys.k_photos_backup_albums)
        } catch {
            print("Failed to encode albums: \(error)")
        }
    }
    
    // TODO:Comic,现在主线程运行，卡，待优化
    /// 读取 用户选择备份的相册
    func photosBackupAlbums_get() -> [Album]? {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
        guard let data = mmkv.data(forKey: Module_FilesManager_keys.k_photos_backup_albums) else {
            return nil
        }
        do {
            let albums = try JSONDecoder().decode([Album].self, from: data)
            return albums
        } catch {
            print("Failed to decode albums: \(error)")
            return nil
        }
    }

}
