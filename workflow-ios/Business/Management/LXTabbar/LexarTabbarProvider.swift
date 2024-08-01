//
//  LexarTabbarProvider.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import Foundation
import UIKit

enum LexarTabbarProvider {
    
    static func customStyle() -> LexarTabBarController {
        let home = LexarHomeViewController()
        
        let item1 = UITabBarItem()
        item1.image = UIImage.init(named: "tabbar_home_sel")
        item1.selectedImage = UIImage.init(named: "tabbar_home_sel")
        item1.title = "home"
        item1.titleColor = getLexarColor(type: .color_text0)
        item1.selectedTitleColor = getLexarColor(type: .color_text0)
        item1.iconColor = getLexarColor(type: .color_text0)
        item1.selectedIconColor = getLexarColor(type: .color_primary_default)
        home.tabBarItem = item1
        
        let usr = LexarUserCenterViewController()
        
        let item2 = UITabBarItem()
        item2.image = UIImage.init(named: "tabbar_more_nor")
        item2.selectedImage = UIImage.init(named: "tabbar_more_sel")
        item2.title = "More"
        item2.titleColor = getLexarColor(type: .color_text0)
        item2.selectedTitleColor = getLexarColor(type: .color_text0)
        item2.iconColor = getLexarColor(type: .color_text0)
        item2.selectedIconColor = getLexarColor(type: .color_primary_default)
        usr.tabBarItem = item2
        
        let tab = LexarTabBarController()
//        tab.hideTopLine()
//        tab.setTabbarBackColor(.yellow)
//        tab.setTabbarBackImage(UIImage(named: "bg_Image"))
        tab.viewControllers = [home, usr]
        tab.selectedIndex = 0
        tab.didSelect { (inx) in
            print("\(inx)")
        }
        return tab
    }
    
    static func systemStyle() -> UITabBarController {
        let tabBarController = UITabBarController()
        let home = LexarHomeViewController()
        let usr = LexarUserCenterViewController()
        home.tabBarItem = UITabBarItem(title: "Home", image: UIImage(named: "tabbar_home_nor")?.withRenderingMode(.alwaysOriginal), selectedImage: UIImage(named: "tabbar_home_sel")?.withRenderingMode(.alwaysOriginal))
        home.tabBarItem.setTitleTextAttributes([
            NSAttributedString.Key.foregroundColor : getLexarColor(type: .color_text0),
            NSAttributedString.Key.font : getLexarFont(type: .font_body_regular4)
        ], for: .normal)
        home.tabBarItem.setTitleTextAttributes([
            NSAttributedString.Key.foregroundColor : getLexarColor(type: .color_primary_default),
            NSAttributedString.Key.font : getLexarFont(type: .font_body_semibold4)
        ],for: .selected)
        
        usr.tabBarItem = UITabBarItem(title: "More", image: UIImage(named: "tabbar_more_nor")?.withRenderingMode(.alwaysOriginal), selectedImage: UIImage(named: "tabbar_more_sel")?.withRenderingMode(.alwaysOriginal))
        usr.tabBarItem.setTitleTextAttributes([
            NSAttributedString.Key.foregroundColor : getLexarColor(type: .color_text0),
            NSAttributedString.Key.font : getLexarFont(type: .font_body_regular4)
        ],for: .normal)
        usr.tabBarItem.setTitleTextAttributes([
            NSAttributedString.Key.foregroundColor : getLexarColor(type: .color_primary_default),
            NSAttributedString.Key.font : getLexarFont(type: .font_body_semibold4)
        ], for: .selected)
        
        tabBarController.viewControllers = [home, usr]
        
        let view = UIView(frame: CGRectMake(0, -1, kScreenWidth, 1))
        view.backgroundColor = getLexarColor(type: .color_background1)
        UITabBar.appearance().addSubview(view)
        
        return tabBarController
    }
    
    static func createImage(with color: UIColor) -> UIImage? {
        let rect = CGRect(x: 0, y: 0, width: 1, height: 1)
        UIGraphicsBeginImageContext(rect.size)
        let context = UIGraphicsGetCurrentContext()
        context?.setFillColor(color.cgColor)
        context?.fill(rect)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image
    }
}

