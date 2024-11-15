//
//  LexarFileHash.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/2.
//

import UIKit
import CryptoKit
import Foundation
import CryptoSwift

struct LexarFileHashConfig {
    static let eachReadLength = 4096
    
    static let largeFileThreshold: Int64 = 20 * 1024 * 1024 // 50 MB
    static let hashChunkSize: Int64 = 4 * 1024 * 1024 // 4 MB
}


//class LexarFileHash: NSObject {
//    static let shared = LexarFileHash()
//    private var shouldCancel = false
//    
//    func calculateFileHash(fileURL: URL) -> SHA256Digest? {
//        let bufferSize = 1024 * 1024 // 1MB
//        var hash = SHA256()
//        do {
//            let fileHandle = try FileHandle(forReadingFrom: fileURL)
//            defer {
//                fileHandle.closeFile()
//            }
//            while !shouldCancel && autoreleasepool(invoking: {
//                do {
//                    // Attempt to read data using the helper method
//                    let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
//                    
//                    // Process data if successful
//                    guard data.count > 0 else { return true } // Exit loop if no more data
//                    hash.update(data: data)
//                    return false // Continue loop if read was successful
//                } catch {
//                    // Handle the error if data reading failed
//                    print("[calculateFileHash]-- Error reading file: \(error.localizedDescription)")
//                    return true // Break loop on error
//                }
//                
//            }) {}
//            
//            if shouldCancel {
//                print("[calculateFileHash] --shouldCancel: \(shouldCancel)")
//            }
//           
//            return shouldCancel ? nil : hash.finalize() // Return nil if canceled
//        } catch {
//            print("[calculateFileHash] -- Catch Error: \(error)")
//            return nil
//        }
//        
//    }
//
//    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
//        guard let hash1 = calculateFileHash(fileURL: fileURL1),
//              let hash2 = calculateFileHash(fileURL: fileURL2) else {
//            return false
//        }
//        return hash1 == hash2
//    }
//    
//    func cancelCurrentTask()
//    {
//        shouldCancel = true // Set cancel flag to true
//    }
//    
//    func resetCancellation() {
//        shouldCancel = false
//    }
//}

//class LexarFileHash: NSObject {
//    static let shared = LexarFileHash()
//    private var shouldCancel = false
//    
//    /// Calculate MD5 hash for the given file URL
//    func calculateFileHash(fileURL: URL) -> String? {
//        do {
//            // Determine file size
//            let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
//            let fileSize = fileAttributes[.size] as? Int64 ?? 0
//            
//            if fileSize > LexarFileHashConfig.largeFileThreshold {
//                return calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
//            } else {
//                return calculateHashForSmallFile(fileURL: fileURL)
//            }
//        } catch {
//            print("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
//            return nil
//        }
//    }
//    
//    /// Calculate MD5 hash for small files
//    private func calculateHashForSmallFile(fileURL: URL) -> String? {
//        var md5 = MD5()
//        let bufferSize = 1024 * 1024 // 1 MB
//        do {
//            let fileHandle = try FileHandle(forReadingFrom: fileURL)
//            defer { fileHandle.closeFile() }
//            
//            while !shouldCancel && autoreleasepool(invoking: {
//                do {
//                    let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
//                                 
//                    // Ensure the data is not empty
//                    guard !data.isEmpty else { return true } // Exit loop if no more data
//                    
//                    try md5.update(withBytes: data.bytes, isLast: false)
//                    return false
//                } catch {
//                    print("[calculateFileHash] -- Error reading file: \(error.localizedDescription)")
//                    return true // Break loop on error
//                }
//            }) {}
//            
//            if shouldCancel {
//                print("[calculateFileHash] -- Cancelled")
//                return nil
//            }
//            
//            // Finalize the hash
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            return hashBytes.toHexString()
//        } catch {
//            print("[calculateFileHash] -- Error: \(error.localizedDescription)")
//            return nil
//        }
//    }
//    
//    /// Calculate MD5 hash for large files
//    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
//        var md5 = MD5()
//        do {
//            let fileHandle = try FileHandle(forReadingFrom: fileURL)
//            defer { fileHandle.closeFile() }
//            
//            // Hash first chunk
//            try hashChunk(fileHandle: fileHandle, md5: &md5, offset: 0, isLast: false)
//            
//            // Hash middle chunk
//            let middleOffset = fileSize / 2
//            try hashChunk(fileHandle: fileHandle, md5: &md5, offset: middleOffset, isLast: false)
//            
//            // Hash last chunk
//            let lastChunkOffset = max(0, fileSize - LexarFileHashConfig.hashChunkSize)
//            try hashChunk(fileHandle: fileHandle, md5: &md5, offset: lastChunkOffset, isLast: true)
//            
//            // Finalize the hash
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            return hashBytes.toHexString()
//        } catch {
//            print("[calculateHashForLargeFile] -- Error: \(error.localizedDescription)")
//            return nil
//        }
//    }
//    
//    /// Hash a specific chunk of the file
//    private func hashChunk(fileHandle: FileHandle, md5: inout MD5, offset: Int64, isLast: Bool) throws {
//        do {
//            try fileHandle.seek(toOffset: UInt64(offset))
//            
//            let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(LexarFileHashConfig.hashChunkSize))
//                         
//            // Ensure the data is not empty
//            guard !data.isEmpty else { return } // Exit loop if no more data
//            
//            try md5.update(withBytes: data.bytes, isLast: isLast)
//        } catch {
//            print("[hashChunk] -- Error hashing chunk at offset \(offset): \(error.localizedDescription)")
//            throw error
//        }
//    }
//    
//    /// Compare two files based on their MD5 hashes
//    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
//        guard let hash1 = calculateFileHash(fileURL: fileURL1),
//              let hash2 = calculateFileHash(fileURL: fileURL2) else {
//            return false
//        }
//        return hash1 == hash2
//    }
//    
//    /// Cancel the current task
//    func cancelCurrentTask() {
//        shouldCancel = true
//    }
//    
//    /// Reset the cancellation flag
//    func resetCancellation() {
//        shouldCancel = false
//    }
//}

