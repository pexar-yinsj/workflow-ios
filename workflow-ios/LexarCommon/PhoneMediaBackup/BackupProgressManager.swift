//
//  BackupProgressManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/3.
//

class BackupProgressManager {
    var totalAssets: Int
    // 已经完成文件数
    private var completedAssets: Int = 0
    // 失败文件数
    private var failedAssets: Int = 0
    // 当前已经拷贝的文件大小，用于计算剩余时间和速度
    private var totalBytesCopied: Int64 = 0
    // 待备份文件总大小
    private var totalSize: Int64 = 0 // New totalSize property
    private var startTime: Date?
    
    // 串行队列来确保线程安全
    private let progressQueue = DispatchQueue(label: "com.example.BackupProgressQueue")
    
    init(totalAssets: Int) {
        self.totalAssets = totalAssets
        self.startTime = Date()
    }
    
    func updateTotalSize(_ size: Int64) {
        progressQueue.sync {
            self.totalSize = size
            print("[BackupProgressManager][updateTotalSize] Total size updated: \(size) bytes")
        }
    }
    
    func getTotalSize() -> Int64 {
        return self.totalSize
    }
    
    func updateCopiedBytes(bytesWritten: Int64) {
        progressQueue.async(flags: .barrier) {
            self.totalBytesCopied += bytesWritten
        }
    }
    
    func assetExportCompleted() {
        progressQueue.async(flags: .barrier) {
            self.completedAssets += 1
        }
    }
    
    func getCompletedAssets() -> Int {
        return progressQueue.sync {
            return self.completedAssets
        }
    }
    
    func assetExportFailed() {
        progressQueue.async(flags: .barrier) {
            self.failedAssets += 1
        }
    }
    
    func getFailedAssets() -> Int {
        return progressQueue.sync {
            return self.failedAssets
        }
    }
    
    // 同步方法
    func getOverallProgress() -> Double {
        progressQueue.sync { // 使用 sync 来同步读取值
            if totalSize > 0 {
                return Double(totalBytesCopied) / Double(totalSize)
            } else {
                let totalProgress = Double(completedAssets)
                return totalProgress / Double(totalAssets)
            }
        }
    }
    
    // 同步方法
    func getRealTimeCopySpeed() -> Double {
        progressQueue.sync { // 使用 sync 来同步读取值
            guard let startTime = startTime else {
                return 0.0
            }
            let elapsedTime = Date().timeIntervalSince(startTime)
            
            if elapsedTime <= 0 {
                return 0.0
            }
            
            let speed = totalBytesCopied > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0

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
                let totalProgress = Double(self.completedAssets)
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
