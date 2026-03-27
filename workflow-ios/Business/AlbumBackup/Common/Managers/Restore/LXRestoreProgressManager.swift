//
//  LXRestoreProgressManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 3/27/26.
//

import Foundation

final class LXRestoreProgressManager {
    let totalItems: Int
    
    private var completedItems: Int = 0
    private var failedItems: Int = 0
    private var startTime: Date = Date()
    
    private let queue = DispatchQueue(label: "com.lexar.restoreProgressQueue")
    
    init(totalItems: Int) {
        self.totalItems = totalItems
    }
    
    func markSuccess() {
        queue.sync {
            completedItems += 1
        }
    }
    
    func markFailed() {
        queue.sync {
            failedItems += 1
        }
    }
    
    func getCompletedCount() -> Int {
        queue.sync { completedItems }
    }
    
    func getFailedCount() -> Int {
        queue.sync { failedItems }
    }
    
    func getFinishedCount() -> Int {
        queue.sync { completedItems + failedItems }
    }
    
    func getOverallProgress() -> Double {
        queue.sync {
            guard totalItems > 0 else { return 0 }
            return Double(completedItems + failedItems) / Double(totalItems)
        }
    }
    
    func getEstimatedRemainingTime() -> TimeInterval? {
        queue.sync {
            let finished = completedItems + failedItems
            let remaining = totalItems - finished
            
            guard finished > 0, remaining > 0 else { return 0 }
            
            let elapsed = Date().timeIntervalSince(startTime)
            guard elapsed > 0 else { return nil }
            
            let avgPerItem = elapsed / Double(finished)
            return avgPerItem * Double(remaining)
        }
    }
}
