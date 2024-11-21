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
    static let smallFileBufferSize: Int64 = 1024 * 1024 // 4 MB
    static let largeFileThreshold: Int64 = 8 * 1024 * 1024 //2 MB
    static let hashChunkSize: Int64 = 100 * 1024 // 1 MB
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
//            if shouldCancel {
//                logError("[calculateFileHash] -- Task was cancelled before starting.")
//                return nil
//            }
//            
//            if fileSize > LexarFileHashConfig.largeFileThreshold {
//                return calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
//            } else {
//                return calculateHashForSmallFile(fileURL: fileURL)
//            }
//        } catch {
//            logError("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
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
//                    guard !data.isEmpty else {
//                        logError("[calculateHashForSmallFile] -- Reached end of file.")
//                        return true // Exit loop if no more data
//                    }
//                    
//                    try md5.update(withBytes: data.bytes, isLast: false)
//                    return false
//                } catch {
//                    logError("[calculateHashForSmallFile] -- Error reading file: \(error.localizedDescription)")
//                    return true // Break loop on error
//                }
//            }) {}
//            
//            if shouldCancel {
//                logError("[calculateHashForSmallFile] -- Task was cancelled.")
//                return nil
//            }
//            
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForSmallFile] -- Error: \(error.localizedDescription)")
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
//            if shouldCancel {
//                logError("[calculateHashForLargeFile] -- Task was cancelled before processing.")
//                return nil
//            }
//            
//            print(message: "[calculateHashForLargeFile] 有文件开始拷贝")
//            
//            // Process chunks
//            try hashChunk(fileHandle: fileHandle, md5: &md5, offset: 0, isLast: false) // First chunk
//            
//            if !shouldCancel {
//                let middleOffset = fileSize / 2
//                try hashChunk(fileHandle: fileHandle, md5: &md5, offset: middleOffset, isLast: false) // Middle chunk
//            } else {
//                logError("[calculateHashForLargeFile] -- Task was cancelled during middle chunk.")
//                return nil
//            }
//            
//            if !shouldCancel {
//                let lastChunkOffset = max(0, fileSize - LexarFileHashConfig.hashChunkSize)
//                try hashChunk(fileHandle: fileHandle, md5: &md5, offset: lastChunkOffset, isLast: true) // Last chunk
//            } else {
//                logError("[calculateHashForLargeFile] -- Task was cancelled during last chunk.")
//                return nil
//            }
//            
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForLargeFile] -- Error: \(error.localizedDescription)")
//            return nil
//        }
//    }
//    
//    /// Hash a specific chunk of the file
//    private func hashChunk(fileHandle: FileHandle, md5: inout MD5, offset: Int64, isLast: Bool) throws {
//        guard !shouldCancel else {
//            logError("[hashChunk] -- Task was cancelled before processing offset \(offset).")
//            return
//        }
//        
//        do {
//            try fileHandle.seek(toOffset: UInt64(offset))
//            let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(LexarFileHashConfig.hashChunkSize))
//            
//            guard !data.isEmpty else {
//                logError("[hashChunk] -- No data at offset \(offset).")
//                return
//            }
//            
//            try md5.update(withBytes: data.bytes, isLast: isLast)
//        } catch {
//            logError("[hashChunk] -- Error at offset \(offset): \(error.localizedDescription)")
//            throw error
//        }
//    }
//    
//    /// Compare two files based on their MD5 hashes
//    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
//        guard let hash1 = calculateFileHash(fileURL: fileURL1),
//              let hash2 = calculateFileHash(fileURL: fileURL2) else {
//            logError("[areFilesEqual] -- Error calculating file hashes.")
//            return false
//        }
//        return hash1 == hash2
//    }
//    
//    /// Cancel the current task
//    func cancelCurrentTask() {
//        shouldCancel = true
//        print("[cancelCurrentTask] -- Task cancelled.")
//    }
//    
//    /// Reset the cancellation flag
//    func resetCancellation() {
//        shouldCancel = false
//        print("[resetCancellation] -- Task cancellation reset.")
//    }
//    
//    /// Log errors
//    private func logError(_ message: String) {
//        // Add centralized logging here if needed, e.g., send to a server or save to a file
//        print(message)
//    }
//}

