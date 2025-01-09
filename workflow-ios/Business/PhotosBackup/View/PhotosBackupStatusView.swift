//
//  PhotosBackupStatusView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/3.
//

import UIKit
import SnapKit
import Photos

enum BackupStatusSource {
    case backupList
    case photosBackup
}

enum PhotosBackupViewStatus: Equatable {
    case idle
    case backingUp(completed: Int, total: Int, progress: Double, speed: Double, remainingTime: String) // Added remainingTime
    case completed
    case completedWithError(failed: Int, total: Int)
    case noDetectedDrives
    case failed(error: Error?)
    case checking
    case phoneAlbumPermissionDenied
    case pending(remainBackup: Int)

    static func ==(lhs: PhotosBackupViewStatus, rhs: PhotosBackupViewStatus) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle),
             (.completed, .completed),
             (.noDetectedDrives, .noDetectedDrives),
             (.checking, .checking),
             (.phoneAlbumPermissionDenied, .phoneAlbumPermissionDenied):
            return true
            
        case let (.backingUp(lhsCompleted, lhsTotal, lhsProgress, lhsSpeed, lhsRemainingTime),
                         .backingUp(rhsCompleted, rhsTotal, rhsProgress, rhsSpeed, rhsRemainingTime)):
            return lhsCompleted == rhsCompleted && lhsTotal == rhsTotal && lhsProgress == rhsProgress && lhsSpeed == rhsSpeed && lhsRemainingTime == rhsRemainingTime
            
        case let (.completedWithError(lhsFailed, lhsTotal), .completedWithError(rhsFailed, rhsTotal)):
            return lhsFailed == rhsFailed && lhsTotal == rhsTotal
            
        case let (.failed(lhsError), .failed(rhsError)):
            return lhsError?.localizedDescription == rhsError?.localizedDescription
            
        case let (.pending(lhsRemain), .pending(rhsRemain)):
            return lhsRemain == rhsRemain
            
        default:
            return false
        }
    }
}

class PhotosBackupStatusView: UIView {
    
    var statusViewActionClosure: ((PhotosBackupViewStatus) -> Void)?
    // Declare a variable to store the width constraint
    private var progressBarWidthConstraint: Constraint?
    
    private let iconImageView = UIImageView()
    private var customIndicator: UIImageView? // Add custom indicator
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let arrowImageView = UIImageView()
    private let progressBar = UIView() // Add the progress bar
    
    private var lastUpdatedIdentifier: String?
    private var lastUpdateTime: Date = .distantPast
    private let updateInterval: TimeInterval = 1.0
    
    // Store constraints to be able to activate/deactivate them dynamically
    private var titleTopConstraint: Constraint?
    private var titleCenterYConstraint: Constraint?
    
    var pagesSource: BackupStatusSource?
    
    private var totalSize: Int64 = 0
    public func updateTotalSize(_ size: Int64) {
        totalSize = size
    }
    
    // Allow read access to the currentBackupStatus outside the class
    private(set) var currentBackupStatus: PhotosBackupViewStatus = .idle {
        didSet {
            DispatchQueue.main.async {
                self.updateUI()
            }
        }
    }
    
