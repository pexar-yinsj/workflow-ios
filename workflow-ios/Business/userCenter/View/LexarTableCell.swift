//
//  LexarTableCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/25.
//

import UIKit

class LexarTableCell: UITableViewCell {

    lazy var l_titleLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular2)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()

    lazy var l_icon: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "chevron_right_light")
        return img
    }()

    lazy var l_line: UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_divider0)
        return view
    }()

    lazy var versionLabel: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular2)
        label.textColor = getLexarColor(type: .color_text3)
        label.textAlignment = .right
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        self.backgroundColor = .white
        
        contentView.addSubview(l_titleLabel)
        contentView.addSubview(l_icon)
        contentView.addSubview(versionLabel)
        contentView.addSubview(l_line)

        l_titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.bottom.equalTo(0)
        }

        l_icon.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.centerY.equalTo(l_titleLabel.snp.centerY)
        }

        versionLabel.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.centerY.equalTo(l_titleLabel.snp.centerY)
            make.height.equalTo(20)
        }

        l_line.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(0)
            make.height.equalTo(1)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

    // Method to configure the cell for "App Version" style
    func configureForAppVersion(version: String) {
        l_icon.isHidden = true // Hide the chevron icon
        l_line.isHidden = true
        versionLabel.text = version // Set the version text
        selectionStyle = .none // Make it non-selectable
    }
}
