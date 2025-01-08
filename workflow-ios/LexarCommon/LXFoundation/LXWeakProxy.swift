//
//  LXWeakProxy.swift
//  workflow-ios
//
//  Created by Lecar on 2025/1/7.
//

import UIKit

class LXWeakProxy: NSObject {
    private weak var target: NSObjectProtocol?
    
    init(target: NSObjectProtocol) {
        self.target = target
        super.init()
    }
    
    class func proxy(target: NSObjectProtocol) -> LXWeakProxy {
        return LXWeakProxy(target: target)
    }
    
    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        return target
    }
    
    override func responds(to aSelector: Selector!) -> Bool {
        return target?.responds(to: aSelector) ?? false
    }
}
