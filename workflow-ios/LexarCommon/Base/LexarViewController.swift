//
//  LexarViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit
import ProgressHUD

class LexarViewController: UIViewController,LxPhotoBackupInitialSetupViewDelegate {
    
    var initialSetupView: LxPhotoBackupInitialSetupView?
    
    var cancelEdge: Bool = false
    
    var disconnectView : PhotosBackupNotConnectView?
    
    lazy var titleView: LexarMiniTitleView = {
        titleView = LexarMiniTitleView.init(frame:CGRect(x: 0, y: kUIStatusBarHeight, width: kScreenWidth, height: 40))
        titleView.leftBarType = .l_back
        titleView.rightBarType = .r_exit
        titleView.font = getLexarFont(type: .font_heading4)
        return titleView
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        view.backgroundColor = getLexarColor(type: .color_background0)
        
        cancelEdge = false
        
        view.addSubview(titleView)
        // Add dismiss closure with backup check
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            // TODO:Comic 先加到这里，待优化
            if AppStateManager.shared.getCurrentPage() == .photoAlbumBackup {
                if LXPhonePhotoBackupManager.shared.getCurrentBackupStatus() == .backuping {
                    // Show confirmation alert if a backup is in progress
                    showExitConfirmationAlert()
                } else {
                    // No backup in progress, notify LexarHomeViewController to clean up and dismiss
                    NotificationCenter.default.post(name: .cleanupPhotoBack, object: nil)
                    // No backup in progress, directly dismiss
                    dismissToInitialViewController()
                }
            }
            else
            {
                dismissToInitialViewController()
            }
        }
        
        titleView.settingClosure = {
            // 设置页页面
            let currentPage = AppStateManager.shared.getCurrentPage()
            switch currentPage {
            case .quickBackup:
                print(message: "Head to Quick Backup page ")
                let setting = LexarSettingViewController()
                setting.modalPresentationStyle = .fullScreen
                self.present(setting, animated: true)
            case .photoAlbumBackup:
                print(message: "Head to Photo Album Backup page ")
//                let setting = LexarDestinationSetController(pageSource:.settingPage)
//                setting.modalPresentationStyle = .fullScreen
//                self.present(setting, animated: true)
                
                // Show the setup view below the titleView
                self.showLxPhotoBackupInitialSetupView(pageSource: .settingPage)
            default:
                print(message: "Unkown Page ")
            }
            
        }
        titleView.backClosure = {
            self.dismiss(animated: true)
        }
        
        let line = UIView()
        line.backgroundColor = getLexarColor(type: .color_background1)
        view.addSubview(line)
        line.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.height.equalTo(1)
        }
        
        // 添加边缘右滑手势
        let edgePanGesture = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(handleEdgePanGesture(_:)))
        edgePanGesture.edges = .left // 从屏幕左侧开始右滑
        self.view.addGestureRecognizer(edgePanGesture)
    }
    
    @objc func dismissToInitialViewController() {
        disconnectView?.removeFromSuperview()
        dismissToRootViewController(animated: true)
    }
    
    
    @objc func handleEdgePanGesture(_ gesture: UIScreenEdgePanGestureRecognizer) {
        if cancelEdge {
            return
        }
        if gesture.state == .recognized {
            // 当手势被识别时，关闭视图控制器
            self.dismiss(animated: true, completion: nil)
        }
    }
    
    /// Find the top-most view controller in the current hierarchy
    func getTopMostViewController() -> UIViewController? {
        // Use UIWindowScene.windows to get the correct window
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
    
    
    // Function to debounce an action for buttons or operations
    func debouncedAction(isProcessingFlag: @escaping () -> Bool, setProcessingFlag: @escaping (Bool) -> Void, action: @escaping () -> Void) {
        guard !isProcessingFlag() else {
            // Ignore action if already in progress for that specific button
            return
        }
        
        // Mark as processing
        setProcessingFlag(true)
        
        // Perform the action
        action()
        
        // Reset processing flag after a short delay (or after async completion)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            setProcessingFlag(false)
        }
    }
    
    // Show exit confirmation alert if backup is in progress
    func showExitConfirmationAlert() {
        // Dismiss any currently presented alert
        if let topController = getTopMostViewController(), topController is UIAlertController {
            topController.dismiss(animated: false, completion: nil)
        }
        
        let alertController = UIAlertController(
            title: "Alert",
            message: "Backup in progress. Are you sure you want to exit?",
            preferredStyle: .alert
        )

        // "No" button, dismiss the alert and continue backup
        let noAction = UIAlertAction(title: "No", style: .cancel, handler: nil)

        // "Yes" button, stop backup and dismiss to initial view controller
        let yesAction = UIAlertAction(title: "Yes", style: .destructive) { _ in
            // User confirmed exit, stop backup and dismiss
            self.dismissToInitialViewController()
            // No backup in progress, notify LexarHomeViewController to clean up and dismiss
            NotificationCenter.default.post(name: .cleanupPhotoBack, object: nil)
        }

        alertController.addAction(noAction)
        alertController.addAction(yesAction)

        // Present the alert
        present(alertController, animated: true, completion: nil)
    }
    
    deinit {
        
    }
    
    // TODO:Comic 先放到这里
    // Updated method to show LxPhotoBackupInitialSetupView below the titleView
    func showLxPhotoBackupInitialSetupView(pageSource: PageSource) {
        // Check if the initialSetupView is already displayed
        if initialSetupView != nil {
            print("Initial setup view is already displayed, skipping.")
            return
        }
            
        initialSetupView = LxPhotoBackupInitialSetupView(pageSource: pageSource)
        initialSetupView?.delegate = self  // Set the delegate to self
        initialSetupView?.translatesAutoresizingMaskIntoConstraints = false
        
        // Closure to handle removal
        initialSetupView?.closeClosure = { [weak initialSetupView] in
            initialSetupView?.removeFromSuperview()
        }
        
        // Add setupView to the view hierarchy
        guard let setupView = initialSetupView else { return }
        self.view.addSubview(setupView)
        
        // Set up constraints to position it below titleView and fill the remaining space
        NSLayoutConstraint.activate([
            setupView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            setupView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            setupView.topAnchor.constraint(equalTo: self.titleView.bottomAnchor), // Position below the titleView
            setupView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor) // Fill the remaining space
        ])
    }
    
    func setupDidFinishSuccessfully() {
        // TODO:Comic 移除LexarDestinationSetController
        initialSetupView?.removeFromSuperview()
        initialSetupView = nil
    }

}

extension UIViewController {
    func dismissToRootViewController(animated: Bool, completion: (() -> Void)? = nil) {
        if let presentingViewController = presentingViewController {
            presentingViewController.dismissToRootViewController(animated: animated, completion: completion)
        } else {
            dismiss(animated: animated, completion: completion)
        }
    }
}


