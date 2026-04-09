//
//  LXNFCNavigationController.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/9.
//

import UIKit

class LXNFCNavigationController: UINavigationController, UIGestureRecognizerDelegate {

    private var appearTime: TimeInterval = 0
    
    override init(rootViewController: UIViewController) {
        super.init(navigationBarClass: LXNFCNavigationBar.self, toolbarClass: nil)
        viewControllers = [rootViewController]
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }
     
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.interactivePopGestureRecognizer?.delegate = self
        self.interactivePopGestureRecognizer?.isEnabled = true
    }
    
    override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        super.pushViewController(viewController, animated: animated)
        // 恢复滑动返回代理（必要时）
        self.interactivePopGestureRecognizer?.delegate = self
    }
    
    func markAppearTime() {
        appearTime = CACurrentMediaTime()
    }
    
    // 只在非根控制器时允许滑动返回
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        let currentTime = CACurrentMediaTime()
        if currentTime - appearTime < 0.5 {
            // VC 刚出现的 0.5 秒内禁止手势返回，防止键盘弹出造成的冲突
            return false
        }
        return self.viewControllers.count > 1
    }
    
    /**
     提供外部接口，供 UIViewController 设置样式及点击的回调

      - Parameters:
         - viewController: 待设置导航栏样式的 VC
         - leftItemsType: 导航栏左侧 BarButtonItem 的样式
         - rightItemsType: 导航栏右侧侧 BarButtonItem 的样式
         - leftTitle: 左侧的标题
         - leftBackBtnTapClosure: 左侧 backButton 点击后的回调
         - rightCloseBtnTapClosure: 右侧 close button 点击后的回调
         - rightDismissBtnTapClosure: 右侧 dismiss button 点击后的回调
         - rightSettingBtnTapClosure: 右侧 setting button 点击后的回调
     */
    func lx_setNavBar(viewController: UIViewController?,
                      leftItemsType: LXNavBarLeftItemsType? = LXNavBarLeftItemsType.l_none,
                      rightItemsType: LXNavBarRightItemsType? = LXNavBarRightItemsType.r_none,
                      leftTitle: String? = nil,
                      leftBackBtnTapClosure: (() -> Void)? = nil,
                      rightCloseBtnTapClosure: (() -> Void)? = nil,
                      rightDismissBtnTapClosure: (() -> Void)? = nil,
                      rightSettingBtnTapClosure: (() -> Void)? = nil) {
        guard let viewCtl = viewController, let navBar = self.navigationBar as? LXNFCNavigationBar else {
            return
        }
        
        // 1. 隐藏系统返回按钮
        viewCtl.navigationItem.hidesBackButton = true
        // 2. 确保没有遗留的系统返回按钮（有时需要设置为 nil）
        viewCtl.navigationItem.leftBarButtonItem = nil
        // 3. 关闭大标题
        viewCtl.navigationItem.largeTitleDisplayMode = .never
        
        navBar.lx_generateBarButtonItems(viewController: viewCtl,
                                         leftItemsType: leftItemsType,
                                         rightItemsType: rightItemsType,
                                         leftTitle: leftTitle)
        
        if (leftBackBtnTapClosure != nil) {
            // 允许每个 UIViewController 单独设置点击后的回调
            navBar.onLeftBackBtnTapped = leftBackBtnTapClosure
        } else {
            // 如果已经设置了回调则延续上一个 UIViewController 设置的回调
            // 如果没有设置回调则走兜底，点击了 backButton 后的回调，回到上一级
            navBar.onLeftBackBtnTapped = { [weak self] in
                self?.popViewController(animated: true)
            }
        }
        
        if (rightCloseBtnTapClosure != nil) {
            // 允许每个 UIViewController 单独设置点击后的回调
            navBar.onRightCloseBtnTapped = rightCloseBtnTapClosure
        } else if navBar.onRightCloseBtnTapped == nil {
            // 如果已经设置了回调则延续上一个 UIViewController 设置的回调
            // 如果没有设置回调则走兜底，回到 NavigationController 的 rootVC
            navBar.onRightCloseBtnTapped = { [weak self] in
                self?.popToRootViewController(animated: true)
            }
        }
        
        if (rightDismissBtnTapClosure != nil) {
            // 允许每个 UIViewController 单独设置点击后的回调
            navBar.onRightDismissBtnTapped = rightDismissBtnTapClosure
        } else if navBar.onRightDismissBtnTapped == nil {
            // 如果已经设置了回调则延续上一个 UIViewController 设置的回调
            // 如果没有设置回调则走兜底，点击了 backButton 后的回调，回到上一级
            navBar.onRightDismissBtnTapped = { [weak self] in
                self?.dismiss(animated: true, completion: nil)
            }
        }
        
        if (rightSettingBtnTapClosure != nil) {
            // 允许每个 UIViewController 单独设置点击后的回调
            navBar.onRightSettingBtnTapped = rightSettingBtnTapClosure
        } else if navBar.onRightSettingBtnTapped == nil {
            // 如果已经设置了回调则延续上一个 UIViewController 设置的回调
            // 如果没有设置回调则走兜底
            navBar.onRightSettingBtnTapped = {
#if DEBUG && !APPCLIP
                // 在 debug 环境给用户弹出错误提示
                LXCustomToast.shared.show(
                    message: "!!!! 请添加点击设置 button 的回调",
                    icon: nil,
                    isLoading: true,
                    duration: 1.0,
                    interaction: false,
                    bottomOffset: 352
                )
#endif
            }
        }
    }
}
