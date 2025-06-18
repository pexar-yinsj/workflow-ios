//
//  LXBaseVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/13.
//

class LXBaseVC: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
    }
    
    // 获取最上层显示的 VC
    func getTopMostViewController() -> UIViewController? {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let topWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
            var topController = topWindow.rootViewController
            while let presentedViewController = topController?.presentedViewController {
                topController = presentedViewController
            }
            return topController
        }
        return nil
    }
}
