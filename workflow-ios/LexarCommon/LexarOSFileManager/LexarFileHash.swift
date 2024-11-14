//
//  LexarFileHash.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/2.
//

import UIKit
import CryptoKit
import Foundation

struct readLength {
    static let eachReadLength = 4096
}


class LexarFileHash: NSObject {
    static let shared = LexarFileHash()
    private var shouldCancel = false
    
    func calculateFileHash(fileURL: URL) -> SHA256Digest? {
        let bufferSize = 1024 * 1024 // 1MB
        var hash = SHA256()
        do {
            let fileHandle = try FileHandle(forReadingFrom: fileURL)
            defer {
                fileHandle.closeFile()
            }
            while !shouldCancel && autoreleasepool(invoking: {
                do {
                    // Attempt to read data using the helper method
                    let data = try NSFileHandleHelper.readData(from: fileHandle, length: UInt(bufferSize))
                    
                    // Process data if successful
                    guard data.count > 0 else { return true } // Exit loop if no more data
                    hash.update(data: data)
                    return false // Continue loop if read was successful
                } catch {
                    // Handle the error if data reading failed
                    print("[calculateFileHash]-- Error reading file: \(error.localizedDescription)")
                    return true // Break loop on error
                }
                
            }) {}
            
            if shouldCancel {
                print("[calculateFileHash] --shouldCancel: \(shouldCancel)")
            }
           
            return shouldCancel ? nil : hash.finalize() // Return nil if canceled
        } catch {
            print("[calculateFileHash] -- Catch Error: \(error)")
            return nil
        }
        
    }

    func areFilesEqual(fileURL1: URL, fileURL2: URL) -> Bool {
        guard let hash1 = calculateFileHash(fileURL: fileURL1),
              let hash2 = calculateFileHash(fileURL: fileURL2) else {
            return false
        }
        return hash1 == hash2
    }
    
    func cancelCurrentTask()
    {
        shouldCancel = true // Set cancel flag to true
    }
    
    func resetCancellation() {
        shouldCancel = false
    }
}
