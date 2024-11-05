//
//  BackupProgressManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/3.
//

//class BackupProgressManager {
//    var totalAssets: Int
//    private var completedAssets: Int = 0
//    private var currentAssetProgress: Double = 0.0
//    private var totalBytesCopied: Int64 = 0
//    private var totalSize: Int64 = 0 // 新增 totalSize 属性
//    private var startTime: Date?
//    
//    private let accessQueue = DispatchQueue(label: "com.example.progressManagerQueue", attributes: .concurrent)
//    
//    init(totalAssets: Int) {
//        self.totalAssets = totalAssets
//        self.startTime = Date()
//    }
//    
//    func updateTotalSize(_ size: Int64) {
//        accessQueue.async(flags: .barrier) {
//            self.totalSize = size
//            print("[BackupProgressManager][updateTotalSize] Total size updated: \(size) bytes")
//        }
//    }
//    
//    func updateCopiedBytes(bytesWritten: Int64) {
//        accessQueue.async(flags: .barrier) {
//            self.totalBytesCopied += bytesWritten
//            print("[BackupProgressManager][updateCopiedBytes] Total bytes copied updated: \(self.totalBytesCopied)")
//        }
//    }
//    
//    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
//        completedAssets += 1
//        currentAssetProgress = 0.0
//    }
//    
//    func getOverallProgress() -> Double {
//        accessQueue.sync {
//            if totalSize > 0 {
//                return Double(totalBytesCopied) / Double(totalSize)
//            } else {
//                let totalProgress = Double(completedAssets) + currentAssetProgress
//                return totalProgress / Double(totalAssets)
//            }
//        }
//    }
//    
//
//    func getRealTimeCopySpeed() -> Double {
//        guard let startTime = startTime else {
//            print("[BackupProgressManager]--[getRealTimeCopySpeed] Error: startTime is nil.")
//            return 0.0
//        }
//        let elapsedTime = Date().timeIntervalSince(startTime)
//        
//        if elapsedTime <= 0 {
//            print("[BackupProgressManager]--[getRealTimeCopySpeed] Warning: Elapsed time is zero or negative.")
//            return 0.0
//        }
//        
//        let speed = totalBytesCopied > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
//        let totalBytesCopiedInGB = Double(totalBytesCopied) / (1024 * 1024 * 1024) // Convert bytes to GB
//        
//        print("[BackupProgressManager]--[getRealTimeCopySpeed] Calculated speed: \(speed) bytes/second. Total bytes copied: \(totalBytesCopiedInGB) GB, Elapsed time: \(elapsedTime) seconds")
//        
//        return speed
//    }
//    
//    
//    
//    func getAverageCopySpeed() -> Double {
//        guard let startTime = startTime else { return 0.0 }
//        let elapsedTime = Date().timeIntervalSince(startTime)
//        return totalBytesCopied > 0 && elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
//    }
//}


class BackupProgressManager {
    var totalAssets: Int
    private var completedAssets: Int = 0
    private var currentAssetProgress: Double = 0.0
    private var totalBytesCopied: Int64 = 0
    private var totalSize: Int64 = 0 // New totalSize property
    private var startTime: Date?
    
    init(totalAssets: Int) {
        self.totalAssets = totalAssets
        self.startTime = Date()
    }
    
    func updateTotalSize(_ size: Int64) {
        self.totalSize = size
        print("[BackupProgressManager][updateTotalSize] Total size updated: \(size) bytes")
    }
    
    func updateCopiedBytes(bytesWritten: Int64) {
        self.totalBytesCopied += bytesWritten
        print("[BackupProgressManager][updateCopiedBytes] Total bytes copied updated: \(self.totalBytesCopied)")
    }
    
    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
        completedAssets += 1
        currentAssetProgress = 0.0
    }
    
    func getOverallProgress() -> Double {
        if totalSize > 0 {
            return Double(totalBytesCopied) / Double(totalSize)
        } else {
            let totalProgress = Double(completedAssets) + currentAssetProgress
            return totalProgress / Double(totalAssets)
        }
    }
    
    func getRealTimeCopySpeed() -> Double {
        guard let startTime = startTime else {
            print("[BackupProgressManager]--[getRealTimeCopySpeed] Error: startTime is nil.")
            return 0.0
        }
        let elapsedTime = Date().timeIntervalSince(startTime)
        
        if elapsedTime <= 0 {
            print("[BackupProgressManager]--[getRealTimeCopySpeed] Warning: Elapsed time is zero or negative.")
            return 0.0
        }
        
        let speed = totalBytesCopied > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
        let totalBytesCopiedInGB = Double(totalBytesCopied) / (1024 * 1024 * 1024) // Convert bytes to GB
        
        print("[BackupProgressManager]--[getRealTimeCopySpeed] Calculated speed: \(speed) bytes/second. Total bytes copied: \(totalBytesCopiedInGB) GB, Elapsed time: \(elapsedTime) seconds")
        
        return speed
    }
    
    func getAverageCopySpeed() -> Double {
        guard let startTime = startTime else { return 0.0 }
        let elapsedTime = Date().timeIntervalSince(startTime)
        return totalBytesCopied > 0 && elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
    }
}
