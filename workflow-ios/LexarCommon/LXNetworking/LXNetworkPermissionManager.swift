//
//  LXNetworkPermissionManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/18.
//

import Network

class LXNetworkPermissionManager {
    static func checkNetworkPermission() {
        let monitor = NWPathMonitor()
        monitor.start(queue: .global())
        
        monitor.pathUpdateHandler = { path in
            if path.status != .satisfied {
                // 网络不可用的处理逻辑
                logError("[checkNetworkPermission]--网络不可用")
            }
        }
    }
}
