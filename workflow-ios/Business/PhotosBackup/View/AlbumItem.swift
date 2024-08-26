//
//  AlbumItem.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit

class AlbumItem: UICollectionViewCell {
    let imageView = UIImageView()
    let titleLabel = UILabel()
    let subtitleLabel = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }
    
    private func setupViews() {
        // 配置 imageView
        imageView.contentMode = .scaleAspectFit
        imageView.layer.cornerRadius = 8
        imageView.clipsToBounds = true
        contentView.addSubview(imageView)
        
        // 配置 titleLabel
        titleLabel.font = getLexarFont(type: .font_body_semibold2)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        contentView.addSubview(titleLabel)
        
        // 配置 subtitleLabel
        subtitleLabel.font = getLexarFont(type: .font_body_regular3)
        subtitleLabel.textColor = getLexarColor(type: .color_text2)
        contentView.addSubview(subtitleLabel)
        
        // 使用 SnapKit 设置布局
        imageView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.height.equalTo(imageView.snp.width) // 使图片为正方形
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(imageView.snp.bottom).offset(8)
            make.left.right.equalToSuperview()
        }
        
        subtitleLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(4)
            make.left.right.equalToSuperview()
            make.bottom.equalToSuperview().offset(-8)
        }
    }
    
    // 配置单元格数据的方法
    func configure(with image: UIImage, title: String, subtitle: String) {
        imageView.image = image
        titleLabel.text = title
        subtitleLabel.text = subtitle
    }
}
