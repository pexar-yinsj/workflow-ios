//
//  LexarTabbarProvider.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/21.
//

import UIKit

class LexarTabbarProvider: LexarTabBarController {

    private lazy var homeItemContainerView: LexarTabBarItemContainerView = {
        let homeItemContainerView = LexarTabBarItemContainerView()
        homeItemContainerView.normalImage = UIImage(named: "tabbar_home_nor")
        homeItemContainerView.selectedImage = UIImage(named: "tabbar_home_sel")
        homeItemContainerView.title = NSLocalizedString("main_nav_home", comment: "")
        homeItemContainerView.normalTextColor = getLexarColor(type: .color_text3)
        homeItemContainerView.selectedTextColor = getLexarColor(type: .color_primary_default)
        homeItemContainerView.font = getLexarFont(type: .font_body_regular4)
        return homeItemContainerView
    }()
    
    private lazy var moreItemContainerView: LexarTabBarItemContainerView = {
        let moreItemContainerView = LexarTabBarItemContainerView()
        moreItemContainerView.normalImage = UIImage(named: "tabbar_more_nor")
        moreItemContainerView.selectedImage = UIImage(named: "tabbar_more_sel")
        moreItemContainerView.title = NSLocalizedString("main_nav_more", comment: "")
        moreItemContainerView.normalTextColor = getLexarColor(type: .color_text3)
        moreItemContainerView.selectedTextColor = getLexarColor(type: .color_primary_default)
        moreItemContainerView.font = getLexarFont(type: .font_body_regular4)
        return moreItemContainerView
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()

        let homeItem = LexarTabBarItem(containerView: self.homeItemContainerView)
        let moreItem = LexarTabBarItem(containerView: self.moreItemContainerView)
        
        let home = LexarHomeViewController()
        let more = LexarUserCenterViewController()
        home.tabBarItem = homeItem
        more.tabBarItem = moreItem
        
        homeItem.tabBar?.shadowColor = getLexarColor(type: .color_background1)
        moreItem.tabBar?.shadowColor = getLexarColor(type: .color_background1)
        
        let line = UIView(frame: CGRectMake(0, 0, kScreenWidth, 1))
        line.backgroundColor = getLexarColor(type: .color_background1)
        homeItem.containerView?.addSubview(line)
//        moreItem.containerView?.addSubview(line)
        
        self.viewControllers = [home, more]
        
    }
    

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}
