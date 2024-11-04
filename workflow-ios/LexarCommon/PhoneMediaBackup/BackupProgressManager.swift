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
//    private var totalCopyTime: TimeInterval = 0.0 // Track total copy time
//    private var totalBytesCopied: Int64 = 0 // Track total bytes copied
//    
//    init(totalAssets: Int) {
//        self.totalAssets = totalAssets
//    }
//
//    // Update single asset progress
//    func updateAssetProgress(_ progress: Double) {
//        currentAssetProgress = progress
//    }
//
//    // Call this method when a single asset copy completes
//    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
//        completedAssets += 1
//        totalBytesCopied += fileSize
//        totalCopyTime += copyDuration
//        currentAssetProgress = 0.0
//    }
//
//    // Get single asset progress
//    func getSingleAssetProgress() -> Double {
//        return currentAssetProgress
//    }
//
//    // Get overall progress (completed assets + current asset's progress)
//    func getOverallProgress() -> Double {
//        let totalProgress = Double(completedAssets) + currentAssetProgress
//        return totalProgress / Double(totalAssets)
//    }
//
//    // Get remaining files
//    func getRemainingAssets() -> Int {
//        return totalAssets - completedAssets
//    }
//
//    // Get real-time copy speed (in bytes per second)
////    func getRealTimeCopySpeed() -> Double {
////        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
////    }
//    
//    // 更新的实时速度计算方法
//    func getRealTimeCopySpeed() -> Double {
//        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
//    }
//    
//    // Calculate the average copy speed for all completed assets
//    func getAverageCopySpeed() -> Double {
//        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
//    }
//}

class BackupProgressManager {
    var totalAssets: Int
    private var completedAssets: Int = 0
    private var currentAssetProgress: Double = 0.0
    private var totalBytesCopied: Int64 = 0 // Track total bytes copied
    private var startTime: Date? // [新增] 记录拷贝开始时间
    
    private let accessQueue = DispatchQueue(label: "com.example.BackupProgressManager", attributes: .concurrent)
    
    init(totalAssets: Int) {
        self.totalAssets = totalAssets
        self.startTime = Date() // [新增] 初始化时设置开始时间
    }
    
    // Update single asset progress
    func updateAssetProgress(_ progress: Double) {
        currentAssetProgress = progress
    }
    
    // 更新拷贝字节数的方法，用于实时速度计算
    func updateCopiedBytes(bytesWritten: Int64) {
        accessQueue.async(flags: .barrier) {
            print("[BackupProgressManager][updateCopiedBytes]--[Before Update] totalBytesCopied: \(self.totalBytesCopied), increment: \(bytesWritten)")
            
            self.totalBytesCopied += bytesWritten
            
            print("[BackupProgressManager][updateCopiedBytes]--[After Update] totalBytesCopied: \(self.totalBytesCopied)")
        }
    }
    

//    func updateCopiedBytes(bytesWritten: Int64) {
//        print("[BackupProgressManager][updateCopiedBytes]--[Before Update] totalBytesCopied: \(totalBytesCopied), increment: \(bytesWritten)")
//        
//        totalBytesCopied += bytesWritten
//        
//        print("[BackupProgressManager][updateCopiedBytes]--[After Update] totalBytesCopied: \(totalBytesCopied)")
//    }
    
    // Call this method when a single asset copy completes
    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
        completedAssets += 1
//        totalBytesCopied += fileSize
        currentAssetProgress = 0.0
    }
    
    // Get single asset progress
    func getSingleAssetProgress() -> Double {
        return currentAssetProgress
    }
    
    // Get overall progress (completed assets + current asset's progress)
    func getOverallProgress() -> Double {
        let totalProgress = Double(completedAssets) + currentAssetProgress
        return totalProgress / Double(totalAssets)
    }
    
    // Get remaining files
    func getRemainingAssets() -> Int {
        return totalAssets - completedAssets
    }
    
    // Get real-time copy speed (in bytes per second)
    // Get real-time copy speed (in bytes per second)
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
//        print("[BackupProgressManager]--[getRealTimeCopySpeed] Calculated speed: \(speed) bytes/second. Total bytes copied: \(totalBytesCopied), Elapsed time: \(elapsedTime)")
//        
//        return speed
//    }
    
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
    
    // Calculate the average copy speed for all completed assets
    func getAverageCopySpeed() -> Double {
        guard let startTime = startTime else { return 0.0 }
        let elapsedTime = Date().timeIntervalSince(startTime) // [修改] 使用总的拷贝时间
        return totalBytesCopied > 0 && elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
    }
}
