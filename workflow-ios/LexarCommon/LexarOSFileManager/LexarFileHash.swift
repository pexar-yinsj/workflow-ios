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
            return nil
        }
        
    //    var context = CC_MD5_CTX()
    //    CC_MD5_Init(&context) // 'CC_MD5_Init' was deprecated in iOS 13.0: This function is cryptographically broken and should not be used in security contexts. Clients should migrate to SHA256 (or stronger).
        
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
        
        let digest = hasher.finalize()
        return digest.map { String(format: "%02hhx", $0) }.joined()
        
    }
}