    init(frame: CGRect, source: BackupStatusSource) {
        self.pagesSource = source
        super.init(frame: frame)
        creatSubviews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func creatSubviews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        self.layer.cornerRadius = 12
        self.clipsToBounds = true
        
        titleLabel.font = getLexarFont(type: .font_body_semibold2)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        titleLabel.numberOfLines = 1
        
        descriptionLabel.font = getLexarFont(type: .font_body_regular4)
        descriptionLabel.textColor = getLexarColor(type: .color_text2)
        descriptionLabel.numberOfLines = 1
        
        iconImageView.contentMode = .scaleAspectFill // Make sure the content fits inside the image view
        iconImageView.clipsToBounds = true // Ensure the image doesn't overflow the bounds
        iconImageView.layer.cornerRadius = 6 // Adding corner radius
                
        arrowImageView.contentMode = .center
        arrowImageView.image = UIImage(named: "backup_status_arrow_right")
        
        // Set up progress bar properties
        progressBar.backgroundColor = .red // Set progress bar color to red
        progressBar.layer.cornerRadius = 1.5 // For rounded corners
        progressBar.isHidden = true // Initially hidden
        
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(descriptionLabel)
        addSubview(arrowImageView)
        addSubview(progressBar) // 
        
        // Update iconImageView size to 42x42
        iconImageView.snp.makeConstraints { make in
            make.left.equalTo(16)
            make.centerY.equalTo(self.snp.centerY)
            make.width.height.equalTo(42)
        }
                
        arrowImageView.snp.makeConstraints { make in
            make.right.equalTo(-16)
            make.centerY.equalTo(self.snp.centerY)
            make.width.height.equalTo(24)
        }
        
        titleLabel.snp.makeConstraints { make in
            // Store references to the constraints so they can be updated later
            self.titleTopConstraint = make.top.equalTo(12).priority(.required).constraint
            self.titleCenterYConstraint = make.centerY.equalTo(self.snp.centerY).constraint
            make.left.equalTo(iconImageView.snp.right).offset(12)
            make.right.equalTo(arrowImageView.snp.left).offset(-12)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.left.equalTo(iconImageView.snp.right).offset(12)
            make.top.equalTo(titleLabel.snp.bottom).offset(4)
            make.right.equalTo(arrowImageView.snp.left).offset(-12)
            make.bottom.equalTo(-12)
        }
        
        // Layout for progressBar
        progressBar.snp.makeConstraints { make in
            make.left.equalToSuperview()
            make.bottom.equalToSuperview()
            make.height.equalTo(3) // Set the height to 3
            // Store the width constraint for future updates
            self.progressBarWidthConstraint = make.width.equalToSuperview().multipliedBy(0.01).constraint
        }
        
        // Add tap gesture recognizer to iconImageView
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleStatusViewTap))
        self.addGestureRecognizer(tapGesture)
    }
    
    public func setBackingUpIcon(localIdentifier: String) {
        guard case .backingUp = currentBackupStatus else {
            print("setBackingUpIcon: Current status is not backing up. Skipping update.")
            return
        }
        
        // 使用 shouldUpdate 进行频率控制
        guard shouldUpdate(for: localIdentifier) else { return }
        
        DispatchQueue.global(qos: .utility).async {
            // 再次检查频控，确保异步任务不会频繁触发
            guard self.shouldUpdate(for: localIdentifier) else { return }
            
            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
            guard let asset = fetchResult.firstObject else { return }
            
            LXPhotosAccess.shared.getThumbnailImage(from: asset, targetSize: CGSize(width: 42, height: 42)) { [weak self] image in
                guard let self = self else { return }
                
                DispatchQueue.main.async {
                    self.updateIconImageView(image: image, localIdentifier: localIdentifier)
                }
            }
        }
    }
    
    private func updateIconImageView(image: UIImage?, localIdentifier: String) {
        guard case .backingUp = currentBackupStatus else {
            print("Status changed, skipping icon update.")
            return
        }
        
        UIView.transition(with: self.iconImageView, duration: 0.2, options: .transitionCrossDissolve, animations: {
            self.iconImageView.image = image
        }, completion: nil)
    }
    
    // Helper method to determine if the update should proceed based on the identifier and time interval
    private func shouldUpdate(for localIdentifier: String?) -> Bool {
        guard let localIdentifier = localIdentifier, !localIdentifier.isEmpty else { return false }
        
        let currentTime = Date()
        if localIdentifier != lastUpdatedIdentifier || currentTime.timeIntervalSince(lastUpdateTime) > updateInterval {
            // 在 shouldUpdate 中立即更新状态
            lastUpdatedIdentifier = localIdentifier
            lastUpdateTime = currentTime
            return true
        }
        
        return false
    }
    
    func isTappable() -> Bool {
        switch currentBackupStatus {
        case .pending(let remainBackup):
            return remainBackup > 0  // Only tappable if there are items to back up
        case .backingUp:
            return true  // Tappable while backing up
        default:
            return false  // All other statuses are not tappable
        }
    }
    
    public func configure(with status: PhotosBackupViewStatus) {
        self.currentBackupStatus = status
        // 发一个通知出去，主要让LXPhotoPreviewView同步状态,只在备份首页发出
        if self.pagesSource == .photosBackup {
            NotificationCenter.default.post(name: .backupStatusDidChange, object: nil, userInfo: ["status": status])
        }
    }
    
    private func updateUI() {
        switch currentBackupStatus {
        case .idle:
            titleLabel.text = "Ready to back up"
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            iconImageView.image = UIImage(named: "backup_status_pending")
            progressBar.isHidden = true // Hide progress bar
            
        case .noDetectedDrives:
            titleLabel.text = "app_album_no_backup_drive_detected".lx_localized()
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            iconImageView.image = UIImage(named: "backup_status_noDetectedDrives")
            arrowImageView.isHidden = true
            progressBar.isHidden = true // Hide progress bar
            
        case .checking:
            titleLabel.text = "app_album_new_items_checking".lx_localized()
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            startIndicatorPlaying()
            arrowImageView.isHidden = true
            progressBar.isHidden = true // Hide progress bar
            
        case .pending(let remainBackup):
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            stopIndicatorPlaying()
            progressBar.isHidden = true // Hide progress bar
            
            if remainBackup > 0 {
                titleLabel.text = String(format:  "app_album_items_to_backup".lx_localized(),remainBackup)
                descriptionLabel.isHidden = false
                descriptionLabel.text = "app_album_tap_to_backup_tip".lx_localized()
                iconImageView.image = UIImage(named: "backup_status_pending")
                arrowImageView.isHidden = false
                updateTitleLabelCentering(false)
            } else {
                titleLabel.text = "app_album_no_new_items".lx_localized()
                iconImageView.image = UIImage(named: "backup_status_completed")
                arrowImageView.isHidden = true
                updateTitleLabelCentering(true)
            }
           
        case .backingUp(let completed, let total, let progress, let speed, let remainingTime):
            let itemsLeft = total - completed
//            let estimatedTime = calculateEstimatedTime(totalSize: totalSize, progress: progress, speed: speed)
            let estimatedTime = calculateEstimatedTime(remainingTime: remainingTime, speed: speed)
            
            titleLabel.text = String(format:  "app_album_items_to_backing_up".lx_localized(),itemsLeft)
            descriptionLabel.text = estimatedTime
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            stopIndicatorPlaying()
            iconImageView.isHidden = false
            arrowImageView.isHidden = false
            progressBar.isHidden = false // Show progress bar
            updateProgressBar(progress: progress) // Update progress bar using the new method
            
        case .completed:
            titleLabel.text = "app_album_no_new_items".lx_localized()
            arrowImageView.isHidden = true
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            iconImageView.image = UIImage(named: "backup_status_completed")
            // Update progress bar to full width
            progressBar.isHidden = true
            progressBarWidthConstraint?.update(offset: self.bounds.width) // Full width for completion
            
        case .completedWithError(let failed, let total):
            // TODO:Comic 这种状态不展示，使用completed状态 这里调试使用
            titleLabel.text = "\(failed) of \(total) items failed to backup"
            descriptionLabel.text = "\(total - failed) items successfully backed up"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            stopIndicatorPlaying()
            iconImageView.image = UIImage(named: "backup_status_completed")
            arrowImageView.isHidden = true
            // Update progress bar to full width
            progressBar.isHidden = true
            progressBarWidthConstraint?.update(offset: self.bounds.width) // Full width for completion
            
        case .failed(let error):
            titleLabel.text = "Backup failed"
            descriptionLabel.text = error?.localizedDescription ?? "An error occurred"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            arrowImageView.isHidden = true
            stopIndicatorPlaying()
            iconImageView.image = UIImage(named: "backup_status_pending")
            progressBar.isHidden = true // Hide progress bar on failure
            
        case .phoneAlbumPermissionDenied:
            titleLabel.text = "Permission needed"
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            iconImageView.image = UIImage(named: "backup_status_noDetectedDrives")
            arrowImageView.isHidden = true
            progressBar.isHidden = true
        }
    }
    
    // Handle icon tap event
    @objc private func handleStatusViewTap() {
        if isTappable() {
            statusViewActionClosure?(currentBackupStatus)
        }
    }
    
    // 启动未备份扫描的动画
    func startIndicatorPlaying() {
        iconImageView.isHidden = true
        if let _ = customIndicator {
            print("[loading动画] startLoadingAnimation --已经执行动画")
        } else {
            var images = [UIImage]()
            for i in 1...30 {
                let imageName = "animation_loading_\(i)"
                if let img = UIImage(named: imageName) {
                    images.append(img)
                }
            }
            
            customIndicator = UIImageView()
            customIndicator?.translatesAutoresizingMaskIntoConstraints = false
            addSubview(customIndicator!)
            customIndicator?.animationImages = images
            customIndicator?.animationDuration = 1.0
            customIndicator?.animationRepeatCount = 0
            
            customIndicator?.snp.makeConstraints { make in
                make.left.equalTo(16)
                make.centerY.equalTo(self.snp.centerY)
                make.width.height.equalTo(42) // Match size with iconImageView
            }
            customIndicator?.startAnimating()
        }
    }
    
    // 停止未备份扫描的动画
    func stopIndicatorPlaying() {
        iconImageView.isHidden = false
        customIndicator?.stopAnimating()
        customIndicator?.removeFromSuperview()
        customIndicator = nil
    }
    
