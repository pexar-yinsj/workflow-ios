//
//  LXStorageSummaryView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/2.
//

import Foundation

class LXStorageSummaryView: UIView {

    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let storageLabel = UILabel()
    private let usedLabel = UILabel()
    private let itemCountLabel = UILabel()
    private let progressView = UIProgressView(progressViewStyle: .default)

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }

    private func createSubViews() {
        // Set container view properties
        containerView.backgroundColor = getLexarColor(type: .color_card0)
        containerView.layer.cornerRadius = 12
        
        // Add subviews to the containerView
        addSubview(containerView)
        
        // Configure subviews (labels, progress views)
        titleLabel.text = "Storage"
        titleLabel.font = getLexarFont(type: .font_body_regular4)
        titleLabel.textColor = getLexarColor(type: .color_text1)
        containerView.addSubview(titleLabel)
        
        storageLabel.text = "500 GB free of 1TB"
        storageLabel.font = getLexarFont(type: .font_body_semibold2)
        storageLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(storageLabel)
        
        progressView.progress = 0.5
        progressView.trackTintColor = getLexarColor(type: .color_background1)
        progressView.progressTintColor = getLexarColor(type: .color_text0)
        containerView.addSubview(progressView)
        
        usedLabel.text = "500 GB used"
        usedLabel.font = getLexarFont(type: .font_body_semibold2)
        usedLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(usedLabel)
        
        itemCountLabel.text = "12,386 items"
        itemCountLabel.textAlignment = .right
        itemCountLabel.font = getLexarFont(type: .font_body_regular4)
        itemCountLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(itemCountLabel)
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        // Use bounds instead of hardcoded widths, layout based on the actual view size
        containerView.frame = self.bounds

        titleLabel.frame = CGRect(x: 12, y: 12, width: containerView.frame.width - 24, height: 15)
        storageLabel.frame = CGRect(x: 12, y: titleLabel.frame.maxY + 8, width: containerView.frame.width - 24, height: 20)
        progressView.frame = CGRect(x: 12, y: storageLabel.frame.maxY + 4, width: containerView.frame.width - 24, height: 4)
        usedLabel.frame = CGRect(x: 12, y: progressView.frame.maxY + 8, width: containerView.frame.width / 2 - 12, height: 15)
        itemCountLabel.frame = CGRect(x: containerView.frame.width / 2, y: progressView.frame.maxY + 8, width: containerView.frame.width / 2 - 12, height: 15)
    }

    public func configDiskInfo() {
        // Configuration logic for disk info, if needed
    }
}
