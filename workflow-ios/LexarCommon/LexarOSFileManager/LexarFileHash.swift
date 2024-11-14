//
//  LexarFileHash.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/2.
//

import UIKit
import CryptoKit

struct readLength {
    static let eachReadLength = 4096
}


class LexarFileHash: NSObject {
    
    func calculateFileHash(fileURL: URL) -> SHA256Digest? {
        let bufferSize = 4 * 1024 * 1024 // 调整缓冲区为 4MB
        var hash = SHA256()
        do {
            let fileHandle = try FileHandle(forReadingFrom: fileURL)
            defer {
                fileHandle.closeFile()
            }
            while autoreleasepool(invoking: {
                let data = fileHandle.readData(ofLength: bufferSize)
                guard data.count > 0 else { return true }
                hash.update(data: data)
                return false
            }) {}
            return hash.finalize()
        } catch {
            print("[calculateFileHash]--Error: \(error)")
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
}
