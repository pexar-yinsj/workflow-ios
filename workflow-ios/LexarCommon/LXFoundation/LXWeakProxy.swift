//
//  LXWeakProxy.swift
//  workflow-ios
//
//  Created by Lexar on 2025/1/3.
//


import Foundation

class LXWeakProxy: NSObject {
    weak var target: AnyObject?

    init(target: AnyObject) {
        self.target = target
        super.init()
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        return target
    }

    override func responds(to aSelector: Selector!) -> Bool {
        return target?.responds(to: aSelector) ?? false
    }
}
