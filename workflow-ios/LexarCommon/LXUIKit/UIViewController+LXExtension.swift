//
//  UIViewController+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/16.
//

import UIKit

extension UIViewController {
    
    /// 获取当前顶层显示的 UIViewController
    static var topMostViewController: UIViewController? {
        guard let keyWindow = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow }) else {
                return nil
        }

        var topVC = keyWindow.rootViewController
        while let presentedVC = topVC?.presentedViewController {
            topVC = presentedVC
        }

        // 处理 UINavigationController 嵌套
        if let nav = topVC as? UINavigationController {
            return nav.visibleViewController
        }

        // 处理 UITabBarController 嵌套
        if let tab = topVC as? UITabBarController {
            return tab.selectedViewController
        }

        return topVC
    }
}


extension UIViewController {
    /// 判断当前 VC 是否由特定类型的 NavigationController 控制，且 rootVC 为特定类型
    func isUnderNavigationController<T: UINavigationController, R: UIViewController>(
        navigationControllerType: T.Type,
        rootViewControllerType: R.Type
    ) -> Bool {
        guard let nav = self.navigationController else { return false }

        // 判断 navigationController 是指定子类
        guard nav is T else { return false }

        // 判断 rootViewController 是目标类型
        if let rootVC = nav.viewControllers.first, rootVC is R {
            return true
        }

        return false
    }
}
