//
//  PhotosBackupActions.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/2.
//

import UIKit
import AVFoundation
import Photos
import ImageIO
import UniformTypeIdentifiers
import MobileCoreServices

//// 照片格式枚举
//enum PhotoFormat: String {
//    case heif = "heif"
//    case heic = "heic"
//    case jpeg = "jpeg"
//    case jpg = "jpg"
//    case png = "png"
//    case raw = "rawImage"
//    case gif = "gif"
//    case livePhotos = "livephoto" // 实际上 LivePhotos 会有多种文件，简化为单一处理
//}
//
//// 视频格式枚举
//enum VideoFormat: String {
//    case hevc = "hevc"
//    case h264 = "h264"
//    case mov = "mov"
//    case mp4 = "mp4"
//}

//enum MediaItemType {
//    case type_image
//    case type_livephoto
//    case type_video
//    case type_unknow
//}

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
//        if fileExtension.contains("gif") {
//            completion(.type_image)
//        }
//        checkIfLivePhoto(for: url) { result in
//            if result {
//                completion(.type_livephoto)
//            } else {
                completion(.MediaItem_image)
//            }
//        }
    }
    
    // 检查是否属于支持的视频格式
    if videoFormats.contains(where: { $0.rawValue == fileExtension }) {
        return completion(.MediaItem_video)
    }
    
    return completion(.MediaItem_unknow)
}

//func checkIfLivePhoto(for url: URL, completion: @escaping (Bool) -> Void) {
//    let fileManager = FileManager.default
//    do {
//        let files = try fileManager.contentsOfDirectory(at: url.deletingLastPathComponent(), includingPropertiesForKeys: nil)
//        // 过滤出 .heic 和 .mov 文件
//        let heicFiles = files.filter { $0.pathExtension.lowercased() == "heic" }
//        let movFiles = files.filter { $0.pathExtension.lowercased() == "mov" }
//        // 检查是否有同名的 .heic 和 .mov 文件
//        for heicFile in heicFiles {
//            let baseName = heicFile.deletingPathExtension().lastPathComponent
//            let correspondingMovFile = movFiles.first { $0.deletingPathExtension().lastPathComponent == baseName }
//            // 如果找到对应的 .mov 文件，认为是 Live Photo
//            if correspondingMovFile != nil {
//                completion(true)
//            }
//        }
//    } catch {
//        print("Error reading directory contents: \(error)")
//        completion(false)
//    }
//    
//    completion(false)
//}

//internal func checkAssetType(asset: PHAsset) -> MediaItemType {
//    switch asset.mediaType {
//    case .image:
//        if asset.mediaSubtypes.contains(.photoLive) {
//            return .type_livephoto
//        } else {
//            return .type_image
//        }
//    case .video:
//        return .type_video
////    case .audio:
////        print("This asset is an audio")
//    default:
//        return .type_unknow
//    }
//}

//private func isGIF(asset: PHAsset, completion: @escaping (Bool) -> Void) {
//    let options = PHImageRequestOptions()
//    options.isSynchronous = false
//    
//    PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { (imageData, dataUTI, orientation, info) in
//        if let uti = dataUTI {
//            // 使用 UTType 检查是否为 GIF
//            if let type = UTType(uti) {
//                completion(type == UTType.gif)
//            } else {
//                completion(false)
//            }
//        } else {
//            completion(false)
//        }
//    }
//}

class PhotosBackupActions: NSObject {
    
//    var singleSize: CGFloat = 0
//    var singleComplete: CGFloat = 0
//    
//    var allSize: CGFloat = 0
//    var allComplete: CGFloat = 0
    
//    /// 获取相册中新增加的照片
//    func fetchNewPhotos(from album: PHAssetCollection) -> [PHAsset] {
//        let fetchOptions = PHFetchOptions()
//        
//        // 设置时间过滤条件，从上次备份的时间开始
//        if let lastBackupDate = UserDefaults.standard.object(forKey: "lastBackupDate") as? Date {
//            fetchOptions.predicate = NSPredicate(format: "creationDate > %@", lastBackupDate as NSDate)
//        }
//        
//        // 获取相册中的新照片
//        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
//        return assets.objects(at: IndexSet(0..<assets.count))
//    }

