//
//  LexarQuickOffloadView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/1.
//

import UIKit

class LexarQuickOffloadView: UIView {

    var clickClosure: (() -> Void)?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        
        let view = UIView()
        self.addSubview(view)
        view.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(15)
            make.bottom.equalTo(-15)
            make.size.equalTo(CGSizeMake(70, 70))
        }
        
        let img = UIImageView(image: UIImage(named: "quick_offload"))
        view.addSubview(img)
        img.snp.makeConstraints { make in
            make.center.equalTo(view.snp.center)
        }
        
        let title = UILabel()
        title.text = NSLocalizedString("app_filemanager_quick_offload", comment: "")
        title.textColor = getLexarColor(type: .color_text0)
        title.font = getLexarFont(type: .font_body_semibold1)
        self.addSubview(title)
        title.snp.makeConstraints { make in
            make.top.equalTo(19)
            make.left.equalTo(img.snp.right).offset(12)
            make.height.equalTo(22)
        }
        
        let des = UILabel()
        des.text = NSLocalizedString("app_main_function_tip", comment: "")
        des.numberOfLines = 0
        des.textColor = getLexarColor(type: .color_text2)
        des.font = getLexarFont(type: .font_body_regular3)
        self.addSubview(des)
        des.snp.makeConstraints { make in
            make.top.equalTo(title.snp.bottom).offset(4)
            make.left.equalTo(img.snp.right).offset(12)
            make.right.equalTo(-12)
            make.height.equalTo(36)
            make.bottom.equalTo(-19)
        }
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(back))
        self.addGestureRecognizer(tapGesture)
        
    }
    
    @objc func back() {
        clickClosure?()
        if let click = clickClosure {
            click()
        }
    }
    
}
