//
//  LexarPermissionsRequest.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import Foundation
import Photos

struct Album {
    let title: String
    let assets: [PHAsset]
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

internal func loadAlbums() -> [Album] {
    var albumsWithAssets: [Album] = []
    let albums = fetchAllAlbums()
    for album in albums {
        let assets = fetchAssets(in: album)
        let albumData = Album(title: album.localizedTitle ?? "-", assets: assets)
        if albumData.assets.count > 0 {
            albumsWithAssets.append(albumData)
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

private func fetchAssets(in collection: PHAssetCollection) -> [PHAsset] {
    var assets: [PHAsset] = []
    
    let fetchResult = PHAsset.fetchAssets(in: collection, options: nil)
    fetchResult.enumerateObjects { asset, _, _ in
        assets.append(asset)
    }
    
    return assets
}
