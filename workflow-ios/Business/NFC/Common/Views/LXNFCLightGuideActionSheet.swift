//
//  LXNFCLightGuideActionSheet.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/26.
//

import UIKit

class LXNFCLightGuideActionSheet: UIView {
    
    // MARK: - UI Elements

    // 背景的 scrollview
    private let backScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.isScrollEnabled = true
        return scrollView
    }()
    
    // content view
    private let contentView: UIView = {
        let contentView = UIView()
        return contentView
    }()
    
    // 标题 Label
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // 描述 Label
    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 15)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text4)
        return label
    }()
    
    // 指示灯的图
    private let lightImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "nfc_light_guide")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // MARK: - Init
    override init(frame: CGRect) {
        super.init(frame: frame)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            setupUI()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            setupUI()
        }
    }
    
    // MARK: - Public Methods
    public func configSheetWithMsg (title: String?, description: String?) {
        titleLabel.text = title
        descriptionLabel.text = description
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type:.color_card0)
        self.snp.makeConstraints { make in
            make.width.equalTo(kScreenWidth)
            make.height.equalTo(482)
        }
        
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(descriptionLabel)
        contentView.addSubview(lightImageView)
        
        backScrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(34)
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(24)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        lightImageView.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom).offset(24)
            make.centerX.equalToSuperview()
        }
                
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(lightImageView.snp.bottom).offset(20)
        }
        
        self.layoutIfNeeded()
    }
}
