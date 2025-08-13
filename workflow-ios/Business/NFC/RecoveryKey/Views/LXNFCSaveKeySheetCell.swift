//
//  LXNFCSaveKeySheetCell.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/9.
//

import UIKit

class LXNFCSaveKeySheetCell: UITableViewCell {

    static let identifier = "k_LXNFCSaveKeySheetCell"
    
    // MARK: - UI Elements
    private let containerView = UIView()
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    
    private lazy var starImageView: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "nfc_star")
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
    func configure(iconName: String, title: String, description: String, hideStar: Bool = true) {
        starImageView.isHidden = hideStar
        iconImageView.image = UIImage(named: iconName)
        titleLabel.text = title
        descriptionLabel.text = description
    }
    
    // 点击了 cell 后更新 UI
    func doClickedCell (selectedIconName: String) {
        containerView.backgroundColor = UIColor.colorWith(hexString: "#E7EDE6")
        containerView.layer.borderColor = getLexarColor(type: .color_success_default).cgColor
        containerView.layer.borderWidth = 1.0
    }
    
    // MARK: - Private Methods
    private func setupViews() {
        containerView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        starImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        
        containerView.layer.cornerRadius = 6
        containerView.clipsToBounds = true
        containerView.backgroundColor = getLexarColor(type: .color_card0)
        contentView.addSubview(containerView)
        
        containerView.addSubview(iconImageView)
        containerView.addSubview(starImageView)
        starImageView.isHidden = true
        
        titleLabel.font = UIFont.boldSystemFont(ofSize: 15)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        titleLabel.numberOfLines = 0
        containerView.addSubview(titleLabel)

        descriptionLabel.font = UIFont.systemFont(ofSize: 15)
        descriptionLabel.textColor = getLexarColor(type: .color_text4)
        descriptionLabel.numberOfLines = 0
        containerView.addSubview(descriptionLabel)
        
        containerView.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        starImageView.snp.makeConstraints { make in
            make.left.top.equalTo(0)
            make.width.height.equalTo(27)
        }
        iconImageView.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.width.height.equalTo(32)
            make.centerY.equalToSuperview()
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(12)
            make.left.equalTo(iconImageView.snp.right).offset(12)
            make.right.equalTo(-12)
        }
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.left.equalTo(iconImageView.snp.right).offset(12)
            make.right.equalTo(-12)
        }
        
        containerView.snp.makeConstraints { make in
            make.bottom.equalTo(descriptionLabel.snp.bottom).offset(12)
        }
        
        contentView.snp.makeConstraints { make in
            make.top.left.right.equalTo(0)
            make.bottom.equalTo(containerView.snp.bottom).offset(0)
        }
    }
}
