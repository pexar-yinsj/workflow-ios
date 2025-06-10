//
//  LXNFCSettingSectionHeader.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/6.
//

import UIKit
import SnapKit

class LXNFCSettingSectionHeader: UITableViewHeaderFooterView {
    static let reuseIdentifier = "k_LXNFCSettingViewSectionHeader"
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textAlignment = .left
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var desLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text3)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textAlignment = .left
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupView() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        contentView.addSubview(titleLabel)
        contentView.addSubview(desLabel)
        
        titleLabel.snp.makeConstraints { make in
            make.top.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        desLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        self.layoutIfNeeded()
    }

    func configSectionHeader (title: String?, des: String?) {
        titleLabel.text = title
        if let desText = des {
            desLabel.isHidden = false
            desLabel.text = desText
            contentView.snp.remakeConstraints { make in
                make.top.left.right.equalTo(0)
                make.bottom.equalTo(desLabel.snp.bottom).offset(0)
            }
        } else {
            desLabel.isHidden = true
            contentView.snp.remakeConstraints { make in
                make.top.left.right.equalTo(0)
                make.bottom.equalTo(titleLabel.snp.bottom).offset(0)
            }
        }
    }
}
