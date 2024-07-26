//
//  LexarNavigationViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/22.
//

import UIKit

enum rightBarItemsType {
    case r_none
    case r_exit
    case r_exit_setting
}

enum leftBarItemsType {
    case l_back
    case l_back_title
}

class LexarNavigationViewController: UINavigationController {
    
    public var rightItemsType: rightBarItemsType = .r_exit
    public var leftItemsType: leftBarItemsType = .l_back

    override func viewDidLoad() {
        super.viewDidLoad()
        
        let navigationBar = UINavigationBar.appearance()
        navigationBar.titleTextAttributes = [
            NSAttributedString.Key.foregroundColor: getLexarColor(type: .color_text0),
            NSAttributedString.Key.font: getLexarFont(type: .font_heading4)
        ]
        let appearance = UINavigationBarAppearance()
        appearance.backgroundColor = getLexarColor(type: .color_background0)
        appearance.backgroundEffect = nil
        appearance.shadowColor = .clear
        
        navigationBar.scrollEdgeAppearance = appearance
        navigationBar.standardAppearance = appearance
        
        barbuttonsSet()
        
    }
    
    @objc func barbuttonsSet() {
        if rightItemsType == .r_none {
            self.navigationItem.rightBarButtonItem = nil
            self.navigationItem.rightBarButtonItems = []
        }
        
        if rightItemsType == .r_exit {
            if let icon = UIImage(named: "Close_dot") {
                self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "", image: icon, target: self, action: #selector(closeToRoot))
            }
        }
        if rightItemsType == .r_exit_setting {
            var b_close = UIBarButtonItem()
            if let icon = UIImage(named: "Close_dot") {
                b_close = UIBarButtonItem(title: "", image: icon, target: self, action: #selector(closeToRoot))
            }
            
            var b_setting = UIBarButtonItem()
            if let icon = UIImage(named: "setting") {
                b_setting = UIBarButtonItem(title: "", image: icon, target: self, action: #selector(closeToRoot))
            }
            self.navigationItem.rightBarButtonItems = [b_close, b_setting]
        }
        
        if let icon = UIImage(named: "chevron_left") {
            self.navigationItem.leftBarButtonItem = UIBarButtonItem(title: "", image: icon, target: self, action: #selector(popView))
        }
        
    }
    
    @objc func closeToRoot() {
        self.navigationController?.popToRootViewController(animated: true)
    }
    
    @objc func popView() {
        self.navigationController?.popViewController(animated: true)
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
