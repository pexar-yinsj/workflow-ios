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
        let topButton = UIButton()
        topButton.addTarget(self, action: #selector(topTapped), for: .touchUpInside)
        view.addSubview(topButton)
        topButton.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        let setNameView = LexarSetNameView()
        view.addSubview(setNameView)
        setNameView.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
        }
        
        setNameView.dismissClosure = {
            self.dismiss(animated: true)
        }
        
        setNameView.datePickerClosure = {
            
        }
        
    }
    
    @objc func topTapped() {
        self.dismiss(animated: true)
    }
    
}