class LexarFileHash: NSObject {
    static let shared = LexarFileHash()
    private var shouldCancel = false
    
    /// Calculate MD5 hash for the given file URL
    func calculateFileHash(fileURL: URL) -> String? {
        do {
            // Determine file size
            let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
            let fileSize = fileAttributes[.size] as? Int64 ?? 0
            
            if shouldCancel {
                logError("[calculateFileHash] -- Task was cancelled before starting.")
                return nil
            }
            
            if fileSize > LexarFileHashConfig.largeFileThreshold {
                return calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
            } else {
                return calculateHashForSmallFile(fileURL: fileURL)
            }
        } catch {
            logError("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Calculate MD5 hash for small files
    private func calculateHashForSmallFile(fileURL: URL) -> String? {
        var md5 = MD5()
        let bufferSize = 1024 * 1024 // 1 MB
        do {
            let fileHandle = try FileHandle(forReadingFrom: fileURL)
            defer { fileHandle.closeFile() }
            
            while !shouldCancel && autoreleasepool(invoking: {
                do {
                    let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
                    
                    guard !data.isEmpty else {
                        logError("[calculateHashForSmallFile] -- Reached end of file.")
                        return true // Exit loop if no more data
                    }
                    
                    try md5.update(withBytes: data.bytes, isLast: false)
                    return false
                } catch {
                    logError("[calculateHashForSmallFile] -- Error reading file: \(error.localizedDescription)")
                    return true // Break loop on error
                }
            }) {}
            
            if shouldCancel {
                logError("[calculateHashForSmallFile] -- Task was cancelled.")
                return nil
            }
            
            let hashBytes = try md5.update(withBytes: [], isLast: true)
            return hashBytes.toHexString()
        } catch {
            logError("[calculateHashForSmallFile] -- Error: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Calculate MD5 hash for large files
    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
        var md5 = MD5()
        do {
            let fileHandle = try FileHandle(forReadingFrom: fileURL)
            defer { fileHandle.closeFile() }
            
            if shouldCancel {
                logError("[calculateHashForLargeFile] -- Task was cancelled before processing.")
                return nil
            }
            
            print(message: "[calculateHashForLargeFile] 有文件开始拷贝")
            
            // Process chunks
            try hashChunk(fileHandle: fileHandle, md5: &md5, offset: 0, isLast: false) // First chunk
            
            if !shouldCancel {
                let middleOffset = fileSize / 2
                try hashChunk(fileHandle: fileHandle, md5: &md5, offset: middleOffset, isLast: false) // Middle chunk
            } else {
                logError("[calculateHashForLargeFile] -- Task was cancelled during middle chunk.")
                return nil
            }
            
            if !shouldCancel {
                let lastChunkOffset = max(0, fileSize - LexarFileHashConfig.hashChunkSize)
                try hashChunk(fileHandle: fileHandle, md5: &md5, offset: lastChunkOffset, isLast: true) // Last chunk
            } else {
                logError("[calculateHashForLargeFile] -- Task was cancelled during last chunk.")
                return nil
            }
            
            let hashBytes = try md5.update(withBytes: [], isLast: true)
            return hashBytes.toHexString()
        } catch {
            logError("[calculateHashForLargeFile] -- Error: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Hash a specific chunk of the file
    private func hashChunk(fileHandle: FileHandle, md5: inout MD5, offset: Int64, isLast: Bool) throws {
        guard !shouldCancel else {
            logError("[hashChunk] -- Task was cancelled before processing offset \(offset).")
            return
        }
        
        do {
            try fileHandle.seek(toOffset: UInt64(offset))
            let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(LexarFileHashConfig.hashChunkSize))
            
            guard !data.isEmpty else {
                logError("[hashChunk] -- No data at offset \(offset).")
                return
            }
            
            try md5.update(withBytes: data.bytes, isLast: isLast)
        } catch {
            logError("[hashChunk] -- Error at offset \(offset): \(error.localizedDescription)")
            throw error
        }
    }
    
    /// Compare two files based on their MD5 hashes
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
        print("[cancelCurrentTask] -- Task cancelled.")
    }
    
    /// Reset the cancellation flag
    func resetCancellation() {
        shouldCancel = false
        print("[resetCancellation] -- Task cancellation reset.")
    }
    
    /// Log errors
    private func logError(_ message: String) {
        // Add centralized logging here if needed, e.g., send to a server or save to a file
        print(message)
    }
}
