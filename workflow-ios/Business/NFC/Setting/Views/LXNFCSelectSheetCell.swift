//
//  LXNFCSelectSheetCell.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/6.
//

import UIKit

class LXNFCSelectSheetCell: UITableViewCell {

    static let identifier = "k_LXNFCSelectSheetCell"
    
    // MARK: - UI Elements
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular1)
        label.textColor = getLexarColor(type: .color_text0)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textAlignment = .left
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var selectImage: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "backup_rules_icon_unselected") // 默认未选中图
        img.isUserInteractionEnabled = true
        return img
    }()

    // MARK: - Init
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        self.selectionStyle = .none
        self.backgroundColor = getLexarColor(type: .color_background0)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Public Methods
    func configure(title: String, isSelected: Bool = false) {
        titleLabel.text = title
        selectImage.image = UIImage(named: isSelected ? "backup_rules_icon_selected" : "backup_rules_icon_unselected")
    }
    
    // MARK: - Private Methods
    private func setupViews() {
        contentView.addSubview(titleLabel)
        contentView.addSubview(selectImage)
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(8)
            make.left.equalTo(0)
            make.right.equalTo(-65)
        }
        
        selectImage.snp.makeConstraints{ make in
            make.right.equalTo(0)
            make.width.height.equalTo(20)
            make.centerY.equalToSuperview()
        }
        
        contentView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.bottom.equalTo(titleLabel.snp.bottom).offset(8)
        }
    }
}
