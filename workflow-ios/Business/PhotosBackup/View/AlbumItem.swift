//
//  AlbumItem.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit

class AlbumItem: UICollectionViewCell {
    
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
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(ItemSelection)
        
        imageView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
            make.height.equalTo(contentView.snp.width)
        }
        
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
    }
    
    // 配置单元格数据的方法
    func configure(with image: UIImage, title: String, subtitle: String, selected: Bool) {
        imageView.image = image
        titleLabel.text = title
        subtitleLabel.text = subtitle
        ItemSelection.isSelected = selected
    }
    
    func updateSelectionState(_ isSelected: Bool) {
        ItemSelection.isSelected = isSelected
    }

}
