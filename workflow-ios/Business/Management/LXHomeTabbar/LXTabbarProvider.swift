//
//  LXTabbarProvider.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/17.
//

class LXTabbarProvider: LXTabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()

        // Configure custom view controllers
        let homeVC = LXHomePageVC()
        let moreVC = LexarUserCenterViewController()

        homeVC.tabBarItem = UITabBarItem(title: "main_nav_home".lx_localized(), image: UIImage(named: "tabbar_home_nor"), tag: 0)
        moreVC.tabBarItem = UITabBarItem(title: "main_nav_more".lx_localized(), image: UIImage(named: "tabbar_more_nor"), tag: 1)

        self.viewControllers = [homeVC, moreVC]
        
        // Set default selected index to Home (index 0)
        self.selectedIndex = 0
        updateSelectedTabAppearance(for: 0)
    }
}