//class LexarFileHash: NSObject {
//    static let shared = LexarFileHash()
//    private var shouldCancel = false
//
//    /// Calculate MD5 hash for the given file URL
//    func calculateFileHash(fileURL: URL) -> String? {
//        guard !shouldCancel else {
//            logError("[calculateFileHash] -- Task was cancelled.")
//            return nil
//        }
//        do {
//            // Determine file size
//            let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
//            let fileSize = fileAttributes[.size] as? Int64 ?? 0
//            
//            return fileSize > LexarFileHashConfig.largeFileThreshold
//                ? calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
//                : calculateHashForSmallFile(fileURL: fileURL)
//        } catch {
//            logError("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Calculate MD5 hash for small files
//    private func calculateHashForSmallFile(fileURL: URL) -> String? {
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForSmallFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//        defer { fileHandle.closeFile() }
//
//        var md5 = MD5()
//        let bufferSize = 4 * 1024 * 1024  // 1 MB
//
//        while !shouldCancel {
//            let data = fileHandle.readData(ofLength: bufferSize)
//            if data.isEmpty {
//                logError("[calculateHashForSmallFile] -- Reached end of file: \(fileURL.lastPathComponent)")
//                break
//            }
//            do {
//                try md5.update(withBytes: data.bytes, isLast: false)
//            } catch {
//                logError("[calculateHashForSmallFile] -- Error updating MD5: \(error.localizedDescription)")
//                return nil
//            }
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForSmallFile] -- Task was cancelled.")
//            return nil
//        }
//
//        do {
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForSmallFile] -- Error finalizing hash: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Calculate MD5 hash for large files
//    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForLargeFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//        defer { fileHandle.closeFile() }
//
//        var md5 = MD5()
//
//        let offsets: [Int64] = [
//            0,
//            fileSize / 2,
//            max(0, fileSize - LexarFileHashConfig.hashChunkSize)
//        ]
//        
//        for (index, offset) in offsets.enumerated() {
//            guard !shouldCancel else {
//                logError("[calculateHashForLargeFile] -- Task was cancelled during chunk \(index + 1).")
//                return nil
//            }
//            do {
//                try hashChunk(fileHandle: fileHandle, md5: &md5, offset: offset, isLast: index == offsets.count - 1)
//            } catch {
//                logError("[calculateHashForLargeFile] -- Error hashing chunk \(index + 1): \(error.localizedDescription)")
//                return nil
//            }
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForLargeFile] -- Task was cancelled.")
//            return nil
//        }
//
//        do {
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForLargeFile] -- Error finalizing hash: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Hash a specific chunk of the file
//    private func hashChunk(fileHandle: FileHandle, md5: inout MD5, offset: Int64, isLast: Bool) throws {
//        guard !shouldCancel else {
//            logError("[hashChunk] -- Task was cancelled before processing offset \(offset).")
//            return
//        }
//
//        try fileHandle.seek(toOffset: UInt64(offset))
//        let data = fileHandle.readData(ofLength: Int(LexarFileHashConfig.hashChunkSize))
//
//        guard !data.isEmpty else {
//            logError("[hashChunk] -- No data at offset \(offset).")
//            return
//        }
//
//        try md5.update(withBytes: data.bytes, isLast: isLast)
//    }
//
//    /// Compare two files based on their MD5 hashes
//    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
//        guard let hash1 = calculateFileHash(fileURL: fileURL1),
//              let hash2 = calculateFileHash(fileURL: fileURL2) else {
//            logError("[areFilesEqual] -- Error calculating file hashes.")
//            return false
//        }
//        return hash1 == hash2
//    }
//
//    /// Cancel the current task
//    func cancelCurrentTask() {
//        shouldCancel = true
//        logError("[cancelCurrentTask] -- Task cancelled.")
//    }
//
//    /// Reset the cancellation flag
//    func resetCancellation() {
//        shouldCancel = false
//        logError("[resetCancellation] -- Task cancellation reset.")
//    }
//
//    /// Log errors
//    private func logError(_ message: String) {
//        print(message)
//    }
//}


