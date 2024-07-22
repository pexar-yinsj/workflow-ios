//
//  LexarNavigationViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/22.
//

import UIKit

enum rightBarItemsType {
    case r_exit
    case r_exit_setting
}

class LexarNavigationViewController: UINavigationController {
    
    public var rightItemsType: rightBarItemsType = .r_exit

    override func viewDidLoad() {
        super.viewDidLoad()

        if rightItemsType == .r_exit {
            if let icon = UIImage(systemName: "Close_dot") {
                self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "", image: icon, target: self, action: #selector(closeToRoot))
            }
        }
        if rightItemsType == .r_exit_setting {
            var b_close = UIBarButtonItem()
            if let icon = UIImage(systemName: "Close_dot") {
                b_close = UIBarButtonItem(title: "", image: icon, target: self, action: #selector(closeToRoot))
            }
            
            var b_setting = UIBarButtonItem()
            if let icon = UIImage(systemName: "setting") {
                b_setting = UIBarButtonItem(title: "", image: icon, target: self, action: #selector(closeToRoot))
            }
            self.navigationItem.rightBarButtonItems = [b_close, b_setting]
        }
        
        
    }
    
    @objc func closeToRoot() {
        self.navigationController?.popToRootViewController(animated: true)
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
