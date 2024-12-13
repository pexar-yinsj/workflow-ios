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
