//
//  LXNFCNavigationBar.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/9.
//

import UIKit

enum LXNavBarLeftItemsType {
    case l_none
    case l_back
    case l_title
    case l_back_title
}

enum LXNavBarRightItemsType {
    case r_none
    case r_exit
    case r_close
    case r_exit_setting
}

class LXNFCNavigationBar: UINavigationBar {
    private static let lx_navBarHeight: CGFloat = 44.0 // NavigationBar 的高度
    private static let lx_navBtnWitdh: CGFloat = 28.0 // button 的宽
    private static let lx_navBtnHeight: CGFloat = 28.0 // button 的高
    private static let lx_navLeftSpace: CGFloat = 24.0 // NavigationBar 距离屏幕左侧的距离
    private static let lx_navRightSpace: CGFloat = 24.0 // NavigationBar 距离屏幕右侧的距离
    private static let lx_navLeftTitleLabMaxWidth = UIScreen.main.bounds.width - lx_navLeftSpace - lx_navBtnWitdh - 86 // 左侧 titleLabel 的最大宽度
    
    var onLeftBackBtnTapped: (() -> Void)?
    var onRightCloseBtnTapped: (() -> Void)?
    var onRightDismissBtnTapped: (() -> Void)?
    var onRightSettingBtnTapped: (() -> Void)?
    
    // MARK: - Life Cycle
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupAppearance()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupAppearance()
    }
    
    // MARK: - Public Methods
    
    // 更新样式，不建议直接使用，可以通过 LXNFCNavigationController  来更新
    func lx_generateBarButtonItems(viewController: UIViewController?,
                                   leftItemsType: LXNavBarLeftItemsType? = LXNavBarLeftItemsType.l_none,
                                   rightItemsType: LXNavBarRightItemsType? = LXNavBarRightItemsType.r_none,
                                   leftTitle: String? = nil) {
        guard let viewCtl = viewController else {
            return
        }
        // 延后设置，避免 push 时转场动画卡顿
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self else { return }
            viewCtl.navigationItem.leftBarButtonItems = self.createLeftBarButtonItems(leftItemsType: leftItemsType, leftTitle: leftTitle)
            viewCtl.navigationItem.rightBarButtonItems = self.createRightBarButtonItems(rightItemsType: rightItemsType)
        }
    }

    // MARK: - Private Methods
    
    private func setupAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = getLexarColor(type: .color_background0)
        appearance.backgroundEffect = nil          // ✅ 禁用液态
        appearance.backgroundImage = UIImage()     // ✅ 防止系统材质叠加
        appearance.shadowColor = .clear
        standardAppearance = appearance
        scrollEdgeAppearance = appearance
        compactAppearance = appearance
        
        // ⭐️ iOS26 关键（很容易漏）
        if #available(iOS 15.0, *) {
            compactScrollEdgeAppearance = appearance
        }
    }
    
    private func createLeftBarButtonItems(leftItemsType: LXNavBarLeftItemsType? = LXNavBarLeftItemsType.l_none, leftTitle: String? = nil) -> Array<UIBarButtonItem> {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        
        switch leftItemsType {
        case .l_none:
            break
        case .l_back:
            let button = createLeftBackBtn()
            container.addSubview(button)
            NSLayoutConstraint.activate([
                container.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh + 4),
                container.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBarHeight),
                button.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                button.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4), // 左侧第一个 UIBarButtonItem 距离屏幕左侧间距 20，这样才能保证 button 距离屏幕左侧为 24
            ])
            break
        case .l_title:
            let label = createLeftTitleLab(leftTitle: leftTitle)
            container.addSubview(label)
            NSLayoutConstraint.activate([
                container.widthAnchor.constraint(equalToConstant: min(label.intrinsicContentSize.width, LXNFCNavigationBar.lx_navLeftTitleLabMaxWidth) + 4),
                container.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBarHeight),
                label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4), // 左侧第一个 UIBarButtonItem 距离屏幕左侧间距 20，这样才能保证 button 距离屏幕左侧为 24
//                label.trailingAnchor.constraint(equalTo: container.trailingAnchor)
            ])
            break
        case .l_back_title:
            let button = createLeftBackBtn()
            let label = createLeftTitleLab(leftTitle: leftTitle)
            container.addSubview(button)
            container.addSubview(label)
            NSLayoutConstraint.activate([
                container.widthAnchor.constraint(equalToConstant: min(label.intrinsicContentSize.width, LXNFCNavigationBar.lx_navLeftTitleLabMaxWidth) + LXNFCNavigationBar.lx_navBtnWitdh + 4),
                container.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBarHeight),
               
                button.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                button.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4), // 左侧第一个 UIBarButtonItem 距离屏幕左侧间距 20，这样才能保证 button 距离屏幕左侧为 24
                
                label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                label.leadingAnchor.constraint(equalTo: button.trailingAnchor, constant: 0)