//    private func calculateEstimatedTime(totalSize: Int64, progress: Double, speed: Double) -> String {
//        guard totalSize > 0 else {
//            return "Calculating"
//        }
//        
//        guard speed > 0 else {
//            return "Calculating"
//        }
//        
//        let remainingSize = Double(totalSize) * (1.0 - progress)
//        let remainingTime = remainingSize / speed
//        
//        let hours = Int(remainingTime) / 3600
//        let minutes = (Int(remainingTime) % 3600) / 60
//        let seconds = Int(remainingTime) % 60
//        
//        var timeComponents: [String] = []
//        if hours > 0 {
//            timeComponents.append("\(hours) hr")
//        }
//        if minutes > 0 || hours > 0 {
//            timeComponents.append("\(minutes) min")
//        }
//        timeComponents.append("\(seconds) sec")
//        
//        let estimatedTimeString = timeComponents.joined(separator: " ")
//        
//        // Format the final result with speed in MB/s
//        return String(format: "About %@ (%.0f MB/s)", estimatedTimeString, speed / (1024 * 1024))
//    }
    
//    private func calculateEstimatedTime(totalSize: Int64, progress: Double, speed: Double, remainingTime: String) -> String {
//        var estimatedTimeString = "Calculating"
//        var speedString = "Calculating"
//        
//        // 如果 speed > 0，计算速度相关的部分
//        if speed > 0 {
//            speedString = String(format: "%.0f MB/s", speed / (1024 * 1024))
//        }
//        
//        // 如果 totalSize > 0，计算剩余时间
//        if totalSize > 0 {
//            let remainingSize = Double(totalSize) * (1.0 - progress)
//            let remainingTime = remainingSize / speed
//            
//            let hours = Int(remainingTime) / 3600
//            let minutes = (Int(remainingTime) % 3600) / 60
//            let seconds = Int(remainingTime) % 60
//            
//            var timeComponents: [String] = []
//            if hours > 0 {
//                timeComponents.append("\(hours) hr")
//            }
//            if minutes > 0 || hours > 0 {
//                timeComponents.append("\(minutes) min")
//            }
//            timeComponents.append("\(seconds) sec")
//            
//            estimatedTimeString = timeComponents.joined(separator: " ")
//        }
//        
//        // 最终返回格式化后的字符串
//        return String(format: "About %@ (%@)", estimatedTimeString, speedString)
//    }
    
    private func calculateEstimatedTime(remainingTime: String, speed: Double) -> String {
        var estimatedTimeString = remainingTime
        var speedString = "Calculating"
        
        // 如果 speed > 0，计算速度相关的部分
        if speed > 0 {
            speedString = String(format: "%.0f MB/s", speed / (1024 * 1024))
        }
        
        // 最终返回格式化后的字符串
        return String(format:  "app_album_copy_speed_about".lx_localized(), estimatedTimeString, speedString)
    }
    
    // Helper method to center title when description is hidden
    private func updateTitleLabelCentering(_ center: Bool) {
        if center {
            titleTopConstraint?.deactivate()
            titleCenterYConstraint?.activate()
        } else {
            titleCenterYConstraint?.deactivate()
            titleTopConstraint?.activate()
        }
    }
    
    // Method to update the progress bar width dynamically
    private func updateProgressBar(progress: Double) {
        guard progress >= 0 && progress <= 1 else { return }
        // Update the stored width constraint with the new value
        progressBarWidthConstraint?.update(offset: progress * self.bounds.width)
    }
}
