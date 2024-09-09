//
//  PhotosBackupActions.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/2.
//

import UIKit
import Photos
import ImageIO
import UniformTypeIdentifiers

// 照片格式枚举
enum PhotoFormat: String {
    case heif = "heif"
    case heic = "heic"
    case jpeg = "jpeg"
    case jpg = "jpg"
    case png = "png"
    case raw = "rawImage"
    case gif = "gif"
    case livePhotos = "livephoto" // 实际上 LivePhotos 会有多种文件，简化为单一处理
}

// 视频格式枚举
enum VideoFormat: String {
    case hevc = "hevc"
    case h264 = "h264"
    case mov = "mov"
    case mp4 = "mp4"
}

enum MediaItemType {
    case type_image
    case type_livephoto
    case type_video
    case type_unknow
}

let photoFormats = [PhotoFormat.heif, 
                    PhotoFormat.jpeg,
                    PhotoFormat.jpg,
                    PhotoFormat.png,
                    PhotoFormat.raw,
                    PhotoFormat.livePhotos]
let videoFormats = [VideoFormat.hevc,
                    VideoFormat.h264,
                    VideoFormat.mov,
                    VideoFormat.mp4]

func isFileSupported(fileName: String) -> Bool {
    // 获取文件扩展名（不区分大小写）
    let fileExtension = (fileName as NSString).pathExtension.lowercased()
    
    // 检查是否属于支持的照片格式
    if photoFormats.contains(where: { $0.rawValue == fileExtension }) {
        return true
    }
    
    // 检查是否属于支持的视频格式
    if videoFormats.contains(where: { $0.rawValue == fileExtension }) {
        return true
    }
    
    return false
}

/// 检查文件扩展名是否支持
func checkUrlType(url: URL, completion: @escaping (MediaItemType) -> Void) {
    // 获取文件扩展名（不区分大小写）
    let fileName = url.lastPathComponent
    let fileExtension = (fileName as NSString).pathExtension.lowercased()
    
    // 检查是否属于支持的照片格式
    if photoFormats.contains(where: { $0.rawValue == fileExtension }) {
        if fileExtension.contains("gif") {
            completion(.type_image)
        }
        checkIfLivePhoto(for: url) { result in
            if result {
                completion(.type_livephoto)
            } else {
                completion(.type_image)
            }
        }
    }
    
    // 检查是否属于支持的视频格式
    if videoFormats.contains(where: { $0.rawValue == fileExtension }) {
        return completion(.type_video)
    }
    
    return completion(.type_unknow)
}

func checkIfLivePhoto(for url: URL, completion: @escaping (Bool) -> Void) {
    let fileManager = FileManager.default
    do {
        let files = try fileManager.contentsOfDirectory(at: url.deletingLastPathComponent(), includingPropertiesForKeys: nil)
        // 过滤出 .heic 和 .mov 文件
        let heicFiles = files.filter { $0.pathExtension.lowercased() == "heic" }
        let movFiles = files.filter { $0.pathExtension.lowercased() == "mov" }
        // 检查是否有同名的 .heic 和 .mov 文件
        for heicFile in heicFiles {
            let baseName = heicFile.deletingPathExtension().lastPathComponent
            let correspondingMovFile = movFiles.first { $0.deletingPathExtension().lastPathComponent == baseName }
            // 如果找到对应的 .mov 文件，认为是 Live Photo
            if correspondingMovFile != nil {
                completion(true)
            }
        }
    } catch {
        print("Error reading directory contents: \(error)")
        completion(false)
    }
    
    completion(false)
}

internal func checkAssetType(asset: PHAsset) -> MediaItemType {
    let resources = PHAssetResource.assetResources(for: asset)
        
    for resource in resources {
        let uti = resource.uniformTypeIdentifier
        
        print(message: "UTType : \(uti.lowercased())")
    }
    switch asset.mediaType {
    case .image:
        if asset.mediaSubtypes.contains(.photoLive) {
            return .type_livephoto
        } else {
            return .type_image
        }
    case .video:
        return .type_video
//    case .audio:
//        print("This asset is an audio")
    default:
        return .type_unknow
    }
}