    // 备份照片到指定的U盘路径
//    func backupPhotosToUSB(_ photos: [PHAsset], forAlbum album: PHAssetCollection, diskPath: URL) {
//        if diskPath.startAccessingSecurityScopedResource() {
//            defer {
//                diskPath.stopAccessingSecurityScopedResource()
//            }
//            let fileManager = FileManager.default
//            
//            for asset in photos {
//                let resourceManager = PHAssetResourceManager.default()
//                let options = PHAssetResourceRequestOptions()
//                options.isNetworkAccessAllowed = true
//                
//                if asset.mediaType == .image {
//                    let resources = PHAssetResource.assetResources(for: asset)
//                    for resource in resources {
//                        let fileURL = diskPath.appendingPathComponent("\(album.localizedTitle ?? "Unknown Album")/\(resource.originalFilename)")
//                        let directoryURL = fileURL.deletingLastPathComponent()
//                        
//                        // Ensure directory exists
//                        if !fileManager.fileExists(atPath: directoryURL.path) {
//                            do {
//                                try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
//                            } catch {
//                                print("Failed to create directory: \(error.localizedDescription)")
//                                continue
//                            }
//                        }
//                        
//                        // Use OutputStream for data transfer
//                        resourceManager.requestData(for: resource, options: options) { data in
//                            self.outStream(data: data, fileURL: fileURL)
//                        } completionHandler: { error in
//                            print("Completion handler: \(String(describing: error?.localizedDescription))")
//                            if let createTime = asset.creationDate {
////                                self.updateFileCreationDate(fileURL: fileURL, newDate: createTime)
//                            }
//                            print("Backup complete: \(fileURL.path)")
//                        }
//                    }
//                }
//                if asset.mediaType == .video {
//                    let videoOptions = PHVideoRequestOptions()
//                    videoOptions.isNetworkAccessAllowed = true
//                    videoOptions.version = .current
//                    getVideoAssetDetails(videoOptions: videoOptions, asset: asset) { filename, fileextension in
//                        let fileURL = diskPath.appendingPathComponent("\(album.localizedTitle ?? "Unknown Album")/\((filename ?? ""))")
//                        let directoryURL = fileURL.deletingLastPathComponent()
//                        
//                        // Ensure directory exists
//                        if !fileManager.fileExists(atPath: directoryURL.path) {
//                            do {
//                                try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
//                            } catch {
//                                print("Failed to create directory: \(error.localizedDescription)")
//                            }
//                        }
//                        PHImageManager.default().requestAVAsset(forVideo: asset, options: videoOptions) { avAsset, _, _ in
//                            guard let avAsset = avAsset as? AVURLAsset else {
//                                print("Failed to get AVAsset for video: \(asset.localIdentifier)")
//                                return
//                            }
//                            
//                            let sourceURL = avAsset.url
//                            do {
//                                let fileData = try Data(contentsOf: sourceURL)
//                                self.outStream(data: fileData, fileURL: fileURL)
//                            } catch {
//                                print("Failed to write video data to file: \(error)--\(fileURL.lastPathComponent)")
//                            }
//                        }
//                    }
//                }
//            }
//        } else {
//            print("Failed to access security-scoped resource.")
//        }
//    }
    
//    private func outStream(data: Data, fileURL: URL) {
//        guard let outputStream = OutputStream(url: fileURL, append: false) else {
//            print("Failed to create output stream for: \(fileURL.path)")
//            return
//        }
//
//        outputStream.open()
//        let bufferSize = 4096
//        var offset = 0
//        while offset < data.count {
//            let chunkSize = min(bufferSize, data.count - offset)
//            let chunk = data.subdata(in: offset..<offset + chunkSize)
//            
//            let bytesWritten = chunk.withUnsafeBytes { (unsafeBufferPointer: UnsafeRawBufferPointer) -> Int in
//                guard let baseAddress = unsafeBufferPointer.baseAddress else {
//                    return -1
//                }
//                let pointer = baseAddress.assumingMemoryBound(to: UInt8.self)
//                return outputStream.write(pointer, maxLength: chunk.count)
//            }
//            
//            if bytesWritten < 0 {
//                // Handle write error
//                print(message: "Failed to write data to output stream.---\(fileURL.lastPathComponent)")
//                outputStream.close()
//                return
//            }
//            
//            offset += bytesWritten
//        }
//        outputStream.close()
//    }
//    
//    private func getVideoAssetDetails(videoOptions: PHVideoRequestOptions, asset: PHAsset, completion: @escaping (String?, String?) -> Void) {
//        
//        PHImageManager.default().requestAVAsset(forVideo: asset, options: videoOptions) { avAsset, audioMix, info in
//            guard let avAsset = avAsset as? AVURLAsset else {
//                completion(nil, nil)
//                return
//            }
//            
//            let fileURL = avAsset.url
//            let fileName = fileURL.lastPathComponent
//            let fileExtension = fileURL.pathExtension
//            
//            completion(fileName, fileExtension)
//        }
//    }
    /*====================================================================*/
    
//    /// 在 U 盘中创建与每个相册对应的文件夹，并确保访问权限。
//    func createFolderForAlbum(albumName: String, usbURL: URL) -> URL? {
//        let folderURL = usbURL.appendingPathComponent(albumName)
//        
//        // 创建文件夹
//        do {
//            try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true, attributes: nil)
//            return folderURL
//        } catch {
//            print("Failed to create directory: \(error.localizedDescription)")
//            return nil
//        }
//    }
//    /// 通过 OutputStream 将数据写入到 U 盘中的对应文件夹。
//    func exportAssetData(asset: PHAsset, completion: @escaping (Data?, Error?) -> Void) {
//        let assetResources = PHAssetResource.assetResources(for: asset)
//        guard let resource = assetResources.first else {
//            completion(nil, NSError(domain: "ExportError", code: 1, userInfo: [NSLocalizedDescriptionKey: "No asset resource found"]))
//            return
//        }
//
//        // 存储资源数据
//        var data = Data()
//
//        // 使用 PHAssetResourceManager 获取资源数据
//        let options = PHAssetResourceRequestOptions()
//        options.isNetworkAccessAllowed = true
//        options.progressHandler = { progress in
//            print("Progress: \(progress)")  // 更新单个资源的进度
//        }
//
//        PHAssetResourceManager.default().requestData(for: resource, options: options) { chunk in
//            data.append(chunk)
//        } completionHandler: { error in
//            if let error = error {
//                completion(nil, error)
//            } else {
//                completion(data, nil)
//            }
//        }
//    }

//    func writeDataToUSB(data: Data, destinationURL: URL, completion: @escaping (Bool, Error?) -> Void) {
//        guard let outputStream = OutputStream(url: destinationURL, append: false) else {
//            completion(false, NSError(domain: "WriteError", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create output stream"]))
//            return
//        }
//        outputStream.open()
//
//        // 写入数据到 OutputStream
//        let result = data.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) -> Int in
//            return outputStream.write(buffer.bindMemory(to: UInt8.self).baseAddress!, maxLength: data.count)
//        }
//
//        if result < 0 {
//            completion(false, outputStream.streamError)
//        } else {
//            completion(true, nil)
//        }
//
//        outputStream.close()
//    }
//    func backupAlbumToUSB(album: PHAssetCollection, usbURL: URL, progressHandler: @escaping (String, Double, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
//        // 在 U 盘中创建相册文件夹
//        guard let albumFolderURL = createFolderForAlbum(albumName: album.localizedTitle ?? "Unknown", usbURL: usbURL) else {
//            completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create album folder"]))
//            return
//        }
//
//        let assets = fetchAssets(from: album)  // 获取相册中的 PHAsset
//        let progressManager = BackupProgressManager(totalAssets: assets.count)
//
//        for asset in assets {
//            let assetResources = PHAssetResource.assetResources(for: asset)
//            guard let resource = assetResources.first else { continue }
//            let fileName = resource.originalFilename
//            
//            if asset.mediaType == .image && asset.mediaSubtypes.contains(.photoLive) { // 处理 livephoto
//                livephotoZip(albumFolderURL: albumFolderURL, filename: fileName, assetResources: assetResources) { success, error in
//                    if success {
//                        progressManager.assetExportCompleted()
//                        progressHandler(fileName, progressManager.getOverallProgress(), 1.0)  // 单个资源进度和整体进度
//                    } else {
//                        completion(false, error)
//                    }
//                }
//            } else {
//                let destinationURL = albumFolderURL.appendingPathComponent(fileName)
//                exportAssetData(asset: asset) { data, error in
//                    if let data = data {
//                        self.writeDataToUSB(data: data, destinationURL: destinationURL) { success, error in
//                            if success {
//                                progressManager.assetExportCompleted()
//                                progressHandler(fileName, progressManager.getOverallProgress(), 1.0)  // 单个资源进度和整体进度
//                            } else {
//                                completion(false, error)
//                            }
//                        }
//                    } else {
//                        completion(false, error)
//                    }
//                }
//            }
//        }
//
//        completion(true, nil)
//    }
    
//    private func livephotoZip(albumFolderURL: URL, filename: String, assetResources:[PHAssetResource], completion: @escaping (Bool, Error?) -> Void) {
//        let manager = PHAssetResourceManager.default()
//        let customFileURL = albumFolderURL.appendingPathComponent("\(filename).livephoto")
//        // 创建输出流
//        guard let outputStream = OutputStream(url: customFileURL, append: false) else {
//            print("Failed to create output stream")
//            return
//        }
//        outputStream.open()
//        for resource in assetResources {
//            let fileType = resource.originalFilename.pathExtension
//            // 写入文件类型标记
//            if let fileTypeData = fileType.data(using: .utf8) {
//                fileTypeData.withUnsafeBytes { rawBufferPointer in
//                    if let rawPointer = rawBufferPointer.baseAddress?.assumingMemoryBound(to: UInt8.self) {
//                        outputStream.write(rawPointer, maxLength: fileTypeData.count)
//                    }
//                }
//            }
//            
//            // 写入资源数据
//            manager.requestData(for: resource, options: nil) { (data) in
//                data.withUnsafeBytes { rawBufferPointer in
//                    if let rawPointer = rawBufferPointer.baseAddress?.assumingMemoryBound(to: UInt8.self) {
//                        outputStream.write(rawPointer, maxLength: data.count)
//                    }
//                }
//            } completionHandler: { (error) in
//                if let error = error {
//                    print("Error writing resource: \(error)")
//                    completion(true, error)
//                } else {
//                    // 添加分隔符（比如 `END` 作为每个文件的结束标记）
//                    if let separatorData = "END".data(using: .utf8) {
//                        separatorData.withUnsafeBytes { rawBufferPointer in
//                            if let rawPointer = rawBufferPointer.baseAddress?.assumingMemoryBound(to: UInt8.self) {
//                                outputStream.write(rawPointer, maxLength: separatorData.count)
//                            }
//                        }
//                    }
//                    print("Resource \(fileType) written successfully to custom file.")
//                    completion(true, nil)
//                }
//            }
//        }
//        
//        outputStream.close()
//    }
    /// 读取 livephoto
    /// TODO  修改
//    func readLivePhoto(from livePhotoURL: URL, completion: @escaping (URL?, URL?, Error?) -> Void) {
//        // 打开输入流以读取 .livephoto 文件
//        guard let inputStream = InputStream(url: livePhotoURL) else {
//            completion(nil, nil, NSError(domain: "com.example.livephoto", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create input stream"]))
//            return
//        }
//        
//        inputStream.open()
//        
//        let bufferSize = 1024
//        var buffer = [UInt8](repeating: 0, count: bufferSize)
//        
//        var imageData = Data()
//        var videoData = Data()
//        var isImagePart = false
//        var isVideoPart = false
//        
//        // 分隔符，用来区分图像和视频资源
//        let separator = "END".data(using: .utf8)!
//        
//        // 循环读取 .livephoto 文件
//        while inputStream.hasBytesAvailable {
//            let readBytes = inputStream.read(&buffer, maxLength: bufferSize)
//            if readBytes > 0 {
//                let dataChunk = Data(buffer[..<readBytes])
//                
//                if dataChunk.range(of: separator) != nil {
//                    // 找到分隔符时，切换到视频资源部分
//                    if isImagePart {
//                        isImagePart = false
//                        isVideoPart = true
//                    }
//                } else {
//                    // 如果当前是在图像部分
//                    if !isImagePart && !isVideoPart {
//                        isImagePart = true
//                    }
//                    
//                    if isImagePart {
//                        imageData.append(dataChunk)
//                    } else if isVideoPart {
//                        videoData.append(dataChunk)
//                    }
//                }
//            }
//        }
//        
//        inputStream.close()
//        
//        // 保存图像和视频数据到缓存目录
//        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
//        
//        var imageFileURL: URL?
//        var videoFileURL: URL?
//        
//        if !imageData.isEmpty {
//            // 假设图像资源是 HEIC 或 JPG
//            let imageFileExtension = "jpg"  // 或 "heic"
//            imageFileURL = cacheDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(imageFileExtension)
//            do {
//                try imageData.write(to: imageFileURL!)
//            } catch {
//                completion(nil, nil, error)
//                return
//            }
//        }
//        
//        if !videoData.isEmpty {
//            // 假设视频资源是 MOV
//            videoFileURL = cacheDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("mov")
//            do {
//                try videoData.write(to: videoFileURL!)
//            } catch {
//                completion(nil, nil, error)
//                return
//            }
//        }
//        
//        // 返回图像和视频的 URL
//        completion(imageFileURL, videoFileURL, nil)
//    }
    
//    func fetchAssets(from album: PHAssetCollection) -> [PHAsset] {
//        let fetchOptions = PHFetchOptions()
//        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
//        var assetArray: [PHAsset] = []
//        assets.enumerateObjects { (asset, _, _) in
//            assetArray.append(asset)
//        }
//        return assetArray
//    }
    /*====================================================================*/
}

