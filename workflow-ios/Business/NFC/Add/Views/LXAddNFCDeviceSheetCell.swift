//
//  LXAddNFCDeviceSheetCell.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/15.
//

import UIKit

class LXAddNFCDeviceSheetCell: UITableViewCell {

    static let identifier = "LXAddNFCDeviceSheetCell"
    
    // MARK: - UI Elements
    private let labelsContainerView = UIView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()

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
    func configure(title: String, description: String) {
        titleLabel.text = title
        descriptionLabel.text = description
    }
    
    // 点击了 cell 后更新 UI
    func doClickedCell () {
        labelsContainerView.backgroundColor = UIColor.colorWith(hexString: "#E7EDE6")
        labelsContainerView.layer.borderColor = getLexarColor(type: .color_success_default).cgColor
        labelsContainerView.layer.borderWidth = 1.0
    }
    
    // MARK: - Private Methods
    private func setupViews() {
        labelsContainerView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        
        labelsContainerView.layer.cornerRadius = 6
        labelsContainerView.clipsToBounds = true
        labelsContainerView.backgroundColor = getLexarColor(type: .color_card0)
        contentView.addSubview(labelsContainerView)
        
        titleLabel.font = UIFont.boldSystemFont(ofSize: 15)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        titleLabel.numberOfLines = 0
        labelsContainerView.addSubview(titleLabel)

        descriptionLabel.font = UIFont.systemFont(ofSize: 15)
        descriptionLabel.textColor = getLexarColor(type: .color_text4)
        descriptionLabel.numberOfLines = 0
        labelsContainerView.addSubview(descriptionLabel)
        
        labelsContainerView.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        titleLabel.snp.makeConstraints { make in
            make.top.left.equalTo(12)
            make.right.equalTo(-12)
        }
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.bottom.equalTo(labelsContainerView.snp.bottom).offset(-12)
        }
        
        labelsContainerView.snp.makeConstraints { make in
            make.bottom.equalTo(0)
        }
    }
}
