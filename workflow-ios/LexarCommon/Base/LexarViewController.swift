//
//  LexarViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit
import ProgressHUD

class LexarViewController: UIViewController {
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
                 // TODO:Comic 这里交给子类处理，待优化
            }
            else
            {
                dismissToInitialViewController()
            }
        }
        
        titleView.settingClosure = {
            [weak self] in
                guard let self = self else { return }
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
                let setting = LxPhotoBackupSettingVC()
                setting.modalPresentationStyle = .fullScreen
                self.present(setting, animated: true)
            default:
                print(message: "Unkown Page ")
            }
            
        }
        titleView.backClosure = { [weak self] in
            guard let self = self else { return }
            self.dismiss(animated: true, completion: nil)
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

    deinit {
        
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


