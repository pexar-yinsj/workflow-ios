//
//  LexarSupperView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/1.
//

import UIKit

class LexarSupperView: UIView {
    
    public var titleString: String? {
        didSet {
            title.text = titleString
        }
    }
    
    public var desString: String? {
        didSet {
            des.text = desString
        }
    }
    
    public var imgName: String? {
        didSet {
            img.image = UIImage(named: imgName!)
        }
    }

    var clickClosure: (() -> Void)?
    
    private lazy var title: UILabel = {
        let title = UILabel()
        title.textColor = getLexarColor(type: .color_text0)
        title.font = getLexarFont(type: .font_body_semibold1)
        return title
    }()
    
    private lazy var des: UILabel = {
        let des = UILabel()
        des.numberOfLines = 0
        des.textColor = getLexarColor(type: .color_text2)
        des.font = getLexarFont(type: .font_body_regular3)
        return des
    }()
    
    private lazy var img: UIImageView = {
        let img = UIImageView()
        return img
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        
        let view = UIView()
        self.addSubview(view)
        view.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(15)
            make.bottom.equalTo(-15)
            make.size.equalTo(CGSizeMake(70, 70))
        }
        
        view.addSubview(img)
        img.snp.makeConstraints { make in
            make.center.equalTo(view.snp.center)
        }
        
        self.addSubview(title)
        title.snp.makeConstraints { make in
            make.top.equalTo(19)
            make.left.equalTo(img.snp.right).offset(12)
            make.height.equalTo(22)
        }
        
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
