//
//  LexarCalendarHeaderView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/1.
//

import UIKit

class LexarCalendarHeaderView: FSCalendarHeaderView {
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .left
        label.font = kFontBoldSize(16)
        label.textColor = kColor_666666
        return label
    }()
    
    var title: String? {
        didSet {
            titleLabel.text = title
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = .white
        self.addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(20)
            make.bottom.top.right.equalTo(0)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}
