//
//  LexarViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit

class LexarViewController: UIViewController {
    
    lazy var titleView: LexarMiniTitleView = {
        titleView = LexarMiniTitleView.init(frame:CGRect(x: 0, y: kUIStatusBarHeight(), width: kScreenWidth, height: 40))
        titleView.leftBarType = .l_back
        titleView.rightBarType = .r_exit
        titleView.font = getLexarFont(type: .font_heading4)
        return titleView
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        view.backgroundColor = getLexarColor(type: .color_background0)
        
        
        view.addSubview(titleView)
        titleView.dismissClosure = { [self] in
            dismissToInitialViewController()
        }
        titleView.settingClosure = {
            // 设置页面
            let setting = LexarSettingViewController()
            setting.modalPresentationStyle = .fullScreen
            self.present(setting, animated: true)
        }
        titleView.backClosure = {
            self.dismiss(animated: true)
        }
        
        let line = UIView()
        line.backgroundColor = getLexarColor(type: .color_background1)
        view.addSubview(line)
        line.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.height.equalTo(1)
        }
    }
    
    @objc func dismissToInitialViewController() {
        dismissToRootViewController(animated: true)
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

extension UIViewController {
    func dismissToRootViewController(animated: Bool, completion: (() -> Void)? = nil) {
        if let presentingViewController = presentingViewController {
            presentingViewController.dismissToRootViewController(animated: animated, completion: completion)
        } else {
            dismiss(animated: animated, completion: completion)
        }
    }
}
