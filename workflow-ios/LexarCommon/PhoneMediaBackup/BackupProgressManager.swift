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
    private var totalCopyTime: TimeInterval = 0.0 // Track total copy time
    private var totalBytesCopied: Int64 = 0 // Track total bytes copied
    
    init(totalAssets: Int) {
        self.totalAssets = totalAssets
    }

    // Update single asset progress
    func updateAssetProgress(_ progress: Double) {
        currentAssetProgress = progress
    }

    // Call this method when a single asset copy completes
    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
        completedAssets += 1
        totalBytesCopied += fileSize
        totalCopyTime += copyDuration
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
//    func getRealTimeCopySpeed() -> Double {
//        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
//    }
    
    // Calculate the real-time copy speed for a specific file
    func getRealTimeCopySpeed(fileSize: Int64, copyTime: TimeInterval) -> Double {
        return fileSize > 0 && copyTime > 0 ? Double(fileSize) / copyTime : 0.0
    }
    
    // Calculate the average copy speed for all completed assets
    func getAverageCopySpeed() -> Double {
        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
    }
}
