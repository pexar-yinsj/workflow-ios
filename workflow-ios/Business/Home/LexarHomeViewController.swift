//
//  LexarHomeViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit
import MobileCoreServices

class LexarHomeViewController: LexarViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        initView()
    }
    
    func initView() {
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back
        titleView.title = ""
        view.addSubview(titleView)
        
        let img_bg = UIImageView(image: UIImage(named: "homepage_product"))
        img_bg.contentMode = .scaleAspectFill
        view.addSubview(img_bg)
        img_bg.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(titleView.snp.bottom)
            make.bottom.equalTo(0)
        }
        
        let img_lexar = UIImageView(image: UIImage(named: "lexar_lexar"))
        view.addSubview(img_lexar)
        img_lexar.snp.makeConstraints { make in
            make.left.equalTo(25)
            make.top.equalTo(titleView.snp.bottom)
        }
        
        let qk_button = LexarQuickOffloadView()
        qk_button.Lexar_shadow0()
        view.addSubview(qk_button)
        qk_button.clickClosure = { [self] in
            quickBackAction()
        }
        qk_button.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-135)
        }
    }
    
    func quickBackAction() {
        let quickBack = LexarQuickBackController()
        quickBack.modalPresentationStyle = .fullScreen
        self.present(quickBack, animated: true)
        self.navigationController?.pushViewController(quickBack, animated: true)
        
    }
}
