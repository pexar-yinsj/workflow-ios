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
    
    public func filesCheck(source: URL, des: URL) -> Bool {
        var same = false
        same = FileHashValue(fileUrl: source) ?? "" == FileHashValue(fileUrl: des) ?? ""
        return same
    }
    
    /*
     let fileURL = URL(fileURLWithPath: "/path/to/your/file")
     if let sha256 = FileHashValue(fileURL: fileURL) {
         print("SHA256 hash: \(sha256)")
     } else {
         print("Failed to calculate SHA256 hash")
     }
     */
    func FileHashValue(fileUrl: URL) -> String? {
        guard let fileHandle = try? FileHandle(forReadingFrom: fileUrl) else {
            print("Failed to open file at \(fileUrl)")
            return nil
        }
            
        var hasher = SHA256()
        
        while autoreleasepool(invoking: {
            let data = fileHandle.readData(ofLength: readLength.eachReadLength)
            if data.count > 0 {
                hasher.update(data: data)
                return true
            } else {
                return false
            }
        }) { }
        
        // Ensure the file handle is closed after use
        fileHandle.closeFile()
        
        let digest = hasher.finalize()
        return digest.map { String(format: "%02hhx", $0) }.joined()
    }
}
