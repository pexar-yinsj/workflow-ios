//
//  LXStorageSummaryView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/2.
//

import UIKit

class LXStorageSummaryView: UIView {

    private let containerView = UIView()
    private let storageLabel = UILabel()  // To display free and total capacity
    private let usedLabel = UILabel()  // To display used capacity
    private let itemCountLabel = UILabel()  // To display the number of items (files)
    private let progressView = UIProgressView(progressViewStyle: .default)  // To show the usage progress bar

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }

    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        // Set container view properties
        containerView.backgroundColor = getLexarColor(type: .color_card0)
        containerView.layer.cornerRadius = 12

        // Add subviews to the containerView
        addSubview(containerView)

        // Configure subviews (labels, progress views)
        storageLabel.text = String(format:  "app_album_used_space_space".lx_localized(),0, 0)
        storageLabel.font = getLexarFont(type: .font_body_semibold2)
        storageLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(storageLabel)

        progressView.progress = 0.0
        progressView.trackTintColor = getLexarColor(type: .color_background1)
        progressView.progressTintColor = getLexarColor(type: .color_text0)
        containerView.addSubview(progressView)

        usedLabel.text = "0 GB used"
        usedLabel.font = getLexarFont(type: .font_body_regular4)
        usedLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(usedLabel)

        itemCountLabel.text = String(format:  "app_album_file_items".lx_localized(), 0)
        itemCountLabel.textAlignment = .right
        itemCountLabel.font = getLexarFont(type: .font_body_regular4)
        itemCountLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(itemCountLabel)
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        containerView.frame = CGRect(x: 24, y: 0, width: bounds.width - 48, height: bounds.height)

        storageLabel.frame = CGRect(x: 12, y: 12, width: containerView.frame.width - 24, height: 20)
        progressView.frame = CGRect(x: 12, y: storageLabel.frame.maxY + 8, width: containerView.frame.width - 24, height: 4)
        usedLabel.frame = CGRect(x: 12, y: progressView.frame.maxY + 8, width: containerView.frame.width / 2 - 12, height: 15)
        itemCountLabel.frame = CGRect(x: containerView.frame.width / 2, y: progressView.frame.maxY + 8, width: containerView.frame.width / 2 - 12, height: 15)
    }

    // New method to refresh the UI with SSD disk info and file count
    public func refreshDiskInfo(ssdUrl: URL) {
        // Fetch disk information
        if let diskInfo = LXExternalSSDMediaAccess.shared.getSSDDiskInfo(from: ssdUrl) {
            let totalGB = formatBytesToGB(diskInfo.total)
            let availableGB = formatBytesToGB(diskInfo.available)
            let usedGB = totalGB - availableGB

            // Update the labels and progress view with SSD info
            storageLabel.text = String(format:  "app_album_used_space_space".lx_localized(),availableGB, totalGB)
            usedLabel.text = "\(usedGB) GB used"
            progressView.progress = Float(usedGB) / Float(totalGB)

            // Fetch file count asynchronously
            LXExternalSSDMediaAccess.shared.getFileCount(from: ssdUrl) { [weak self] count in
                self?.itemCountLabel.text = String(format:  "app_album_file_items".lx_localized(), count)
            }
        } else {
            print("Failed to retrieve SSD disk info.")
        }
    }

    // Helper method to format bytes into GB
    private func formatBytesToGB(_ bytes: Int64) -> Int64 {
        return bytes / (1024 * 1024 * 1024)
    }
}
