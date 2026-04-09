//
//  LXRouter.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/12.
//

import Foundation
import UIKit

struct LXRouterConst {
    static let jumpPath = "jumpPath"
    static let id = "id"
    // 在这里配置多个需要跳转到 App 内的二级页面的 VC 相关 URL
    static let nfcMainVCClassString = "LXNFCMainVC"
}

/**
 * 统一封装的业务跳转 router
 */
class LXRouter: NSObject {
    
    // MARK: - Properties
    static let shared = LXRouter()
    
    // MARK: - Init
    private override init() {}
    
    // MARK: - Public Methods
    
    // 通过 App 外部链接跳转到固定的 VC
    public func navigateToVCWithExternalUrl (url: URL) {
        guard isAcceptedPrivacyProtocol() else {
            return
        }
        DispatchQueue.main.async {
            let host = url.host ?? ""
            let queryItems = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            if host == LXRouterConst.jumpPath,
               let vcClassName = queryItems?.first(where: { $0.name == LXRouterConst.id })?.value,
               (vcClassName == LXRouterConst.nfcMainVCClassString) {
                self.jumpToNFCMainVC(vcClassName)
                return
            }
        }
    }
    
    // 跳转到 NFC 首页
    public func jumpToNFCMainVC (_ vcClassName: String) {
        guard vcClassName == LXRouterConst.nfcMainVCClassString, isAcceptedPrivacyProtocol() else {
            return
        }
        
        if let currentVC = UIViewController.topMostViewController,
           String(describing: type(of: currentVC)) == LXRouterConst.nfcMainVCClassString,
           let nav = currentVC.navigationController,
           let nfcMainVC = self.instantiateVC(named: vcClassName) {
            // 当前正处在 LXNFCMainVC 页面，先移除，然后再 push 一个新的
            var vcs = nav.viewControllers
            vcs.removeLast()
            vcs.append(nfcMainVC)
            nav.setViewControllers(vcs, animated: false)
            return
        }
        
        // 需要判断如果当前在 NFC 的二级页面，就不能跳转解锁页
        guard let rootVC = self.getWindowRootVC(),
              let topMostVC = UIViewController.topMostViewController,
              !topMostVC.isUnderNavigationController(navigationControllerType: LXNFCNavigationController.self,
                                                     rootViewControllerType: NSClassFromString(vcClassName).self as! UIViewController.Type),
              let nfcMainVC = self.instantiateVC(named: vcClassName) else {
            return
        }
        let navController = LXNFCNavigationController(rootViewController: nfcMainVC)
        navController.modalPresentationStyle = .fullScreen
        navController.modalTransitionStyle = .coverVertical
        rootVC.present(navController, animated: true, completion: {})
        
//        if let tabBar = rootVC as? UITabBarController,
//           let tabRootVC = tabBar.viewControllers?.first,
//           !(tabRootVC === topMostVC) {
//            // 当前在非 NFC 的模块，且在非 LXHomePageVC、LXMoreVC 的页面，即进入了非 NFC 的模块的二级页面，如相册备份等
//#if !APPCLIP
//            var currentVC = topMostVC
//            while let presenter = currentVC.presentingViewController {
//                if currentVC === tabRootVC {
//                    break
//                }
////                currentVC.dismiss(animated: false, completion: nil)
//                currentVC = presenter
//            }
//            currentVC.present(navController, animated: false, completion: nil)
//#else
//            // do nothing
//#endif
//        } else {
//            rootVC.present(navController, animated: true, completion: {})
//        }
    }
    
    // MARK: - Private Methods
    private func getWindowRootVC () -> UIViewController? {
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?.rootViewController
    }
    
    // 跳转前判断是否已经接受了隐私协议
    private func isAcceptedPrivacyProtocol () -> Bool {
#if !APPCLIP
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
        let accept = mmkv.bool(forKey: Module_private_keys.k_acceptStatus)
        return accept
#else
        return false
#endif
    }
}

extension LXRouter {
    // 通过 class 的类目字符串生成对应的实例 VC
    func instantiateVC(named name: String) -> UIViewController? {
        // 方式一：先尝试无模块前缀（需要类使用 @objc 导出）
        if let cls = NSClassFromString(name) as? UIViewController.Type {
            return cls.init()
        }

        // 方式二：带模块名前缀
        guard let moduleName = Bundle.main.infoDictionary?["CFBundleName"] as? String else {
            print("❌ 无法获取模块名")
            return nil
        }
        let fullName = "\(moduleName).\(name)"
        guard let cls = NSClassFromString(fullName) as? UIViewController.Type else {
            print("❌ 找不到类：\(fullName)")
            return nil
        }
        return cls.init()
    }
}
