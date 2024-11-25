//
//  LexarFileHash.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/2.
//

import UIKit
import CryptoKit
import Foundation

struct LexarFileHashConfig {
    static let eachReadLength = 4096 // 基本单位 4KB
    static let smallFileBufferSize: Int64 = 1 * 1024 * 1024 // 1 MB
    static let largeFileThreshold: Int64 = 8 * 1024 * 1024 // 8 MB
    static let hashChunkSize: Int64 = 64 * 1024 // 64 KB
}

// MARK: -- [CryptoKit] Hash Implementation Begin --[Autorelease]
class LexarFileHash: NSObject {
    static let shared = LexarFileHash()
    private var shouldCancel = false

    /// Calculate SHA256 hash for the given file URL
    func calculateFileHash(fileURL: URL) -> String? {
        let startTime = Date()
        guard !shouldCancel else {
            logError("[calculateFileHash] -- Task was cancelled.")
            return nil
        }

        do {
            let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
            let fileSize = fileAttributes[.size] as? Int64 ?? 0

            if fileSize > LexarFileHashConfig.largeFileThreshold {
                logInfo("[calculateFileHash] [Large File] -- \(fileURL.lastPathComponent), size: \(fileSize) bytes")
                let result = calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
                logInfo("[calculateFileHash] [Large File] -- Finished in \(Date().timeIntervalSince(startTime)) seconds")
                return result
            } else {
                logInfo("[calculateFileHash] [Small File] -- \(fileURL.lastPathComponent), size: \(fileSize) bytes")
                let result = calculateHashForSmallFile(fileURL: fileURL)
                logInfo("[calculateFileHash] [Small File] -- Finished in \(Date().timeIntervalSince(startTime)) seconds")
                return result
            }
        } catch {
            logError("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
            return nil
        }
    }

    private func calculateHashForSmallFile_old(fileURL: URL) -> String? {
        let startTime = Date()
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            logError("[calculateHashForSmallFile] -- Failed to open file: \(fileURL.lastPathComponent)")
            return nil
        }

        defer {
            do {
                try fileHandle.close()
            } catch {
                logError("[calculateHashForSmallFile] -- Failed to close file: \(error.localizedDescription)")
            }
        }

        var hasher = SHA256()
        let bufferSize = 4 * 1024 * 1024 // 4 MB

        while !shouldCancel {
            let chunkStartTime = Date()
            do {
//                let data = NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
                let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
                if data.isEmpty {
                    logInfo("[calculateHashForSmallFile] -- End of file reached: \(fileURL.lastPathComponent)")
                    break
                }
                hasher.update(data: data)
                logInfo("[calculateHashForSmallFile] -- Processed chunk in \(Date().timeIntervalSince(chunkStartTime)) seconds")
            } catch {
                logError("[calculateHashForSmallFile] -- Error reading file: \(error.localizedDescription)")
                return nil
            }
        }

        guard !shouldCancel else {
            logError("[calculateHashForSmallFile] -- Task was cancelled.")
            return nil
        }

        let digest = hasher.finalize()
        logInfo("[calculateHashForSmallFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
        return digest.map { String(format: "%02x", $0) }.joined()
    }
    
    /// Calculate SHA256 hash for small files
    private func calculateHashForSmallFile(fileURL: URL) -> String? {
        let startTime = Date()

        // 打开文件句柄
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            logError("[calculateHashForSmallFile] -- Failed to open file: \(fileURL.lastPathComponent)")
            return nil
        }

        defer {
            do {
                try fileHandle.close()
            } catch {
                logError("[calculateHashForSmallFile] -- Failed to close file: \(error.localizedDescription)")
            }
        }

        // 初始化哈希计算
        var hasher = SHA256()
        var bufferSize = 512 * 1024 // 初始缓冲区大小 512 KB

        var shouldExit = false

        while !shouldCancel && !shouldExit {
            autoreleasepool {
                do {
                    let currentOffset = try fileHandle.offset()
                    let fileSize = try fileHandle.seekToEnd()

                    // 检查偏移是否合法
                    guard currentOffset < fileSize else {
                        logInfo("[calculateHashForSmallFile] -- End of file reached: \(fileURL.lastPathComponent)")
                        shouldExit = true
                        return
                    }

                    // 重置到之前的偏移
                    try fileHandle.seek(toOffset: currentOffset)

                    // 动态调整缓冲区大小，避免浪费内存
                    let remainingBytes = fileSize - currentOffset
                    bufferSize = min(Int(remainingBytes), bufferSize)

                    let chunkStartTime = Date()
                    
                    let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
//                    let data = try fileHandle.read(upToCount: bufferSize) ?? Data()
                    if data.isEmpty {
                        // 文件结束时退出
                        logInfo("[calculateHashForSmallFile] -- End of file reached: \(fileURL.lastPathComponent)")
                        shouldExit = true
                        return
                    }

                    // 更新哈希值
                    hasher.update(data: data)
                    logInfo("[calculateHashForSmallFile] -- Processed chunk of size \(data.count) bytes in \(Date().timeIntervalSince(chunkStartTime)) seconds")
                } catch {
                    logError("[calculateHashForSmallFile] -- Error reading file: \(error.localizedDescription)")
                    shouldExit = true
                    return
                }
            }
        }

        // 检查是否被取消
        guard !shouldCancel else {
            logError("[calculateHashForSmallFile] -- Task was cancelled.")
            return nil
        }

        // 完成哈希计算
        let digest = hasher.finalize()
        let hashString = digest.map { String(format: "%02x", $0) }.joined()
        logInfo("[calculateHashForSmallFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds, Hash: \(hashString)")
        return hashString
    }
    
