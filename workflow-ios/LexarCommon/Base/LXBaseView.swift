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
    
    // TODO:Comic 这里晚点处理取消逻辑和异常信息
    func showSucceedToast(message: String) {
        DispatchQueue.main.async {
            // Show success toast with interaction allowed
            LXCustomToast.shared.show(
                message: message,
                icon: UIImage(named: "preview_operation_done"), // Success icon
                isLoading: false,    // No loading indicator
                duration: 1.0,       // Duration for the toast to remain visible
                interaction: true,   // Allows user interaction
                bottomOffset: 152    // Distance from the bottom bar
            )
        }
    }
    
    func showLoadingToast(message: String) {
        DispatchQueue.main.async {
            // Show loading toast with interaction blocked
            LXCustomToast.shared.show(
                message: message,
                icon: nil,            // No icon for loading
                isLoading: true,      // Show loading indicator
                duration: 5.0,        // Duration for the toast to remain visible
                interaction: false,   // Blocks user interaction
                bottomOffset: 152     // Distance from the bottom bar
            )
        }
    }
    
    // Method to show the confirmation dialog
    func showDeleteConfirmationDialog(completion: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: "app_album_delete_dialog_tip".lx_localized(), preferredStyle: .alert)
        let noAction = UIAlertAction(title: "no".lx_localized(), style: .default) { _ in
            completion(false)
        }
        alert.addAction(noAction)
        let yesAction = UIAlertAction(title: "yes".lx_localized(), style: .default) { _ in
            completion(true)
        }
        alert.addAction(yesAction)
        if let topController = getTopMostViewController() {
            topController.present(alert, animated: true, completion: nil)
        }
        
        // 设置两个按钮的字体颜色为相同的颜色
        // 设置字体颜色相同
        let actionColor = UIColor.black
        noAction.setValue(actionColor, forKey: "titleTextColor")
        yesAction.setValue(actionColor, forKey: "titleTextColor")
    }
}