extension PhotosBackupActions {
//    func getCreationDate(from fileURL: URL) -> Date {
//        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
//        return attributes?[.creationDate] as? Date ?? Date()
//    }
//    /// fix create time
//    func updateFileCreationDate(fileURL: URL, newDate: Date) {
//        let fileManager = FileManager.default
//        
//        do {
//            // 获取文件的当前属性
//            var attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
//            
//            // 修改创建时间
//            attributes[FileAttributeKey.creationDate] = newDate
//            
//            // 更新文件的属性
//            try fileManager.setAttributes(attributes, ofItemAtPath: fileURL.path)
//            print("File creation date updated to: \(newDate)")
//        } catch {
//            print("Failed to update file attributes: \(error)")
//        }
//    }
//    
//    func isMediaFile(_ fileURL: URL) -> Bool {
//        return isFileSupported(fileName: fileURL.lastPathComponent)
//    }
    
//    func groupMediaByDay(_ mediaItems: [MediaItem]) -> [MediaSection] {
//        let groupedDict = Dictionary(grouping: mediaItems) { (item) -> String in
//            let formatter = DateFormatter()
//            formatter.dateFormat = "yyyy-MM-dd"
//            return formatter.string(from: item.creationDate)
//        }
//        return groupedDict.map { MediaSection(title: $0.key, items: $0.value) }.sorted { $0.title > $1.title }
//    }
    
//    func groupMediaByViewType(_ mediaItems: [MediaItem], viewType: filterRuleType) -> [MediaSection] {
//        var format = "yyyy-MM-dd"
//        switch viewType {
//        case .filter_view_day:
//            format = "yyyy-MM-dd"
//            break
//        case .filter_view_month:
//            format = "yyyy-MM"
//            break
//        case .filter_view_year:
//            format = "yyyy"
//            break
//        default:
//            format = "yyyy-MM-dd"
//        }
//        
//        var groupedItems = [String: [MediaItem]]()
//        
//        // 将每个 MediaItem 按年月分组
//        for item in mediaItems {
//            let formatter = DateFormatter()
//            formatter.dateFormat = format
//            let yearMonth = formatter.string(from: item.creationDate)
//            if groupedItems[yearMonth] != nil {
//                groupedItems[yearMonth]?.append(item)
//            } else {
//                groupedItems[yearMonth] = [item]
//            }
//        }
//        
//        let sections: [MediaSection] = groupedItems.map { (key, value) in
//            let sortedItems = value.sorted { $0.creationDate < $1.creationDate }
//            return MediaSection(title: key, items: sortedItems)
//        }
//        return sections.sorted { $0.title > $1.title }
//    }
}