    private func calculateHashForLargeFile_old(fileURL: URL, fileSize: Int64) -> String? {
        // 尝试打开文件句柄
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            logError("[calculateHashForLargeFile] Failed to open file: \(fileURL.lastPathComponent)")
            return nil
        }
        
        // **文件句柄有效性检查**
        guard fileHandle.offsetInFile < UInt64(fileSize) else {
            logError("[calculateHashForLargeFile] Invalid file handle or offset.")
            return nil
        }

        defer {
            do {
                try fileHandle.close()
            } catch {
                logError("[calculateHashForLargeFile] Failed to close file: \(error.localizedDescription)")
            }
        }

        var hasher = SHA256() // 创建哈希器
        let offsets: [Int64] = [
            0,
            fileSize / 2,
            max(0, fileSize - LexarFileHashConfig.hashChunkSize)
        ]

        var shouldExit = false // 标志任务是否需要中断

        for (index, offset) in offsets.enumerated() {
            autoreleasepool {
                do {
                    // 检查设备是否仍可访问
                    guard FileManager.default.fileExists(atPath: fileURL.path) else {
                        logError("[calculateHashForLargeFile] Device disconnected or file unavailable: \(fileURL.lastPathComponent)")
                        shouldExit = true
                        return
                    }

                    // 检查偏移是否合法
                    guard offset < fileSize else {
                        logError("[calculateHashForLargeFile] Invalid offset \(offset). File size: \(fileSize).")
                        shouldExit = true
                        return
                    }

                    // 调整文件句柄到指定偏移位置
                    try fileHandle.seek(toOffset: UInt64(offset))

                    // 读取数据块并显式拷贝
                    let rawData = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(LexarFileHashConfig.hashChunkSize))
                    guard !rawData.isEmpty else {
                        logInfo("[calculateHashForLargeFile] End of file reached at chunk \(index + 1).")
                        return
                    }

                    let data = NSData(data: rawData) as Data // 显式拷贝数据，防止原始数据未被及时释放

                    // 文件最初是可用的，但在某次读写后，设备被移除
                    // 下一次操作会因为句柄失效或文件被移除而失败
                    // **检查文件句柄是否有效**
                    guard try fileHandle.offset() <= fileSize else {
                        logError("[calculateHashForLargeFile] File handle invalid after read operation.")
                        shouldExit = true
                        return
                    }
                    
                    // 更新哈希器
                    hasher.update(data: data)
                    logInfo("[calculateHashForLargeFile] Chunk \(index + 1) processed successfully.")

                } catch {
                    // 记录异常日志
                    logError("[calculateHashForLargeFile] Error at chunk \(index + 1): \(error.localizedDescription)")
                    shouldExit = true
                    return
                }
            }
            if shouldExit { break } // 如果需要中断任务，跳出循环
        }

        return shouldExit ? nil : hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
    
    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
        let startTime = Date()
        
        // 打开文件句柄
        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
            logError("[calculateHashForLargeFile] -- Failed to open file: \(fileURL.lastPathComponent)")
            return nil
        }
        
        defer {
            do {
                try fileHandle.close()
            } catch {
                logError("[calculateHashForLargeFile] -- Failed to close file: \(error.localizedDescription)")
            }
        }
        
        // 初始化哈希计算
        var hasher = SHA256()
        let chunkSize = Int(LexarFileHashConfig.hashChunkSize) // 每次读取的块大小
        let offsets: [Int64] = [
            0,                                 // 文件开头
            fileSize / 2,                      // 文件中间
            max(0, fileSize - Int64(chunkSize)) // 文件结尾
        ]
        var shouldExit = false
        
        // 验证文件句柄是否有效
        do {
            _ = try fileHandle.offset()
        } catch {
            logError("[calculateHashForLargeFile] -- File handle invalid at the beginning: \(error.localizedDescription)")
            return nil
        }
        
        for (index, offset) in offsets.enumerated() {
            autoreleasepool {
                do {
                    // 检查文件是否存在
                    guard FileManager.default.fileExists(atPath: fileURL.path) else {
                        logError("[calculateHashForLargeFile] -- File unavailable or removed.")
                        shouldExit = true
                        return
                    }
                    
                    // 检查偏移是否合法
                    guard offset < fileSize else {
                        logError("[calculateHashForLargeFile] -- Invalid offset \(offset). File size: \(fileSize).")
                        shouldExit = true
                        return
                    }
                    
//                    // 使用顺序读取代替 `seek`，跳过到目标偏移
//                    var bytesToSkip = offset
//                    while bytesToSkip > 0 {
//                        let skipChunkSize = min(bytesToSkip, Int64(chunkSize))
//                        _ = try fileHandle.read(upToCount: Int(skipChunkSize))
//                        bytesToSkip -= skipChunkSize
//                    }
                    
                    // **使用 seek 跳到目标位置**
                    do {
                        // 验证文件句柄有效性
                        _ = try fileHandle.offset()
                    } catch {
                        logError("[calculateHashForLargeFile] -- File handle invalid or inaccessible before seek: \(error.localizedDescription)")
                        shouldExit = true
                        return
                    }
                    
                    // **使用 seek 跳到目标位置**
                    do {
                        try fileHandle.seek(toOffset: UInt64(offset))
                    } catch {
                        logError("[calculateHashForLargeFile] -- Seek failed at offset \(offset): \(error.localizedDescription)")
                        shouldExit = true
                        return
                    }
                    
                    // 读取目标块
                    let data = try fileHandle.read(upToCount: chunkSize) ?? Data()
                    guard !data.isEmpty else {
                        logInfo("[calculateHashForLargeFile] -- End of file reached at chunk \(index + 1).")
                        return
                    }
                    
                    // 更新哈希值
                    hasher.update(data: data)
                    logInfo("[calculateHashForLargeFile] -- Processed chunk \(index + 1) successfully.")
                } catch {
                    logError("[calculateHashForLargeFile] -- Error processing chunk \(index + 1): \(error.localizedDescription)")
                    shouldExit = true
                    return
                }
            }
            
            if shouldExit { break }
        }
        
        // 检查是否被取消
        guard !shouldCancel else {
            logError("[calculateHashForLargeFile] -- Task was cancelled.")
            return nil
        }
        
        // 完成哈希计算
        let digest = hasher.finalize()
        let hashString = digest.map { String(format: "%02x", $0) }.joined()
        logInfo("[calculateHashForLargeFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds, Hash: \(hashString)")
        return hashString
    }
    
    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
         guard let hash1 = calculateFileHash(fileURL: fileURL1),
               let hash2 = calculateFileHash(fileURL: fileURL2) else {
             logError("[areFilesEqual] -- Error calculating file hashes.")
             return false
         }
         return hash1 == hash2
     }
    
    /// Cancel the current task
    func cancelCurrentTask() {
        shouldCancel = true
        logError("[cancelCurrentTask] -- Task cancelled.")
    }
    
    /// Reset the cancellation flag
    func resetCancellation() {
        shouldCancel = false
        logError("[resetCancellation] -- Task cancellation reset.")
    }

    // Logging
    private func logInfo(_ message: String) {
        print(message:"[INFO] \(message)")
    }

    private func logError(_ message: String) {
        print(message:"[ERROR] \(message)")
    }
    

}

// MARK: -- [CryptoKit] Hash Implementation End  --[Autorelease]
