//
//  LXDebouncer.swift
//  workflow-ios
//
//  Created by Lexar on 2025/7/9.
//

import Foundation

/**
 * 统一封装的防抖包装器
 * 使用举例：
 * private let buttonDebouncer = Debouncer(delay: 0.5)
 * buttonDebouncer.call {
 *     // 执行你的逻辑
 * }
 */

final class LXDebouncer {
    private var isWaiting = false
    private let delay: TimeInterval
    private let queue: DispatchQueue
    
    init(delay: TimeInterval, queue: DispatchQueue = .main) {
        self.delay = delay
        self.queue = queue
    }
    
    func call(_ block: @escaping () -> Void) {
        guard !isWaiting else {
            // 忽略后续调用
            return
        }
        
        isWaiting = true
        block()
        
        queue.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.isWaiting = false
        }
        
    }
}
