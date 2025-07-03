//
//  AlbumHeader.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit

class LXSelectAlbumHeader: UICollectionReusableView {
    
    var selectAllClosure: ((Bool) -> Void)?
    
    // Title Label
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.textColor = getLexarColor(type: .color_text0)
        label.font = UIFont.systemFont(ofSize: 17, weight: .bold)
        label.textAlignment = .left
        label.numberOfLines = 0
        return label
    }()
    
    // Description Label
    private lazy var descriptionLabel: UILabel = {
        let label = UILabel()
        label.textColor = getLexarColor(type: .color_text2)
        label.font = UIFont.systemFont(ofSize: 15)
        label.textAlignment = .left
        label.numberOfLines = 0
        return label
    }()
    
    // Select All Button
    private lazy var selectButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.title = "app_album_select_all".lx_localized()
        config.image = UIImage(named: "album_unselect_all") // Default unselected image
        config.imagePlacement = .trailing
        config.imagePadding = 8
        config.background.backgroundColor = .clear
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0) // Removed top padding to 0

        let button = UIButton(configuration: config)
        button.setImage(UIImage(named: "select_album_select_all"), for: .selected)
        button.setImage(UIImage(named: "select_album_unselect_all"), for: .normal)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .selected)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        button.isSelected = false // Default to unselected
        button.contentHorizontalAlignment = .right
        button.contentVerticalAlignment = .top // Align title and image to the top
        
        button.addTarget(self, action: #selector(selectAllAction), for: .touchUpInside)
        return button
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        // Add subviews
        addSubview(titleLabel)
        addSubview(descriptionLabel)
        addSubview(selectButton)
        
        setupConstraints()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupConstraints()
    }
    
    // Function to handle the "Select All" action
    @objc private func selectAllAction() {
        selectButton.isSelected.toggle()
        selectAllClosure?(selectButton.isSelected)
    }
    
    // Synchronize the Select All button status
    public func synSelectButtonStatus(status: Bool) {
        selectButton.isSelected = status
    }
    
    // Method to configure the header content
    public func config(title: String, description: String, buttonTitle: String) {
        titleLabel.text = title
        descriptionLabel.text = description
        selectButton.setTitle(buttonTitle, for: .normal)
    }
    
    // Setup AutoLayout constraints for subviews
    private func setupConstraints() {
        titleLabel.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(0)
            make.top.equalToSuperview().offset(0)
            make.right.equalTo(selectButton.snp.left).offset(-12)
        }
        
        selectButton.snp.makeConstraints { make in
            make.right.equalToSuperview().offset(0)
            make.top.equalTo(titleLabel.snp.top) // Align with the titleLabel's top
            make.width.equalTo(168) // Limit button width to 100 points
            make.height.equalTo(20) // 添加固定高度
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(0)
            make.top.equalTo(selectButton.snp.bottom).offset(8)
            make.right.equalToSuperview().offset(0)
//            make.height.equalTo(20)
            make.bottom.equalToSuperview() // 让最下面的 view 撑起整个 header
        }
    }
    
    // Provide a method to update description label text
    public func updateDescriptionLabelText(with text: NSMutableAttributedString) {
        descriptionLabel.attributedText = text
        // 强制计算 label 的真实高度
        descriptionLabel.setNeedsLayout()
        descriptionLabel.layoutIfNeeded()
        
        let totalHeight = (selectButton.height > 1 ? selectButton.height : 20)
                       + 8
                       + (descriptionLabel.height > 1 ? descriptionLabel.height : 23)
        
        self.snp.remakeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.height.equalTo(totalHeight)
        }
        
        self.setNeedsLayout()
        self.layoutIfNeeded()
    }
    
}
