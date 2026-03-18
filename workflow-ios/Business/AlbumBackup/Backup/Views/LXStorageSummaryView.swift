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
    private var loadingImgView: UIImageView?

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }

    deinit {
        NotificationCenter.default.removeObserver(self, name: .currentBackupStatusChanged, object: nil)
    }
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        // Set container view properties
        containerView.backgroundColor = getLexarColor(type: .color_card0)
        containerView.layer.cornerRadius = 12
        // Add subviews to the containerView
        addSubview(containerView)
        containerView.snp.makeConstraints { make in
            make.left.right.equalToSuperview().inset(24)
            make.top.equalToSuperview().offset(0)
            make.height.equalToSuperview()
        }

        // Configure subviews (labels, progress views)
        storageLabel.text = String(format:  "app_album_used_space_space".lx_localized(),"0", "0")
        storageLabel.font = getLexarFont(type: .font_body_semibold2)
        storageLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(storageLabel)
        storageLabel.snp.makeConstraints { make in
            make.left.right.equalToSuperview().inset(12)
            make.top.equalToSuperview().offset(12)
            make.height.equalTo(20)
        }

        progressView.progress = 0.0
        progressView.trackTintColor = getLexarColor(type: .color_background1)
        progressView.progressTintColor = getLexarColor(type: .color_text0)
        containerView.addSubview(progressView)
        progressView.snp.makeConstraints { make in
            make.left.right.equalToSuperview().inset(12)
            make.top.equalTo(storageLabel.snp.bottom).offset(8)
            make.height.equalTo(4)
        }

        usedLabel.text = String(format:"app_filemanager_used_tip".lx_localized(), "0 GB")
        usedLabel.font = getLexarFont(type: .font_body_regular4)
        usedLabel.textColor = getLexarColor(type: .color_text0)
        containerView.addSubview(usedLabel)
        usedLabel.snp.makeConstraints { make in
            make.left.equalToSuperview().inset(12)
            make.top.equalTo(progressView.snp.bottom).offset(8)
            make.height.equalTo(15)
            make.width.equalTo(150)
        }

        itemCountLabel.text = String(format:  "app_album_file_items".lx_localized(), "0")
        itemCountLabel.textAlignment = .right
        itemCountLabel.font = getLexarFont(type: .font_body_regular4)
        itemCountLabel.textColor = getLexarColor(type: .color_text0)
        itemCountLabel.sizeToFit()
        containerView.addSubview(itemCountLabel)
        itemCountLabel.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(12)
            make.top.equalTo(progressView.snp.bottom).offset(8)
            make.height.equalTo(15)
        }
        
        NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentBackupStatusChanged(_:)), name: .currentBackupStatusChanged, object: nil)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
    }

    // New method to refresh the UI with SSD disk info and file count
    public func refreshDiskInfo(ssdUrl: URL) {
        // Fetch disk information
        if let diskInfo = LXExternalSSDMediaAccess.shared.getSSDDiskInfo(from: ssdUrl) {
            let totalSizeStr = String.formatDiskSizeToStringDecimal(diskInfo.total)
            let availableSizeStr = String.formatDiskSizeToStringDecimal(diskInfo.available)
            let usedSize = diskInfo.total - diskInfo.available

            runOnMainThread { [self] in
                self.storageLabel.text = String(format:  "app_album_used_space_space".lx_localized(),availableSizeStr, totalSizeStr)
                self.usedLabel.text = String(format:"app_filemanager_used_tip".lx_localized(), "\(String.formatDiskSizeToStringDecimal(usedSize))")
                self.progressView.progress = Float(usedSize) / Float(diskInfo.total)
            }

//            // Fetch file count asynchronously
//            LXExternalSSDMediaAccess.shared.getFileCount(from: ssdUrl) { [weak self] count in
//                self?.itemCountLabel.text = String(format:  "app_album_file_items".lx_localized(), count)
//                self?.itemCountLabel.sizeToFit()
//                
//                if let _ = self?.loadingImgView {
//                    self?.loadingImgView!.snp.makeConstraints { make in
//                        make.right.equalTo((self?.itemCountLabel.snp.left)!).offset(-4)
//                        make.top.equalTo((self?.itemCountLabel.snp.top)!).offset(0)
//                        make.height.width.equalTo(15)
//                    }
//                }
//            }
        } else {
            print("Failed to retrieve SSD disk info.")
        }
    }
    
    // 更新 item 的数量
    public func refreshItemCount(itemCount: Int?) {
        guard let count = itemCount else {
            return
        }
        
        runOnMainThread { [self] in
            self.itemCountLabel.text = String(format:  "app_album_file_items".lx_localized(), String.formatNumberWithCommas(count))
            self.itemCountLabel.sizeToFit()
            
            if let _ = self.loadingImgView {
                self.loadingImgView!.snp.makeConstraints { make in
                    make.right.equalTo((self.itemCountLabel.snp.left)).offset(-4)
                    make.top.equalTo((self.itemCountLabel.snp.top)).offset(0)
                    make.height.width.equalTo(15)
                }
            }
        }
    }
    
    // 启动loading动画
    private func startLoadingAnimation() {
        if let _ = loadingImgView {
            print(message: "[loading动画] startLoadingAnimation --已经执行动画")
        } else {
            var images = [UIImage]()
            
            // 使用for循环生成图片名称
            for i in 1...30 {
                let imageName = "animation_loading_\(i)"
                if let img = UIImage(named: imageName) {
                    images.append(img)
                }
            }
            
            // 设置加载动画的imageView
            loadingImgView = UIImageView(frame: CGRect(x: (itemCountLabel.frame.minX - 19), y: itemCountLabel.frame.minY, width: 15, height: 15))
            containerView.addSubview(loadingImgView!)
            loadingImgView!.snp.makeConstraints { make in
                make.right.equalTo(itemCountLabel.snp.left).offset(-4)
                make.top.equalTo(itemCountLabel.snp.top).offset(0)
                make.height.width.equalTo(15)
            }
            
            // 设置动画图片数组和属性
            loadingImgView?.animationImages = images
            loadingImgView?.animationDuration = 0.3 // 动画循环的持续时间
            loadingImgView?.animationRepeatCount = 0 // 无限循环
            loadingImgView?.startAnimating()
        }
    }
    
    // 停止loading动画，并移除ImgView
    private func stopLoadingAnimation() {
        if let _ = loadingImgView {
            print(message: "[loading动画] stopLoadingAnimation")
        }
        loadingImgView?.stopAnimating()
        loadingImgView?.removeFromSuperview()
        loadingImgView = nil
    }
    
    // 备份状态变化
    @objc private func handleCurrentBackupStatusChanged(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let newStatus = userInfo["newStatus"] as? BackupStatus else {
            print("[handleCurrentBackupStatusChanged] No valid status found in notification.")
            stopLoadingAnimation()
            return
        }
        
        // 根据不同状态处理逻辑
        if [.backuping, .checking].contains(newStatus) {
            startLoadingAnimation()
        } else {
            stopLoadingAnimation()
        }
    }
}
