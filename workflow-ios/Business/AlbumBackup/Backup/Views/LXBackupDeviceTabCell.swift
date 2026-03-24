//
//  LXBackupDeviceTabCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 3/24/26.
//

import UIKit
import SnapKit

final class LXBackupDeviceTabCell: UICollectionViewCell {
    static let reuseID = "LXBackupDeviceTabCell"

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        label.textAlignment = .center
        label.lineBreakMode = .byTruncatingTail
        return label
    }()

    override var isSelected: Bool {
        didSet {
            updateStyle(isSelected: isSelected)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)

        contentView.addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(18)
            make.right.equalTo(-18)
            make.centerY.equalToSuperview()
        }

        contentView.layer.cornerRadius = 18
        contentView.layer.masksToBounds = true
        updateStyle(isSelected: false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with record: LXPhoneRecord, isSelected: Bool) {
        titleLabel.text = record.displayTitle
        updateStyle(isSelected: isSelected)
    }

    private func updateStyle(isSelected: Bool) {
        contentView.layer.cornerRadius = 12
        contentView.layer.masksToBounds = false

        if isSelected {
            contentView.backgroundColor = UIColor.white

            contentView.layer.shadowColor = UIColor.black.cgColor
            contentView.layer.shadowOpacity = 0.06
            contentView.layer.shadowOffset = CGSize(width: 0, height: 2)
            contentView.layer.shadowRadius = 6

            titleLabel.textColor = getLexarColor(type: .color_text1)
        } else {
            contentView.backgroundColor = getLexarColor(type: .color_background1)

            contentView.layer.shadowOpacity = 0

            titleLabel.textColor = getLexarColor(type: .color_text2)
        }
    }
}
