//
//  AlbumHeader.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit

//class AlbumHeader: UICollectionReusableView {
//    
//    var selectAllClosure: ((Bool) -> Void)?
//    
//    private lazy var titleLabel: UILabel = {
//        let label = UILabel()
//        label.textColor = getLexarColor(type: .color_text0)
//        label.font = getLexarFont(type: .font_heading6)
//        label.textAlignment = .left
//        return label
//    }()
//    private lazy var select: UIButton = {
//        var config = UIButton.Configuration.plain()
//        config.title = "Select All"
//        config.image = UIImage(named: "album_unselect_all") // Default image
//        config.imagePlacement = .trailing
//        config.imagePadding = 8
//        config.background.backgroundColor = .clear
//        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
//        
//        let button = UIButton(configuration: config)
//        button.setImage(UIImage(named: "album_select_all"), for: .selected)
//        button.setImage(UIImage(named: "album_unselect_all"), for: .normal)
//        button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
//        button.setTitleColor(getLexarColor(type: .color_text0), for: .selected)
//        button.titleLabel?.font = getLexarFont(type: .font_body_regular3)
//        button.isSelected = true
//        button.addTarget(self, action: #selector(selectAllAction), for: .touchUpInside)
//        return button
//    }()
//    
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        
//        createSubViews()
//    }
//    
//    private func createSubViews() {
//        addSubview(select)
//        addSubview(titleLabel)
//        
//        select.snp.makeConstraints { make in
//            make.right.equalTo(-24)
//            make.centerY.equalTo(self.snp.centerY)
//            make.height.equalTo(34)
//        }
//        
//        titleLabel.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.top.bottom.equalTo(0)
////            make.right.equalTo(select.snp.left).offset(-8)
//            make.height.equalTo(34)
//        }
//        select.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
//        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
//    }
//    
//    public func config(title: String, buttonTitle: String) {
//        titleLabel.text = title
//        select.setTitle(buttonTitle, for: .normal)
//    }
//    
//    @objc private func selectAllAction() {
//        select.isSelected.toggle()
//        if let selectAll = selectAllClosure {
//            selectAll(select.isSelected)
//        }
//    }
//    /// 外部同步状态用
//    public func synSelectButtonStatus(status: Bool) {
//        select.isSelected = status
//    }
//    
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//    }
//}


class LXSelectAlbumHeader: UICollectionReusableView {
    
    var selectAllClosure: ((Bool) -> Void)?
    
    // Title Label
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.textColor = .black
        label.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        label.textAlignment = .left
        return label
    }()
    
    // Description Label
    private lazy var descriptionLabel: UILabel = {
        let label = UILabel()
        label.textColor = .gray
        label.font = UIFont.systemFont(ofSize: 12)
        label.textAlignment = .left
        return label
    }()
    
    // Select All Button
    private lazy var selectButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.title = "Select All"
        config.image = UIImage(named: "album_unselect_all") // Default unselected image
        config.imagePlacement = .trailing
        config.imagePadding = 8
        config.background.backgroundColor = .clear
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
        
        let button = UIButton(configuration: config)
        button.setImage(UIImage(named: "album_select_all"), for: .selected)
        button.setImage(UIImage(named: "album_unselect_all"), for: .normal)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .selected)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        button.isSelected = false // Default to unselected
        button.contentHorizontalAlignment = .right
        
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
        selectButton.setTitle(selectButton.isSelected ? "Deselect All" : "Select All", for: .normal)
        selectAllClosure?(selectButton.isSelected)
    }
    
    // Synchronize the Select All button status
    public func synSelectButtonStatus(status: Bool) {
        selectButton.isSelected = status
        selectButton.setTitle(status ? "Deselect All" : "Select All", for: .normal)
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
            make.right.equalTo(selectButton.snp.left).offset(-8)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(0)
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.right.equalTo(selectButton.snp.left).offset(-8)
        }
        
        selectButton.snp.makeConstraints { make in
            make.right.equalToSuperview().offset(0)
            make.centerY.equalToSuperview()
            make.height.equalTo(34)
        }
    }
    
    // 提供公开的方法用于更新 descriptionLabel
    public func updateDescriptionLabelText(with text: String) {
        descriptionLabel.text = text
    }
}
