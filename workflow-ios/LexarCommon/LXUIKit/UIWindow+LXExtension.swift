//
//  UIWindow+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/1/14.
//

import UIKit

extension UIWindow {
    
    /// 获取最上层的 UIWindow
    static func getTopMostWindow() -> UIWindow? {
        let connectedScenes = UIApplication.shared.connectedScenes
        for scene in connectedScenes {
            if let windowScene = scene as? UIWindowScene {
                if let topWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
                    return topWindow
                }
            }
        }
        return nil
    }
}