private func isGIF(asset: PHAsset, completion: @escaping (Bool) -> Void) {
    let options = PHImageRequestOptions()
    options.isSynchronous = true
    
    PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { (imageData, dataUTI, orientation, info) in
        if let uti = dataUTI {
            // 使用 UTType 检查是否为 GIF
            if let type = UTType(uti) {
                completion(type == UTType.gif)
            } else {
                completion(false)
            }
        } else {
            completion(false)
        }
    }
}

class PhotosBackupActions: NSObject {
    
    var singleSize: CGFloat = 0
    var singleComplete: CGFloat = 0
    
    var allSize: CGFloat = 0
    var allComplete: CGFloat = 0
    
    /// 获取相册中新增加的照片
    func fetchNewPhotos(from album: PHAssetCollection) -> [PHAsset] {
        let fetchOptions = PHFetchOptions()
        
        // 设置时间过滤条件，从上次备份的时间开始
        if let lastBackupDate = UserDefaults.standard.object(forKey: "lastBackupDate") as? Date {
            fetchOptions.predicate = NSPredicate(format: "creationDate > %@", lastBackupDate as NSDate)
        }
        
        // 获取相册中的新照片
        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
        return assets.objects(at: IndexSet(0..<assets.count))
    }

    // 备份照片到指定的U盘路径
    func backupPhotosToUSB(_ photos: [PHAsset], forAlbum album: PHAssetCollection, diskPath: URL) {
        if diskPath.startAccessingSecurityScopedResource() {
            let fileManager = FileManager.default
            
            for asset in photos {
                let resourceManager = PHAssetResourceManager.default()
                let options = PHAssetResourceRequestOptions()
                options.isNetworkAccessAllowed = true
                
                let resources = PHAssetResource.assetResources(for: asset)
                for resource in resources {
                    let fileURL = diskPath.appendingPathComponent("\(album.localizedTitle ?? "Unknown Album")/\(resource.originalFilename)")
                    let directoryURL = fileURL.deletingLastPathComponent()
                    
                    // Ensure directory exists
                    if !fileManager.fileExists(atPath: directoryURL.path) {
                        do {
                            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
                        } catch {
                            print("创建目录失败: \(error)")
                            continue
                        }
                    }
                    
                    // 使用 iostream 进行数据传输
                    resourceManager.requestData(for: resource, options: options) { data in
                        guard let outputStream = OutputStream(url: fileURL, append: false) else {
                            print("无法创建输出流：\(fileURL.path)")
                            return
                        }

                        outputStream.open()
                        let bytesWritten = data.withUnsafeBytes { (unsafeBufferPointer: UnsafeRawBufferPointer) -> Int in
                            guard let baseAddress = unsafeBufferPointer.baseAddress else {
                                return -1
                            }
                            let pointer = baseAddress.assumingMemoryBound(to: UInt8.self)
                            return outputStream.write(pointer, maxLength: data.count)
                        }
                        
                        outputStream.close()

                        if bytesWritten < 0 {
                            print(message: "备份失败：\(outputStream.streamError?.localizedDescription ?? "未知错误")")
                        } else {
                            if let createTime = asset.creationDate {
                                self.updateFileCreationDate(fileURL: fileURL, newDate: createTime)
                            }
                            print(message: "备份成功: \(fileURL.path)")
                            
                        }
                    } completionHandler: { error in
                        print(message: "completionHandler: \(String(describing: error?.localizedDescription))")
                    }

                }
            }
        }
    }
}

extension PhotosBackupActions {
    func getCreationDate(from fileURL: URL) -> Date {
        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        return attributes?[.creationDate] as? Date ?? Date()
    }
    /// fix create time
    func updateFileCreationDate(fileURL: URL, newDate: Date) {
        let fileManager = FileManager.default
        
        do {
            // 获取文件的当前属性
            var attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
            
            // 修改创建时间
            attributes[FileAttributeKey.creationDate] = newDate
            
            // 更新文件的属性
            try fileManager.setAttributes(attributes, ofItemAtPath: fileURL.path)
            print("File creation date updated to: \(newDate)")
        } catch {
            print("Failed to update file attributes: \(error)")
        }
    }
    
