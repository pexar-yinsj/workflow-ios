//
//  LexarTabbarProvider.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import Foundation
import UIKit

enum LexarTabbarProvider {
    
    static func customStyle() -> LXTabBarController {
        let tabBarController = LXTabBarController()
        let home = LexarHomeViewController()
        let usr = LexarUserCenterViewController()
//        let home = LexarNavigationViewController(rootViewController: LexarHomeViewController())
//        let usr = LexarNavigationViewController(rootViewController: LexarUserCenterViewController())
        
        home.tabBarItem = LXTabBarItem.init(title: "Home", image: UIImage(named: "tabbar_home_nor"), selectedImage: UIImage(named: "tabbar_home_sel"))
        usr.tabBarItem = LXTabBarItem.init(title: "More", image: UIImage(named: "tabbar_me_nor"), selectedImage: UIImage(named: "tabbar_me_sel"))
        
        tabBarController.viewControllers = [home, usr]
        
        return tabBarController
    }
}

