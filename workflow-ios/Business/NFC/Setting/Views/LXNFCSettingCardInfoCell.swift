//
//  LXNFCSettingCardInfoCell.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/8.
//

import UIKit

class LXNFCSettingCardInfoCell: UITableViewCell {

    static let identifier = "k_LXNFCSettingCardInfoCell"
    
    // MARK: - UI Elements
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textAlignment = .left
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var desLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text3)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.textAlignment = .right
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var arrowImage: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "nfc_arrow")
        return img
    }()
    
    private lazy var lineView: UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type:.color_boarder0)
        return view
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
    func configureCell(title: String, des: String) {
        titleLabel.text = title
        desLabel.text = des
        updateConstraints(isDesHide: (des.isEmpty || des == ""))
    }
    
    // MARK: - Private Methods
    
    private func setupViews() {
        contentView.addSubview(titleLabel)
        contentView.addSubview(desLabel)
        contentView.addSubview(arrowImage)
        contentView.addSubview(lineView)
    }
    
    private func updateConstraints (isDesHide: Bool = false) {
        desLabel.isHidden = isDesHide
        if isDesHide {
            titleLabel.snp.remakeConstraints { make in
                make.top.left.equalTo(24)
                make.right.equalTo(arrowImage.snp.left).offset(-4)
            }
        } else {
            desLabel.snp.remakeConstraints { make in
                make.top.equalTo(24)
                make.right.equalTo(-24 - 20 - 4)
                make.width.lessThanOrEqualTo(162)
            }
            titleLabel.snp.remakeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(desLabel.snp.left).offset(-16)
                make.centerY.equalToSuperview()
            }
        }
        
        arrowImage.snp.remakeConstraints { make in
            make.right.equalTo(-24)
            make.width.height.equalTo(20)
            make.centerY.equalToSuperview()
        }
        
        lineView.snp.remakeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-1)
            make.height.equalTo(1)
        }
        
        contentView.snp.remakeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.bottom.equalTo(isDesHide ? titleLabel.snp.bottom : desLabel.snp.bottom).offset(24)
        }
    }
}