    func isMediaFile(_ fileURL: URL) -> Bool {
        return isFileSupported(fileName: fileURL.lastPathComponent)
    }
    
    func groupMediaByDay(_ mediaItems: [MediaItem]) -> [MediaSection] {
        let groupedDict = Dictionary(grouping: mediaItems) { (item) -> String in
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: item.creationDate)
        }
        return groupedDict.map { MediaSection(title: $0.key, items: $0.value) }.sorted { $0.title > $1.title }
    }
    
    func groupMediaByViewType(_ mediaItems: [MediaItem], viewType: filterRuleType) -> [MediaSection] {
        var format = "yyyy-MM-dd"
        switch viewType {
        case .filter_view_day:
            format = "yyyy-MM-dd"
            break
        case .filter_view_month:
            format = "yyyy-MM"
            break
        case .filter_view_year:
            format = "yyyy"
            break
        default:
            format = "yyyy-MM-dd"
        }
        
        var groupedItems = [String: [MediaItem]]()
        
        // 将每个 MediaItem 按年月分组
        for item in mediaItems {
            let formatter = DateFormatter()
            formatter.dateFormat = format
            let yearMonth = formatter.string(from: item.creationDate)
            if groupedItems[yearMonth] != nil {
                groupedItems[yearMonth]?.append(item)
            } else {
                groupedItems[yearMonth] = [item]
            }
        }
        
        let sections: [MediaSection] = groupedItems.map { (key, value) in
            let sortedItems = value.sorted { $0.creationDate < $1.creationDate }
            return MediaSection(title: key, items: sortedItems)
        }
        return sections.sorted { $0.title > $1.title }
    }
}
/// imageUrl  Thumbnail image
internal func createThumbnail(from imageURL: URL, targetSize: CGSize) -> UIImage? {
    let options: [NSString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceThumbnailMaxPixelSize: max(targetSize.width, targetSize.height),
        kCGImageSourceCreateThumbnailWithTransform: true
    ]
    
    guard let imageSource = CGImageSourceCreateWithURL(imageURL as CFURL, nil),
          let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary) else {
        return nil
    }
    
    return UIImage(cgImage: cgImage)
}
/// asset Thumbnail image
internal func createThumbnail(for asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
    PHCachingImageManager().requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFill, options: nil) { image, _ in
        completion(image)
    }
}

/// asset / url 视频 第一帧缩略图
internal func getFirstFrame(from assetOrURL: Any, completion: @escaping (UIImage?) -> Void) {
    if let asset = assetOrURL as? PHAsset {
        // 从 PHAsset 获取视频第一帧
        guard asset.mediaType == .video else {
            completion(nil)
            return
        }
        let options = PHVideoRequestOptions()
        options.deliveryMode = .highQualityFormat
        
        PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { avAsset, audioMix, info in
            guard let avAsset = avAsset else {
                completion(nil)
                return
            }
            
            generateThumbnail(from: avAsset, completion: completion)
        }
    } else if let url = assetOrURL as? URL {
        // 从 URL 获取视频第一帧
        let asset = AVAsset(url: url)
        generateThumbnail(from: asset, completion: completion)
    } else {
        completion(nil)
    }
}

private func generateThumbnail(from asset: AVAsset, completion: @escaping (UIImage?) -> Void) {
    let assetImageGenerator = AVAssetImageGenerator(asset: asset)
    assetImageGenerator.appliesPreferredTrackTransform = true
    
    let time = CMTimeMake(value: 1, timescale: 60)
    
    DispatchQueue.global().async {
        do {
            let cgImage = try assetImageGenerator.copyCGImage(at: time, actualTime: nil)
            let thumbnail = UIImage(cgImage: cgImage)
            runOnMainThread {
                completion(thumbnail)
            }
        } catch {
            print("Error generating thumbnail: \(error)")
            runOnMainThread {
                completion(nil)
            }
        }
    }
}
