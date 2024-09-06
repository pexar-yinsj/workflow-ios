//
//  PhotosBackupActions.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/2.
//

import UIKit
import Photos
import ImageIO

// 照片格式枚举
enum PhotoFormat: String {
    case heif = "heic"
    case jpeg = "jpeg"
    case jpg = "jpg"
    case png = "png"
    case raw = "raw"
    case livePhotos = "livephotos" // 实际上 LivePhotos 会有多种文件，简化为单一处理
}

// 视频格式枚举
enum VideoFormat: String {
    case hevc = "hevc"
    case h264 = "h264"
    case mov = "mov"
    case mp4 = "mp4"
}

// 媒体类型结构体
struct MediaFormat {
    let photoFormats: [PhotoFormat]
    let videoFormats: [VideoFormat]
    
    /// 检查文件扩展名是否支持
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
        let supportedMediaFormats = MediaFormat(
            photoFormats: [.heif, .jpeg, .jpg, .png, .raw, .livePhotos],
            videoFormats: [.hevc, .h264, .mov, .mp4]
        )
        return supportedMediaFormats.isFileSupported(fileName: fileURL.lastPathComponent)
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

internal func createThumbnail(for asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
    PHCachingImageManager().requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFill, options: nil) { image, _ in
        completion(image)
    }
}
