//
//  LexarActionSheetViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/24.
//

import UIKit

class LexarActionSheetViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_view_clear)
        initView()
    }
    
    func initView() {
        let xxx = LexarSetNameView()
        view.addSubview(xxx)
        xxx.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
        }
    }
    
}
