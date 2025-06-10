//
//  LXNFCSettingViewCell.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/5.
//

import UIKit

class LXNFCSettingViewCell: UITableViewCell {

    static let identifier = "k_LXNFCSettingViewCell"
    
    private lazy var nameLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular2)
        label.textColor = getLexarColor(type: .color_text1)
        label.numberOfLines = 0
        label.textAlignment = .left
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var arrowImage: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "nfc_arrow")
        return img
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
        
    private func setupViews() {
        self.selectionStyle = .none
        self.backgroundColor = getLexarColor(type: .color_background0)
        contentView.addSubview(nameLabel)
        contentView.addSubview(arrowImage)
        
        nameLabel.snp.makeConstraints { make in
            make.top.equalTo(8)
            make.bottom.equalTo(-8)
            make.left.equalTo(24)
            make.right.equalTo(-24 - 20 - 16)
        }
        
        arrowImage.snp.makeConstraints { make in
            make.right.equalToSuperview().offset(-24)
            make.width.height.equalTo(20)
            make.centerY.equalToSuperview()
        }
    }
    
    func configureCellWithModel(cellModel: LXNFCCardModel?) {
        guard let model = cellModel else {
            return
        }
        nameLabel.text = model.card_name
    }
}
