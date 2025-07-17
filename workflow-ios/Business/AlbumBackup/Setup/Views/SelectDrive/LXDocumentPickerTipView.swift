//
//  LXDocumentPickerTipView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 6/25/25.
//

import Foundation
import UIKit

public let kDocumentPickerTipTag = 9999

class LXDocumentPickerTipView: UIView {

    private let titleLabel = UILabel()
    private let contentLabel = UILabel()
    private let closeButton = UIButton(type: .custom)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    private func setupView() {
        self.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        self.layer.cornerRadius = 12
        self.clipsToBounds = true

        // Title
        titleLabel.text = "app_album_select_drives_guide_tipView_title".lx_localized()
        titleLabel.textColor = UIColor.colorWith(hexString: "#ADADAD")
        titleLabel.font = UIFont.systemFont(ofSize: 13)

        // Content
//        contentLabel.text = "app_album_select_drives_guide_tipView_detail".lx_localized()
//        contentLabel.textColor = .white
//        contentLabel.font = .systemFont(ofSize: 13, weight: .regular)
//        contentLabel.numberOfLines = 0
        
        let text = "app_album_select_drives_guide_tipView_detail".lx_localized()
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 3  // 👈 你可以调这个值，比如 4~6 更明显

        let attributedString = NSAttributedString(
            string: text,
            attributes: [
                .font: UIFont.systemFont(ofSize: 13, weight: .regular),
                .foregroundColor: UIColor.white,
                .paragraphStyle: paragraphStyle
            ]
        )
        contentLabel.numberOfLines = 0
        contentLabel.lineBreakMode = .byWordWrapping
        contentLabel.attributedText = attributedString

        // Close button
        closeButton.setImage(UIImage(named: "tip_on_documentpicker_close"), for: .normal)
        closeButton.tintColor = .white
        closeButton.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        self.addSubview(titleLabel)
        self.addSubview(contentLabel)
        self.addSubview(closeButton)

        // Layout
        titleLabel.snp.makeConstraints { make in
            make.top.left.equalToSuperview().inset(12)
            make.right.equalTo(closeButton.snp.left).offset(-8)
            make.height.equalTo(18)
        }

        closeButton.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(12)
            make.right.equalToSuperview().inset(12)
            make.width.height.equalTo(18)
        }

        contentLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.left.right.bottom.equalToSuperview().inset(12)
            make.height.equalTo(54) // 固定高度
        }

        // 设置最大宽度不超过屏幕 - 40（例如边距为 20）
        self.snp.makeConstraints { make in
            make.width.lessThanOrEqualTo(UIScreen.main.bounds.width - 40)
        }
    }

    @objc private func closeTapped() {
        self.removeFromSuperview()
    }
}
