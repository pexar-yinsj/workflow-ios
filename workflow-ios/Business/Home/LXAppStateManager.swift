//
//  LXAppStateManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/18.
//

import Foundation



class AppStateManager {
  
    enum VisitedPage {
        case unknown
        case quickBackup
        case photoAlbumBackup

        var displayName: String {
            switch self {
            case .unknown:
                return "Unknown"
            case .quickBackup:
                return "Quick Backup"
            case .photoAlbumBackup:
                return "Photo Album Backup"
            }
        }
    }
    
    static let shared = AppStateManager()  // 单例实例
    
    private init() {}  // 私有构造函数，防止外部实例化
    
    var currentVisitedPage: VisitedPage = .unknown  // 默认为未知
    
    func visitPage(_ page: VisitedPage) {
        currentVisitedPage = page
        // 页面访问相关逻辑
        print("Visited page: \(page.displayName)")
    }
    
    func getCurrentPage() -> VisitedPage {
        return currentVisitedPage
    }
}
