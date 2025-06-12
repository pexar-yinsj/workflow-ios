//
//  LXClipNFCCardCell.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/5.
//

import UIKit

class LXClipNFCCardCell: UITableViewCell {

    static let k_identifier = "k_LXClipNFCCardCell"
    
    private lazy var backgroundContainerView = {
        let view = UIView()
        view.layer.cornerRadius = 24
        view.layer.masksToBounds = false
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    // 设置渐变色
    private lazy var gradientLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [
            UIColor(red: 0xA6/255.0, green: 0xA9/255.0, blue: 0xA7/255.0, alpha: 0.8).cgColor,
            UIColor(red: 0x9A/255.0, green: 0x9E/255.0, blue: 0x9A/255.0, alpha: 1.0).cgColor
        ]
        layer.startPoint = CGPoint(x: 0, y: 0)
        layer.endPoint = CGPoint(x: 1, y: 1)
        return layer
    }()
    
    private lazy var lexarIcon: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "nfc_lexar_logo")
        return img
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_card0)
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var cardImage: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "nfc_card")
        return img
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        // 强制布局，确保所有 AutoLayout 已应用
        backgroundContainerView.layoutIfNeeded()
        gradientLayer.frame = backgroundContainerView.bounds
        gradientLayer.cornerRadius = backgroundContainerView.layer.cornerRadius
    }
    
    private func setupViews() {
        self.selectionStyle = .none
        self.backgroundColor = getLexarColor(type: .color_background0)
        contentView.addSubview(backgroundContainerView)
        
        backgroundContainerView.addSubview(lexarIcon)
        backgroundContainerView.addSubview(titleLabel)
        backgroundContainerView.addSubview(cardImage)
        
        backgroundContainerView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(32)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        lexarIcon.snp.makeConstraints { make in
            make.top.left.equalToSuperview().offset(24)
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(lexarIcon.snp.bottom).offset(8)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        cardImage.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.centerX.equalToSuperview()
        }
        
        backgroundContainerView.snp.makeConstraints { make in
            make.bottom.equalTo(cardImage.snp.bottom).offset(24)
        }
        
        contentView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.bottom.equalTo(backgroundContainerView.snp.bottom).offset(0)
        }
        
        // 添加阴影
        backgroundContainerView.layer.shadowColor = UIColor.black.cgColor
        backgroundContainerView.layer.shadowOpacity = 0.05
        backgroundContainerView.layer.shadowOffset = CGSize(width: 4, height: 4)
        backgroundContainerView.layer.shadowRadius = 10
        // 添加渐变图层
        backgroundContainerView.layer.insertSublayer(gradientLayer, at: 0)
        
        self.layoutIfNeeded()
    }
    
    func configureCellWithModel(cellModel: LXNFCCardModel?) {
        guard let model = cellModel else {
            return
        }
        titleLabel.text = model.card_name
    }
}
