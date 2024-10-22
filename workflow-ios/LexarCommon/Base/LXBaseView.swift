//
//  LXBaseView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/22.
//

import UIKit

class LXBaseView: UIView {

    // 获取最顶部的视图控制器
    func getTopMostViewController() -> UIViewController? {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            if let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
                var topController = window.rootViewController
                while let presentedViewController = topController?.presentedViewController {
                    topController = presentedViewController
                }
                return topController
            }
        }
        return nil
    }
}
