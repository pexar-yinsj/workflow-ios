//
//  AlbumHeader.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit

class AlbumHeader: UICollectionReusableView {
    lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.textColor = getLexarColor(type: .color_text0)
        label.font = getLexarFont(type: .font_heading6)
        label.textAlignment = .left
        return label
    }()
    lazy var select: UIButton = {
        let select = SelectButton()
        select.checkedImage = UIImage(named: "album_select_all")
        select.uncheckedImage = UIImage(named: "album_unselect_all")
        select.buttonTitle = "Select All"
        select.addTarget(self, action: #selector(selectAllAction), for: .touchUpInside)
        return select
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
    }
    
    private func createSubViews() {
        addSubview(select)
        addSubview(titleLabel)
        
        select.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.centerY.equalTo(self.snp.centerY)
            make.height.equalTo(33)
        }
        
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.bottom.equalTo(0)
            make.right.equalTo(select.snp.left).offset(-8)
            make.height.equalTo(33)
        }
    }
    
    @objc func selectAllAction() {
        print(message: "selectAllAction")
    }
    
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
