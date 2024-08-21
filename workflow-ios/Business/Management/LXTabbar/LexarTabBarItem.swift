//
//  LexarTabBarItem.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/21.
//

import UIKit

public class LexarTabBarItem: UITabBarItem {

    internal weak var tabBar: LexarTabBar?
    public private(set) var containerView: LexarTabBarItemContainerView?
    
    /// 初始化方法
    public init(containerView: LexarTabBarItemContainerView) {
        super.init()
        self.containerView = containerView
    }
    
    /// 设置`item`的宽度，如果为`nil`或者`0`，框架内部会自动设置宽度(当`tabBar`的`layoutType`为`fillUp`时，有效)
    public var itemWidth: CGFloat? {
        didSet {
            guard let tabBar = self.tabBar else { return }
            if tabBar.layoutType == .fillUp {
                tabBar.setNeedsLayout()
                tabBar.layoutIfNeeded()
            }
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
