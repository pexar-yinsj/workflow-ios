//
//  LXMorePageCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/25.
//

import UIKit

class LXMorePageCell: UITableViewCell {

    lazy var l_titleLabel: UILabel = {
        let label = UILabel()
        label.isHidden = true
        label.font = getLexarFont(type: .font_body_regular2)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()

    lazy var l_icon: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "chevron_right_light")
        img.isHidden = true
        return img
    }()

    lazy var l_line: UIView = {
        let view = UIView()
        view.isHidden = true
        view.backgroundColor = getLexarColor(type: .color_divider0)
        return view
    }()

    lazy var r_infoLabel: UILabel = {
        let label = UILabel()
        label.isHidden = true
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
        contentView.addSubview(r_infoLabel)
        contentView.addSubview(l_line)

        l_titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.bottom.equalTo(0)
        }

        l_icon.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.centerY.equalTo(l_titleLabel.snp.centerY)
        }

        r_infoLabel.snp.makeConstraints { make in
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
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
    func configureCellWithModel(cellModel: LXBaseModel?, isShowLine: Bool = true) {
        guard let model = cellModel else {
            return
        }
        
        switch model {
        case let socialMediaModel as LXSocialMediaModel:
            // 展示社交媒体的 cell
            l_line.isHidden = isShowLine
            l_titleLabel.isHidden = socialMediaModel.name.isEmpty
            l_titleLabel.text = socialMediaModel.name
            l_icon.isHidden = false
            l_icon.image = UIImage(named: "media_link")
            r_infoLabel.isHidden = true
        case let aboutItemModel as LXAboutItemModel:
            // 展示社 about 相关 cell
            l_line.isHidden = isShowLine
            l_titleLabel.isHidden = aboutItemModel.name.isEmpty
            l_titleLabel.text = aboutItemModel.name
            l_icon.isHidden = !aboutItemModel.info.isEmpty
            l_icon.image = UIImage(named: "chevron_right_light")
            r_infoLabel.isHidden = aboutItemModel.info.isEmpty
            r_infoLabel.text = aboutItemModel.info
        default:
            print("Do Nothing!!!!!")
        }
        selectionStyle = .none
    }
}
