//
//  LXAlbumItem.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit

class LXAlbumItem: UICollectionViewCell {
    
    private lazy var imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.layer.cornerRadius = 12
        imageView.clipsToBounds = true
        return imageView
    }()
    
    private lazy var titleLabel: UILabel = {
        let titleLabel = UILabel()
        titleLabel.font = getLexarFont(type: .font_body_regular3)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        return titleLabel
    }()
    
    private lazy var subtitleLabel: UILabel = {
        let subtitleLabel = UILabel()
        subtitleLabel.font = getLexarFont(type: .font_body_regular3)
        subtitleLabel.textColor = getLexarColor(type: .color_text2)
        return subtitleLabel
    }()
    
    private lazy var ItemSelection: UIButton = {
        let item = UIButton()
        item.setImage(UIImage(named: "select_album_cell_unselected"), for: .normal)
        item.setImage(UIImage(named: "select_album_cell_selected"), for: .selected)
        item.isUserInteractionEnabled = false // Allow touch events to pass through to the cell
        return item
    }()
    
    private let topMaskView: UIView = {
        let topMaskView = UIView()
        topMaskView.backgroundColor = .clear
        return topMaskView
    }()
    
    private let gradientLayer: CAGradientLayer = {
        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = [
            UIColor.colorWith(hexString: "#000000", alpha: 0.3375).cgColor, // 底部透明度 0.3375
            UIColor.colorWith(hexString: "#000000", alpha: 0.0).cgColor      // 顶部透明
        ]
        // 设置渐变方向（从上到下）
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.0) // 顶部中心
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1.0)   // 底部中心
        return gradientLayer
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }
    
    private func setupViews() {
        
        contentView.addSubview(imageView)
        contentView.addSubview(topMaskView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(ItemSelection)
        
        imageView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
            make.height.equalTo(contentView.snp.width)
        }
        
        topMaskView.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
            make.height.equalTo(contentView.snp.height).multipliedBy(1.0 / 3.0) // 高度为父视图的 1/3
        }
        // 给 topMaskView 添加蒙层
        topMaskView.layer.insertSublayer(gradientLayer, at: 0)
        gradientLayer.frame = topMaskView.bounds
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(imageView.snp.bottom).offset(8)
            make.height.equalTo(18)
            make.left.right.equalTo(0)
        }
        
        subtitleLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(0)
            make.left.right.equalTo(0)
            make.height.equalTo(18)
            make.bottom.equalTo(contentView.snp.bottom).offset(-8)
        }
        
        ItemSelection.snp.makeConstraints { make in
            make.top.equalTo(4)
            make.right.equalTo(-4)
            make.size.equalTo(CGSizeMake(22, 22))
        }
        // 完成布局刷新
        contentView.layoutIfNeeded()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = topMaskView.bounds
        gradientLayer.cornerRadius = 12
        gradientLayer.maskedCorners = CACornerMask(rawValue: CACornerMask.layerMinXMinYCorner.rawValue | CACornerMask.layerMaxXMinYCorner.rawValue)
    }
    
    // 配置单元格数据的方法
    func configure(with image: UIImage?, title: String, subtitle: String, selected: Bool) {
        // 如果传入的 image 为 nil，则使用占位图
        let placeholderImage = UIImage(named: "listview_thumbImage_placeholder")
        imageView.image = image ?? placeholderImage
        
        titleLabel.text = title
        subtitleLabel.text = subtitle
        ItemSelection.isSelected = selected
    }
    
    func updateSelectionState(_ isSelected: Bool) {
        ItemSelection.isSelected = isSelected
    }

}
