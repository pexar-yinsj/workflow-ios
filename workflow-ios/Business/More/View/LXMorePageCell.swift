//
//  LXMorePageCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/25.
//

import UIKit

class LXMorePageCell: UITableViewCell {

    // 圆角容器
    private let roundedContainerView = UIView()

    // 主标题
    lazy var l_titleLabel: UILabel = {
        let label = UILabel()
        label.isHidden = true
        label.font = getLexarFont(type: .font_body_regular2)
        label.textColor = getLexarColor(type: .color_text0)
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        return label
    }()

    // 右侧箭头或图标
    lazy var l_icon: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "chevron_right_light")
        img.isHidden = true
        return img
    }()

    // 右侧文字信息（版本号等）
    lazy var r_infoLabel: UILabel = {
        let label = UILabel()
        label.isHidden = true
        label.font = getLexarFont(type: .font_body_regular2)
        label.textColor = getLexarColor(type: .color_text3)
        label.textAlignment = .right
        return label
    }()

    // 底部分隔线
    lazy var l_line: UIView = {
        let view = UIView()
        view.isHidden = true
        view.backgroundColor = getLexarColor(type: .color_divider0)
        return view
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        // 添加圆角容器
        contentView.addSubview(roundedContainerView)
        roundedContainerView.backgroundColor = .white
        roundedContainerView.layer.cornerRadius = 0 // 默认无圆角
        roundedContainerView.layer.masksToBounds = true

        roundedContainerView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            make.height.greaterThanOrEqualTo(52) // 💡加上这句
        }

        // 添加子视图
        roundedContainerView.addSubview(l_titleLabel)
        roundedContainerView.addSubview(l_icon)
        roundedContainerView.addSubview(r_infoLabel)
//        roundedContainerView.addSubview(l_line)
        contentView.addSubview(l_line)

        l_titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.equalTo(12)
            make.bottom.equalTo(-12)
            make.right.lessThanOrEqualTo(l_icon.snp.left).offset(-5)
        }

        l_icon.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(20)
        }

        r_infoLabel.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.centerY.equalTo(l_titleLabel.snp.centerY)
            make.height.equalTo(20)
        }

        l_line.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalToSuperview()
            make.bottom.equalToSuperview()
            make.height.equalTo(1)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 配置数据模型
    func configureCellWithModel(cellModel: LXBaseModel?, isShowLine: Bool = true) {
        guard let model = cellModel else { return }

        switch model {
        case let socialMediaModel as LXSocialMediaModel:
            l_line.isHidden = !isShowLine
            l_titleLabel.isHidden = socialMediaModel.name.isEmpty
            l_titleLabel.text = socialMediaModel.name
            l_icon.isHidden = false
            l_icon.image = UIImage(named: "media_link")
            r_infoLabel.isHidden = true

        case let aboutItemModel as LXAboutItemModel:
            l_line.isHidden = !isShowLine
            l_titleLabel.isHidden = aboutItemModel.name.isEmpty
            l_titleLabel.text = aboutItemModel.name
            l_icon.isHidden = !aboutItemModel.info.isEmpty
            l_icon.image = UIImage(named: "chevron_right_light")
            r_infoLabel.isHidden = aboutItemModel.info.isEmpty
            r_infoLabel.text = aboutItemModel.info

        default:
            print("Do Nothing!!!!!")
        }
    }

    /// 圆角样式处理（在 cellForRow 中调用）
    func applyCorner(by rowIndex: Int, count rowCount: Int, cornerRadius: CGFloat = 10) {
        var corners: CACornerMask = []

        if rowCount == 1 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner,
                       .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        } else if rowIndex == 0 {
            corners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        } else if rowIndex == rowCount - 1 {
            corners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        }

        roundedContainerView.layer.cornerRadius = corners.isEmpty ? 0 : cornerRadius
        roundedContainerView.layer.maskedCorners = corners
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        l_titleLabel.text = nil
        r_infoLabel.text = nil
        l_icon.image = nil
        l_line.isHidden = true
    }
}