//class LexarFileHash: NSObject {
//    static let shared = LexarFileHash()
//    private var shouldCancel = false
//
//    /// Calculate MD5 hash for the given file URL
//    func calculateFileHash(fileURL: URL) -> String? {
//        let startTime = Date()
//        guard !shouldCancel else {
//            logError("[calculateFileHash] -- Task was cancelled.")
//            return nil
//        }
//        do {
//            // Determine file size
//            let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
//            let fileSize = fileAttributes[.size] as? Int64 ?? 0
//            
//            if fileSize > LexarFileHashConfig.largeFileThreshold {
//                logInfo("[calculateFileHash] [Large File] -- Starting hash calculation for: \(fileURL.lastPathComponent), size: \(fileSize) bytes")
//                let result = calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
//                logInfo("[calculateFileHash] [Large File] -- Finished hash calculation in \(Date().timeIntervalSince(startTime)) seconds")
//                return result
//            } else {
//                logInfo("[calculateFileHash] [Small File] -- Starting hash calculation for: \(fileURL.lastPathComponent), size: \(fileSize) bytes")
//                let result = calculateHashForSmallFile(fileURL: fileURL)
//                logInfo("[calculateFileHash] [Small File] -- Finished hash calculation in \(Date().timeIntervalSince(startTime)) seconds")
//                return result
//            }
//        } catch {
//            logError("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Calculate MD5 hash for small files
//    private func calculateHashForSmallFile(fileURL: URL) -> String? {
//        let startTime = Date()
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForSmallFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//        defer { fileHandle.closeFile() }
//
//        var md5 = MD5()
//        let bufferSize = 4 * 1024 * 1024  // 4 MB
//
//        while !shouldCancel {
//            let chunkStartTime = Date()
//            let data = fileHandle.readData(ofLength: bufferSize)
//            if data.isEmpty {
//                logInfo("[calculateHashForSmallFile] -- Reached end of file: \(fileURL.lastPathComponent)")
//                break
//            }
//            do {
//                try md5.update(withBytes: data.bytes, isLast: false)
//            } catch {
//                logError("[calculateHashForSmallFile] -- Error updating MD5: \(error.localizedDescription)")
//                return nil
//            }
//            logInfo("[calculateHashForSmallFile] -- Processed chunk in \(Date().timeIntervalSince(chunkStartTime)) seconds")
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForSmallFile] -- Task was cancelled.")
//            return nil
//        }
//
//        do {
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            logInfo("[calculateHashForSmallFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForSmallFile] -- Error finalizing hash: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Calculate MD5 hash for large files
//    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
//        let startTime = Date()
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForLargeFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//        defer { fileHandle.closeFile() }
//
//        var md5 = MD5()
//
//        let offsets: [Int64] = [
//            0,
//            fileSize / 2,
//            max(0, fileSize - LexarFileHashConfig.hashChunkSize)
//        ]
//        
//        for (index, offset) in offsets.enumerated() {
//            let chunkStartTime = Date()
//            guard !shouldCancel else {
//                logError("[calculateHashForLargeFile] -- Task was cancelled during chunk \(index + 1).")
//                return nil
//            }
//            do {
//                try hashChunk(fileHandle: fileHandle, md5: &md5, offset: offset, isLast: index == offsets.count - 1)
//                logInfo("[calculateHashForLargeFile] -- Chunk \(index + 1) processed in \(Date().timeIntervalSince(chunkStartTime)) seconds")
//            } catch {
//                logError("[calculateHashForLargeFile] -- Error hashing chunk \(index + 1): \(error.localizedDescription)")
//                return nil
//            }
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForLargeFile] -- Task was cancelled.")
//            return nil
//        }
//
//        do {
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            logInfo("[calculateHashForLargeFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForLargeFile] -- Error finalizing hash: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Hash a specific chunk of the file
//    private func hashChunk(fileHandle: FileHandle, md5: inout MD5, offset: Int64, isLast: Bool) throws {
//        guard !shouldCancel else {
//            logError("[hashChunk] -- Task was cancelled before processing offset \(offset).")
//            return
//        }
//
//        try fileHandle.seek(toOffset: UInt64(offset))
//        let data = fileHandle.readData(ofLength: Int(LexarFileHashConfig.hashChunkSize))
//
//        guard !data.isEmpty else {
//            logError("[hashChunk] -- No data at offset \(offset).")
//            return
//        }
//
//        try md5.update(withBytes: data.bytes, isLast: isLast)
//    }
//
//    /// Compare two files based on their MD5 hashes
//    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
//        guard let hash1 = calculateFileHash(fileURL: fileURL1),
//              let hash2 = calculateFileHash(fileURL: fileURL2) else {
//            logError("[areFilesEqual] -- Error calculating file hashes.")
//            return false
//        }
//        return hash1 == hash2
//    }
//
//    /// Cancel the current task
//    func cancelCurrentTask() {
//        shouldCancel = true
//        logError("[cancelCurrentTask] -- Task cancelled.")
//    }
//
//    /// Reset the cancellation flag
//    func resetCancellation() {
//        shouldCancel = false
//        logError("[resetCancellation] -- Task cancellation reset.")
//    }
//
//    /// Log methods
//    private func logInfo(_ message: String) {
//        print("[INFO] \(message)")
//    }
//
//    private func logError(_ message: String) {
//        print("[ERROR] \(message)")
//    }
//}

//MARK:--  [CryptoSwift]加密 Begin
//class LexarFileHash: NSObject {
//    static let shared = LexarFileHash()
//    private var shouldCancel = false
//
//    /// Calculate MD5 hash for the given file URL
//    func calculateFileHash(fileURL: URL) -> String? {
//        let startTime = Date()
//        guard !shouldCancel else {
//            logError("[calculateFileHash] -- Task was cancelled.")
//            return nil
//        }
//        do {
//            // Determine file size
//            let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
//            let fileSize = fileAttributes[.size] as? Int64 ?? 0
//            
//            if fileSize > LexarFileHashConfig.largeFileThreshold {
//                logInfo("[calculateFileHash] [Large File] -- \(fileURL.lastPathComponent), size: \(fileSize) bytes")
//                let result = calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
//                logInfo("[calculateFileHash] [Large File] -- Finished in \(Date().timeIntervalSince(startTime)) seconds")
//                return result
//            } else {
//                logInfo("[calculateFileHash] [Small File] -- \(fileURL.lastPathComponent), size: \(fileSize) bytes")
//                let result = calculateHashForSmallFile(fileURL: fileURL)
//                logInfo("[calculateFileHash] [Small File] -- Finished in \(Date().timeIntervalSince(startTime)) seconds")
//                return result
//            }
//        } catch {
//            logError("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Calculate MD5 hash for small files
//    private func calculateHashForSmallFile(fileURL: URL) -> String? {
//        let startTime = Date()
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForSmallFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//        defer { fileHandle.closeFile() }
//
//        var md5 = MD5()
//        let bufferSize = 4 * 1024 * 1024  // 4 MB
//
//        while !shouldCancel {
//            let chunkStartTime = Date()
//            do {
//                let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
//                if data.isEmpty {
//                    logInfo("[calculateHashForSmallFile] -- End of file reached: \(fileURL.lastPathComponent)")
//                    break
//                }
//                try md5.update(withBytes: data.bytes, isLast: false)
//                logInfo("[calculateHashForSmallFile] -- Processed chunk in \(Date().timeIntervalSince(chunkStartTime)) seconds")
//            } catch {
//                logError("[calculateHashForSmallFile] -- Error reading or updating MD5: \(error.localizedDescription)")
//                return nil
//            }
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForSmallFile] -- Task was cancelled.")
//            return nil
//        }
//
//        do {
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            logInfo("[calculateHashForSmallFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForSmallFile] -- Error finalizing hash: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Calculate MD5 hash for large files
//    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
//        let startTime = Date()
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForLargeFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//        defer { fileHandle.closeFile() }
//
//        var md5 = MD5()
//
//        let offsets: [Int64] = [
//            0,
//            fileSize / 2,
//            max(0, fileSize - LexarFileHashConfig.hashChunkSize)
//        ]
//        
//        for (index, offset) in offsets.enumerated() {
//            let chunkStartTime = Date()
//            guard !shouldCancel else {
//                logError("[calculateHashForLargeFile] -- Task was cancelled during chunk \(index + 1).")
//                return nil
//            }
//            do {
//                try hashChunk(fileHandle: fileHandle, md5: &md5, offset: offset, isLast: index == offsets.count - 1)
//                logInfo("[calculateHashForLargeFile] -- Chunk \(index + 1) processed in \(Date().timeIntervalSince(chunkStartTime)) seconds")
//            } catch {
//                logError("[calculateHashForLargeFile] -- Error hashing chunk \(index + 1): \(error.localizedDescription)")
//                return nil
//            }
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForLargeFile] -- Task was cancelled.")
//            return nil
//        }
//
//        do {
//            let hashBytes = try md5.update(withBytes: [], isLast: true)
//            logInfo("[calculateHashForLargeFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
//            return hashBytes.toHexString()
//        } catch {
//            logError("[calculateHashForLargeFile] -- Error finalizing hash: \(error.localizedDescription)")
//            return nil
//        }
//    }
//    
//
//    /// Hash a specific chunk of the file
//    private func hashChunk(fileHandle: FileHandle, md5: inout MD5, offset: Int64, isLast: Bool) throws {
//        guard !shouldCancel else {
//            logError("[hashChunk] -- Task was cancelled before processing offset \(offset).")
//            return
//        }
//
//        try fileHandle.seek(toOffset: UInt64(offset))
//        let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(LexarFileHashConfig.hashChunkSize))
//
//        guard !data.isEmpty else {
//            logError("[hashChunk] -- No data at offset \(offset).")
//            return
//        }
//
//        try md5.update(withBytes: data.bytes, isLast: isLast)
//    }
//
//    /// Compare two files based on their MD5 hashes
//    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
//        guard let hash1 = calculateFileHash(fileURL: fileURL1),
//              let hash2 = calculateFileHash(fileURL: fileURL2) else {
//            logError("[areFilesEqual] -- Error calculating file hashes.")
//            return false
//        }
//        return hash1 == hash2
//    }
//
//    /// Cancel the current task
//    func cancelCurrentTask() {
//        shouldCancel = true
//        logError("[cancelCurrentTask] -- Task cancelled.")
//    }
//
//    /// Reset the cancellation flag
//    func resetCancellation() {
//        shouldCancel = false
//        logError("[resetCancellation] -- Task cancellation reset.")
//    }
//
//    /// Log methods
//    private func logInfo(_ message: String) {
//        print("[INFO] \(message)")
//    }
//
//    private func logError(_ message: String) {
//        print("[ERROR] \(message)")
//    }
//}
//MARK:--  [CryptoSwift]加密 End


