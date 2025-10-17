//
//  LXAsyncBlockOperation.swift
//  workflow-ios
//
//  Created by Comic Zhang on 10/17/25.
//

import Foundation

final class LXAsyncBlockOperation: Operation, @unchecked Sendable {

    /// 异步任务：调用者在合适的时机必须调用 `finish()` 才算结束
    private let task: (_ finish: @escaping () -> Void) -> Void

    // KVO-backed states
    private var _executing = false
    private var _finished  = false

    override var isAsynchronous: Bool { true }

    override private(set) var isExecuting: Bool {
        get { _executing }
        set {
            willChangeValue(forKey: "isExecuting")
            _executing = newValue
            didChangeValue(forKey: "isExecuting")
        }
    }

    override private(set) var isFinished: Bool {
        get { _finished }
        set {
            willChangeValue(forKey: "isFinished")
            _finished = newValue
            didChangeValue(forKey: "isFinished")
        }
    }

    init(task: @escaping (_ finish: @escaping () -> Void) -> Void) {
        self.task = task
        super.init()
        // 可选：设置 QoS（也可由所属 OperationQueue 控制）
        qualityOfService = .userInitiated
    }

    override func start() {
        if isCancelled {
            finish()
            return
        }
        isExecuting = true

        task { [weak self] in
            self?.finish()
        }
    }

    /// 允许外部在需要时手动结束（一般不用，正常走 task 的 finish 即可）
    func finish() {
        if isFinished { return }
        if isExecuting {
            isExecuting = false
        }
        isFinished = true
    }
}
