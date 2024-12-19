//
//  BackupProgressManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/3.
//

class BackupProgressManager {
    var totalAssets: Int
    private var completedAssets: Int = 0
    private var currentAssetProgress: Double = 0.0
    private var totalBytesCopied: Int64 = 0
    private var totalSize: Int64 = 0 // New totalSize property
    private var startTime: Date?
    
    // 串行队列来确保线程安全
    private let progressQueue = DispatchQueue(label: "com.example.BackupProgressQueue")
    
    init(totalAssets: Int) {
        self.totalAssets = totalAssets
        self.startTime = Date()
    }
    
    func updateTotalSize(_ size: Int64) {
        progressQueue.async {
            self.totalSize = size
            print("[BackupProgressManager][updateTotalSize] Total size updated: \(size) bytes")
        }
    }
    
    func updateCopiedBytes(bytesWritten: Int64) {
        progressQueue.async(flags: .barrier) {
            self.totalBytesCopied += bytesWritten
            // print("[BackupProgressManager][updateCopiedBytes] Total bytes copied updated: \(self.totalBytesCopied)")
        }
    }
    
    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
        progressQueue.async(flags: .barrier) {
            self.completedAssets += 1
            self.currentAssetProgress = 0.0
            print("[BackupProgressManager][assetExportCompleted] completedAssets updated: \(self.completedAssets)")
        }
    }
    
    func getCompletedAssets() -> Int {
        return progressQueue.sync {
            return self.completedAssets
        }
    }
    
    // 同步方法
    func getOverallProgress() -> Double {
        progressQueue.sync { // 使用 sync 来同步读取值
            if totalSize > 0 {
                return Double(totalBytesCopied) / Double(totalSize)
            } else {
                let totalProgress = Double(completedAssets) + currentAssetProgress
                return totalProgress / Double(totalAssets)
            }
        }
    }
    
    // 同步方法
    func getRealTimeCopySpeed() -> Double {
        progressQueue.sync { // 使用 sync 来同步读取值
            guard let startTime = startTime else {
//                print("[BackupProgressManager]--[getRealTimeCopySpeed] Error: startTime is nil.")
                return 0.0
            }
            let elapsedTime = Date().timeIntervalSince(startTime)
            
            if elapsedTime <= 0 {
//                print("[BackupProgressManager]--[getRealTimeCopySpeed] Warning: Elapsed time is zero or negative.")
                return 0.0
            }
            
            let speed = totalBytesCopied > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
            let totalBytesCopiedInGB = Double(totalBytesCopied) / (1024 * 1024 * 1024) // Convert bytes to GB
            
           // print("[BackupProgressManager]--[getRealTimeCopySpeed] Calculated speed: \(speed) bytes/second. Total bytes copied: \(totalBytesCopiedInGB) GB, Elapsed time: \(elapsedTime) seconds")
            
            return speed
        }
    }
    
    func getAverageCopySpeed() -> Double {
        progressQueue.sync { // 使用 sync 来同步读取值
            guard let startTime = startTime else { return 0.0 }
            let elapsedTime = Date().timeIntervalSince(startTime)
            return totalBytesCopied > 0 && elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
        }
    }
    
    
    // MARK: 异步方法
    func getOverallProgress(completion: @escaping (Double) -> Void) {
        progressQueue.async {
            let progress: Double
            if self.totalSize > 0 {
                progress = Double(self.totalBytesCopied) / Double(self.totalSize)
            } else {
                let totalProgress = Double(self.completedAssets) + self.currentAssetProgress
                progress = totalProgress / Double(self.totalAssets)
            }
            completion(progress)
        }
    }

    func getRealTimeCopySpeed(completion: @escaping (Double) -> Void) {
        progressQueue.async {
            guard let startTime = self.startTime else {
                print("[BackupProgressManager]--[getRealTimeCopySpeed] Error: startTime is nil.")
                completion(0.0)
                return
            }
            let elapsedTime = Date().timeIntervalSince(startTime)
            
            if elapsedTime <= 0 {
                print("[BackupProgressManager]--[getRealTimeCopySpeed] Warning: Elapsed time is zero or negative.")
                completion(0.0)
                return
            }
            
            let speed = self.totalBytesCopied > 0 ? Double(self.totalBytesCopied) / elapsedTime : 0.0
            let totalBytesCopiedInGB = Double(self.totalBytesCopied) / (1024 * 1024 * 1024) // Convert bytes to GB
            
            print("[BackupProgressManager]--[getRealTimeCopySpeed] Calculated speed: \(speed) bytes/second. Total bytes copied: \(totalBytesCopiedInGB) GB, Elapsed time: \(elapsedTime) seconds")
            
            completion(speed)
        }
    }
}
