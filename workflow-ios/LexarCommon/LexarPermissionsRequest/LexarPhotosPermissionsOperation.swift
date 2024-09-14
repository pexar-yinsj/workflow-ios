//
//  LexarPhotosPermissionsOperation.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import Foundation
import Photos
import UIKit

struct Album : Codable {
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

/// Photo Library Access permission
internal func requestPhotoLibraryAccess(completion: @escaping (Bool) -> Void) {
    let status = PHPhotoLibrary.authorizationStatus()
    
    if status == .notDetermined {
        PHPhotoLibrary.requestAuthorization { newStatus in
            completion(newStatus == .authorized)
        }
    } else {
        completion(status == .authorized)
    }
}
/// 加载所有相册
internal func loadAlbums() -> [Album] {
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
/// 获取collection的 assets
internal func fetchAssets(in collection: PHAssetCollection) -> [PHAsset] {
    var assets: [PHAsset] = []
    
    let fetchResult = PHAsset.fetchAssets(in: collection, options: nil)
    fetchResult.enumerateObjects { asset, _, _ in
        assets.append(asset)
    }
    
    return assets
}

/// 根据 localIdentifier 获取 PHAssetCollection
internal func fetchAlbum(with localIdentifier: String) -> PHAssetCollection? {
    let fetchResult = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [localIdentifier], options: nil)
    return fetchResult.firstObject
}

/// PHAsset 取图片
internal func getImage(from asset: PHAsset, targetSize:CGSize, completion: @escaping (UIImage?) -> Void) {
    let imageManager = PHImageManager.default()
    let options = PHImageRequestOptions()
    options.isSynchronous = false
    
    imageManager.requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFill, options: options) { image, _ in
        completion(image)
    }
}

private func isRecentsAlbum(_ collection: PHAssetCollection) -> Bool {
    return collection.assetCollectionType == .smartAlbum &&
           collection.assetCollectionSubtype == .smartAlbumUserLibrary
}

/// 存储 用户选择备份的相册
internal func photosBackupAlbums_save(_ albums: [Album]) {
    let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
    do {
        let data = try JSONEncoder().encode(albums)
        mmkv.set(data, forKey: Module_FilesManager_keys.k_photos_backup_albums)
    } catch {
        print("Failed to encode albums: \(error)")
    }
}
/// 读取 用户选择备份的相册
internal func photosBackupAlbums_get() -> [Album]? {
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