//                label.trailingAnchor.constraint(equalTo: container.trailingAnchor)
            ])
            break
        default:
            break
        }
        
        let barButtonItem = UIBarButtonItem(customView: container)
        if #available(iOS 26.0, *) {
            barButtonItem.hidesSharedBackground = true
        }
        return [barButtonItem]
    }
    
    private func createRightBarButtonItems(rightItemsType: LXNavBarRightItemsType? = LXNavBarRightItemsType.r_none) -> Array<UIBarButtonItem> {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        
        switch rightItemsType {
        case .r_none:
            break
        case .r_exit:
            let dismissBtn = createRightDismissBtn()
            container.addSubview(dismissBtn)
            NSLayoutConstraint.activate([
                container.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh + 4),
                container.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBarHeight),
                dismissBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                dismissBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -4), // 右侧侧最右边的 UIBarButtonItem 距离屏幕右侧间距 20，这样才能保证 button 距离屏幕右侧为 24
            ])
            break
        case .r_close:
            let closeBtn = createRightCloseBtn()
            container.addSubview(closeBtn)
            NSLayoutConstraint.activate([
                container.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh + 4),
                container.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBarHeight),
                closeBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                closeBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -4), // 右侧侧最右边的 UIBarButtonItem 距离屏幕右侧间距 20，这样才能保证 button 距离屏幕右侧为 24
            ])
            break
        case .r_exit_setting:
            let dismissBtn = createRightDismissBtn()
            let settingBtn = createRightSettingBtn()
            container.addSubview(dismissBtn)
            container.addSubview(settingBtn)
            NSLayoutConstraint.activate([
                container.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh * 2 + 6 + 4),
                container.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBarHeight),
                
                dismissBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                dismissBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -4), // 右侧侧最右边的 UIBarButtonItem 距离屏幕右侧间距 20，这样才能保证 button 距离屏幕右侧为 24
                
                settingBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
                settingBtn.trailingAnchor.constraint(equalTo: dismissBtn.leadingAnchor, constant: -6)
            ])
            break
        default:
            break
        }
        
        let barButtonItem = UIBarButtonItem(customView: container)
        if #available(iOS 26.0, *) {
            barButtonItem.hidesSharedBackground = true
        }
        return [barButtonItem]
    }
    
    // 创建左侧的返回 button
    private func createLeftBackBtn() -> UIButton {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 20, left: 40, bottom: 20, right: 20)
        button.addTarget(self, action: #selector(backAction), for: .touchUpInside)
        button.setImage(UIImage(named: "lx_back"), for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh),
            button.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnHeight),
        ])
        return button
    }
    
    // 创建左侧的 title label
    private func createLeftTitleLab(leftTitle: String?) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .left
        label.font = getLexarFont(type: .font_heading4)
        label.textColor = getLexarColor(type: .color_text0)
        label.text = leftTitle
        label.sizeToFit()
        label.translatesAutoresizingMaskIntoConstraints = false
        let labelWidth = min(label.intrinsicContentSize.width, LXNFCNavigationBar.lx_navLeftTitleLabMaxWidth)
        NSLayoutConstraint.activate([
            label.widthAnchor.constraint(equalToConstant: labelWidth),
            label.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnHeight)
        ])
        return label
    }
    
    // 创建右侧退出的 button
    private func createRightDismissBtn() -> UIButton {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.setImage(UIImage(named: "Dismiss_dot"), for: .normal)
        button.addTarget(self, action: #selector(dismissAction), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh),
            button.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnHeight),
        ])
        return button
    }
    
    // 创建右侧 X 的 button
    private func createRightCloseBtn() -> UIButton {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.setImage(UIImage(named: "Close_dot"), for: .normal)
        button.addTarget(self, action: #selector(closeAction), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh),
            button.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnHeight),
        ])
        return button
    }

    // 创建右侧设置的 button
    private func createRightSettingBtn() -> UIButton {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.setImage(UIImage(named: "setting"), for: .normal)
        button.addTarget(self, action: #selector(settingAction), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnWitdh),
            button.heightAnchor.constraint(equalToConstant: LXNFCNavigationBar.lx_navBtnHeight),
        ])
        return button

    }
    
    // MARK: - Actions
    
    @objc private func backAction() {
        if let backAction = onLeftBackBtnTapped {
            backAction()
        } else if let nav = viewController?.navigationController, nav.viewControllers.count > 1  {
            nav.popViewController(animated: true)
        }
    }
    
    @objc private func dismissAction() {
        onRightDismissBtnTapped?()
    }
    
    @objc private func closeAction() {
        onRightCloseBtnTapped?()
    }
    
    @objc private func settingAction() {
        onRightSettingBtnTapped?()
    }
}