//// MARK: -- [CryptoKit] Hash Implementation Begin
//
//class LexarFileHash: NSObject {
//    static let shared = LexarFileHash()
//    private var shouldCancel = false
//
//    /// Calculate SHA256 hash for the given file URL
//    func calculateFileHash(fileURL: URL) -> String? {
//        let startTime = Date()
//        guard !shouldCancel else {
//            logError("[calculateFileHash] -- Task was cancelled.")
//            return nil
//        }
//
//        do {
//            let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
//            let fileSize = fileAttributes[.size] as? Int64 ?? 0
//
//            if fileSize > LexarFileHashConfig.largeFileThreshold {
//                logInfo("[calculateFileHash] [Large File] -- \(fileURL.lastPathComponent), size: \(fileSize) bytes")
//                let result = calculateHashForLargeFile(fileURL: fileURL, fileSize: fileSize)
//                logInfo("[calculateFileHash] [Large File] -- Finished in \(Date().timeIntervalSince(startTime)) seconds")
//                return result
//            } else {
//                logInfo("[calculateFileHash] [Small File] -- \(fileURL.lastPathComponent), size: \(fileSize) bytes")
//                let result = calculateHashForSmallFile(fileURL: fileURL)
//                logInfo("[calculateFileHash] [Small File] -- Finished in \(Date().timeIntervalSince(startTime)) seconds")
//                return result
//            }
//        } catch {
//            logError("[calculateFileHash] -- Error accessing file attributes: \(error.localizedDescription)")
//            return nil
//        }
//    }
//
//    /// Calculate SHA256 hash for small files
//    private func calculateHashForSmallFile(fileURL: URL) -> String? {
//        let startTime = Date()
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForSmallFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//
//        defer {
//            do {
//                try fileHandle.close()
//            } catch {
//                logError("[calculateHashForSmallFile] -- Failed to close file: \(error.localizedDescription)")
//            }
//        }
//
//        var hasher = SHA256()
//        let bufferSize = 4 * 1024 * 1024 // 4 MB
//
//        while !shouldCancel {
//            let chunkStartTime = Date()
//            do {
////                let data = NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
//                let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
//                if data.isEmpty {
//                    logInfo("[calculateHashForSmallFile] -- End of file reached: \(fileURL.lastPathComponent)")
//                    break
//                }
//                hasher.update(data: data)
//                logInfo("[calculateHashForSmallFile] -- Processed chunk in \(Date().timeIntervalSince(chunkStartTime)) seconds")
//            } catch {
//                logError("[calculateHashForSmallFile] -- Error reading file: \(error.localizedDescription)")
//                return nil
//            }
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForSmallFile] -- Task was cancelled.")
//            return nil
//        }
//
//        let digest = hasher.finalize()
//        logInfo("[calculateHashForSmallFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
//        return digest.map { String(format: "%02x", $0) }.joined()
//    }
//
//    /// Calculate SHA256 hash for large files
//    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
//        let startTime = Date()
//        guard let fileHandle = try? FileHandle(forReadingFrom: fileURL) else {
//            logError("[calculateHashForLargeFile] -- Failed to open file: \(fileURL.lastPathComponent)")
//            return nil
//        }
//
//        defer {
//            do {
//                try fileHandle.close()
//            } catch {
//                logError("[calculateHashForLargeFile] -- Failed to close file: \(error.localizedDescription)")
//            }
//        }
//
//        var hasher = SHA256()
//        let offsets: [Int64] = [
//            0,
//            fileSize / 2,
//            max(0, fileSize - LexarFileHashConfig.hashChunkSize)
//        ]
//
//        for (index, offset) in offsets.enumerated() {
//            let chunkStartTime = Date()
//            guard !shouldCancel else {
//                logError("[calculateHashForLargeFile] -- Task was cancelled during chunk \(index + 1).")
//                return nil
//            }
//
//            do {
//                try fileHandle.seek(toOffset: UInt64(offset))
//                let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(LexarFileHashConfig.hashChunkSize))
//                if data.isEmpty {
//                    continue
//                }
//                hasher.update(data: data)
//                logInfo("[calculateHashForLargeFile] -- Chunk \(index + 1) processed in \(Date().timeIntervalSince(chunkStartTime)) seconds")
//            } catch {
//                logError("[calculateHashForLargeFile] -- Error reading or hashing chunk \(index + 1): \(error.localizedDescription)")
//                return nil
//            }
//        }
//
//        guard !shouldCancel else {
//            logError("[calculateHashForLargeFile] -- Task was cancelled.")
//            return nil
//        }
//
//        let digest = hasher.finalize()
//        logInfo("[calculateHashForLargeFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
//        return digest.map { String(format: "%02x", $0) }.joined()
//    }
//    
//    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
//         guard let hash1 = calculateFileHash(fileURL: fileURL1),
//               let hash2 = calculateFileHash(fileURL: fileURL2) else {
//             logError("[areFilesEqual] -- Error calculating file hashes.")
//             return false
//         }
//         return hash1 == hash2
//     }
//    
//    /// Cancel the current task
//    func cancelCurrentTask() {
//        shouldCancel = true
//        logError("[cancelCurrentTask] -- Task cancelled.")
//    }
//    
//    /// Reset the cancellation flag
//    func resetCancellation() {
//        shouldCancel = false
//        logError("[resetCancellation] -- Task cancellation reset.")
//    }
//
//    // Logging
//    private func logInfo(_ message: String) {
//        print("[INFO] \(message)")
//    }
//
//    private func logError(_ message: String) {
//        print("[ERROR] \(message)")
//    }
//    
//
//}
//
//// MARK: -- [CryptoKit] Hash Implementation End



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
        var bufferSize = 4 * 1024 * 1024 // 初始缓冲区大小 4 MB

        var shouldExit = false

        while !shouldCancel && !shouldExit {
            autoreleasepool {
                do {
                    let chunkStartTime = Date()
                    let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))

                    if data.isEmpty {
                        // 文件结束时退出
                        logInfo("[calculateHashForSmallFile] -- End of file reached: \(fileURL.lastPathComponent)")
                        shouldExit = true
                        return // 退出整个方法
                    }

                    // 更新哈希值
                    hasher.update(data: data)
                    logInfo("[calculateHashForSmallFile] -- Processed chunk of size \(data.count) bytes in \(Date().timeIntervalSince(chunkStartTime)) seconds")
                } catch {
                    logError("[calculateHashForSmallFile] -- Error reading file: \(error.localizedDescription)")
                    shouldExit = true
                    return // 退出整个方法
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

    /// Calculate SHA256 hash for large files
    private func calculateHashForLargeFile(fileURL: URL, fileSize: Int64) -> String? {
        let startTime = Date()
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

        var hasher = SHA256()
        let offsets: [Int64] = [
            0,
            fileSize / 2,
            max(0, fileSize - LexarFileHashConfig.hashChunkSize)
        ]

        for (index, offset) in offsets.enumerated() {
            let chunkStartTime = Date()
            guard !shouldCancel else {
                logError("[calculateHashForLargeFile] -- Task was cancelled during chunk \(index + 1).")
                return nil
            }
            
            autoreleasepool {
                do {
                    try fileHandle.seek(toOffset: UInt64(offset))
                    let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(LexarFileHashConfig.hashChunkSize))
                    if data.isEmpty { return }
                    hasher.update(data: data)
                    logInfo("[calculateHashForLargeFile] -- Chunk \(index + 1) processed successfully.")
                } catch {
                    logError("[calculateHashForLargeFile] -- Error reading or hashing chunk \(index + 1): \(error.localizedDescription)")
                    return
                }
            }
        }

        guard !shouldCancel else {
            logError("[calculateHashForLargeFile] -- Task was cancelled.")
            return nil
        }

        let digest = hasher.finalize()
        logInfo("[calculateHashForLargeFile] -- Total time: \(Date().timeIntervalSince(startTime)) seconds")
        return digest.map { String(format: "%02x", $0) }.joined()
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