//class BackupProgressManager {
//    private var totalAssets: Int
//    private var completedAssets: Int = 0
//    private var currentAssetProgress: Double = 0.0
//
//    init(totalAssets: Int) {
//        self.totalAssets = totalAssets
//    }
//
//    // 更新单个 asset 导出进度
//    func updateAssetProgress(_ progress: Double) {
//        currentAssetProgress = progress
//    }
//
//    // 单个 asset 完成后调用
//    func assetExportCompleted() {
//        completedAssets += 1
//        currentAssetProgress = 0.0
//    }
//
//    // 获取单个资源的当前进度
//    func getSingleAssetProgress() -> Double {
//        return currentAssetProgress
//    }
//
//    // 获取整体进度（已经完成的 + 当前资源的进度）
//    func getOverallProgress() -> Double {
//        let totalProgress = Double(completedAssets) + currentAssetProgress
//        return totalProgress / Double(totalAssets)
//    }
//
//    // 更新整体进度，当单个资源的进度更新时调用
//    func updateOverallProgress(singleAssetProgress: Double) {
//        currentAssetProgress = singleAssetProgress
//    }
//}

//class fetchAssetThumbnailCachingManager {
//    // 使用 NSCache 缓存生成的缩略图
//    private let thumbnailCache = NSCache<NSString, UIImage>()
//    
//    // 控制并发图片请求的队列
//    private let thumbnailRequestQueue = DispatchQueue(label: "com.lexar.thumbnailQueue", attributes: .concurrent)
//    private let maxConcurrentThumbnailRequests = 5
//    private var currentThumbnailRequests = 0
//    
//    // 获取 asset 的缩略图并缓存
//    func fetchImageAssetThumbnail(for asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let cacheKey = NSString(string: asset.localIdentifier)
//        
//        // 先从缓存中查找是否已经有缩略图
//        if let cachedThumbnail = thumbnailCache.object(forKey: cacheKey) {
//            completion(cachedThumbnail)
//            return
//        }
//        
//        // 如果缓存中没有，就使用 PHImageManager 异步请求
//        let options = PHImageRequestOptions()
//        options.isSynchronous = false    // 异步请求
//        options.deliveryMode = .fastFormat    // 快速加载适合缩略图的低质量图像
//        options.isNetworkAccessAllowed = true    // 允许从 iCloud 加载图片
//        
//        PHImageManager.default().requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFill, options: options) { [self] image, info in
//            guard let image = image else {
//                completion(nil)
//                return
//            }
//            
//            // 缓存缩略图
//            self.thumbnailCache.setObject(image, forKey: cacheKey)
//            
//            // 返回缩略图
//            DispatchQueue.main.async {
//                completion(image)
//            }
//        }
//    }
//    
//    // 获取 URL 缩略图
//    func fetchImageUrlThumbnail(from url: URL, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let urlKey = NSString(string: url.absoluteString)
//        
//        // 如果缓存中有，直接返回
//        if let cachedImage = thumbnailCache.object(forKey: urlKey) {
//            completion(cachedImage)
//            return
//        }
//        
//        // 从 URL 加载图片
//        guard let image = UIImage(contentsOfFile: url.path) else {
//            completion(nil)
//            return
//        }
//        
//        // 创建缩略图
//        let renderer = UIGraphicsImageRenderer(size: targetSize)
//        let thumbnail = renderer.image { _ in
//            image.draw(in: CGRect(origin: .zero, size: targetSize))
//        }
//        // 将缩略图保存到缓存
//        self.thumbnailCache.setObject(thumbnail, forKey: urlKey)
//        completion(thumbnail)
//    }
//    
//    // 获取 LivePhoto 的静态图，生成缩略图并缓存
//    func fetchLivePhotoThumbnail(for asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let cacheKey = NSString(string: asset.localIdentifier)
//        // 检查缓存中是否已经有该缩略图
//        if let cachedThumbnail = thumbnailCache.object(forKey: cacheKey) {
//            completion(cachedThumbnail)
//            return
//        }
//        
//        // 使用 PHImageManager 异步获取静态图
//        let options = PHImageRequestOptions()
//        options.isSynchronous = false
//        options.deliveryMode = .highQualityFormat
//        options.isNetworkAccessAllowed = true
//        
//        thumbnailRequestQueue.async {
//            if self.currentThumbnailRequests < self.maxConcurrentThumbnailRequests {
//                self.currentThumbnailRequests += 1
//                
//                PHImageManager.default().requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFit, options: options) { image, info in
//                    if let image = image {
//                        DispatchQueue.main.async {
//                            // 缓存缩略图
//                            self.thumbnailCache.setObject(image, forKey: cacheKey)
//                            completion(image)
//                        }
//                    } else {
//                        DispatchQueue.main.async {
//                            completion(nil)
//                        }
//                    }
//                    self.currentThumbnailRequests -= 1
//                }
//            } else {
//                // 延迟请求，避免并发超限
//                DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
//                    self.fetchLivePhotoThumbnail(for: asset, targetSize: targetSize, completion: completion)
//                }
//            }
//        }
//    }
//    
//    // 获取视频 PHAsset 的第一帧缩略图并缓存
//    func fetchVideoAssetThumbnail(for asset: PHAsset, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let cacheKey = NSString(string: asset.localIdentifier)
//        
//        // 检查缓存中是否已有缩略图
//        if let cachedThumbnail = thumbnailCache.object(forKey: cacheKey) {
//            completion(cachedThumbnail)
//            return
//        }
//        // 异步获取视频的第一帧
//        let options = PHVideoRequestOptions()
//        options.isNetworkAccessAllowed = true
//        
//        PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { [self] avAsset, _, _ in
//            guard let avAsset = avAsset else {
//                completion(nil)
//                return
//            }
//            // 生成视频缩略图
//            self.generateThumbnailFromAVAsset(avAsset: avAsset, targetSize: targetSize, cacheKey: cacheKey, completion: completion)
//        }
//    }
//    
//    // 获取视频 URL 的第一帧缩略图并缓存
//    func fetchVideoUrlThumbnail(for url: URL, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let cacheKey = NSString(string: url.absoluteString)
//        // 检查缓存
//        if let cachedThumbnail = thumbnailCache.object(forKey: cacheKey) {
//            completion(cachedThumbnail)
//            return
//        }
//        let avAsset = AVAsset(url: url)
//        
//        // 生成缩略图
//        generateThumbnailFromAVAsset(avAsset: avAsset, targetSize: targetSize, cacheKey: cacheKey, completion: completion)
//    }
//    
//    // 使用 AVAssetImageGenerator 生成缩略图
//    private func generateThumbnailFromAVAsset(avAsset: AVAsset, targetSize: CGSize, cacheKey: NSString, completion: @escaping (UIImage?) -> Void) {
//        let imageGenerator = AVAssetImageGenerator(asset: avAsset)
//        imageGenerator.appliesPreferredTrackTransform = true
//        imageGenerator.maximumSize = targetSize
//        
//        // 请求第一帧
//        let time = CMTime(seconds: 0.0, preferredTimescale: 60)
//        
//        DispatchQueue.global().async {
//            do {
//                let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
//                let thumbnail = UIImage(cgImage: cgImage)
//                
//                // 缓存缩略图
//                self.thumbnailCache.setObject(thumbnail, forKey: cacheKey)
//                
//                // 主线程更新 UI
//                DispatchQueue.main.async {
//                    completion(thumbnail)
//                }
//            } catch {
//                DispatchQueue.main.async {
//                    print("Error generating thumbnail: \(error)")
//                    completion(nil)
//                }
//            }
//        }
//    }
//    
//    // 调整图片大小，生成缩略图
//    private func resizeImage(image: UIImage, targetSize: CGSize) -> UIImage? {
//        let size = image.size
//        let widthRatio = targetSize.width / size.width
//        let heightRatio = targetSize.height / size.height
//        let newSize = widthRatio > heightRatio ? CGSize(width: size.width * heightRatio, height: size.height * heightRatio) : CGSize(width: size.width * widthRatio, height: size.height * widthRatio)
//        
//        let renderer = UIGraphicsImageRenderer(size: newSize)
//        let resizedImage = renderer.image { _ in
//            image.draw(in: CGRect(origin: .zero, size: newSize))
//        }
//        
//        return resizedImage
//    }
//}
