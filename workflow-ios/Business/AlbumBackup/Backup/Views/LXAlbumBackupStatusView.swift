//
//  LXAlbumBackupStatusView.swift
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
    case backingUp(completed: Int, total: Int, progress: Double, speed: Double, remainingTime: String)
    case restoring(completed: Int, total: Int, progress: Double, speed: Double, remainingTime: String)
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
            return lhsCompleted == rhsCompleted
                && lhsTotal == rhsTotal
                && lhsProgress == rhsProgress
                && lhsSpeed == rhsSpeed
                && lhsRemainingTime == rhsRemainingTime

        case let (.restoring(lhsCompleted, lhsTotal, lhsProgress, lhsSpeed, lhsRemainingTime),
                  .restoring(rhsCompleted, rhsTotal, rhsProgress, rhsSpeed, rhsRemainingTime)):
            return lhsCompleted == rhsCompleted
                && lhsTotal == rhsTotal
                && lhsProgress == rhsProgress
                && lhsSpeed == rhsSpeed
                && lhsRemainingTime == rhsRemainingTime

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

class LXAlbumBackupStatusView: UIView ,UIGestureRecognizerDelegate{
    
    var statusViewActionClosure: ((PhotosBackupViewStatus) -> Void)?
    var iconActionClosure: (() -> Void)?
    var stopRestoreClosure: (() -> Void)?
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
    private var titleBottomConstraint: Constraint?
    private var titleRightNoArrowConstraint: Constraint?
    private var titleRightWithArrowConstraint: Constraint?
    
    private var titleLeftNoIconConstraint: Constraint?
    private var titleLeftWithIconConstraint: Constraint?
    

    
    private weak var displayLink: CADisplayLink?
    private var isBreathingAnimationActive = false
    private var currentOpacity: Float = 1.0
    
    var pagesSource: BackupStatusSource?
    
    private var totalSize: Int64 = 0
    // 添加 getTotalSize 方法
    public func getTotalSize() -> Int64 {
        return totalSize
    }
    public func updateTotalSize(_ size: Int64) {
        totalSize = size
    }
    
    // Allow read access to the currentBackupStatus outside the class
//    private(set) var currentBackupStatus: PhotosBackupViewStatus = .idle {
//        didSet {
//            let wasBackingUpBefore = {
//                if case .backingUp = oldValue {
//                    return true
//                } else {
//                    return false
//                }
//            }()
//            let isBackingUpNow = {
//                if case .backingUp = currentBackupStatus {
//                    return true
//                } else {
//                    return false
//                }
//            }()
//            
//            let switchedToBackingUp = !wasBackingUpBefore && isBackingUpNow
//
//            DispatchQueue.main.async {
//                self.updateUI(switchedToBackingUp: switchedToBackingUp)
//            }
//        }
//    }
    
    private(set) var currentBackupStatus: PhotosBackupViewStatus = .idle {
        didSet {
            let wasProcessingBefore = isProcessingStatus(oldValue)
            let isProcessingNow = isProcessingStatus(currentBackupStatus)
            let switchedToProcessing = !wasProcessingBefore && isProcessingNow
            
            DispatchQueue.main.async {
                self.updateUI(switchedToProcessing: switchedToProcessing)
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
    
    // 清理动画
    deinit {
        logInfo("LXAlbumBackupStatusView--deinit")
        iconImageView.gestureRecognizers?.forEach { iconImageView.removeGestureRecognizer($0) }
        
        customIndicator?.stopAnimating()
        customIndicator?.removeFromSuperview()
        customIndicator = nil // 确保实例被释放
        
        // 确保在销毁时停止 CADisplayLink
        displayLink?.invalidate()
        displayLink = nil
    }
    
    private func creatSubviews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        self.layer.cornerRadius = 12
        self.clipsToBounds = true
        
        titleLabel.font = getLexarFont(type: .font_body_semibold2)
        titleLabel.textColor = getLexarColor(type: .color_text0)
//        titleLabel.numberOfLines = 1
        
        descriptionLabel.font = getLexarFont(type: .font_body_regular4)
        descriptionLabel.textColor = getLexarColor(type: .color_text2)
        descriptionLabel.isHidden = (self.pagesSource == .backupList)
//        descriptionLabel.numberOfLines = 1
        
        iconImageView.contentMode = .scaleAspectFill // Make sure the content fits inside the image view
        iconImageView.clipsToBounds = true // Ensure the image doesn't overflow the bounds
        iconImageView.layer.cornerRadius = 6 // Adding corner radius
        iconImageView.isHidden = (self.pagesSource == .backupList)
                
        arrowImageView.contentMode = .center
        arrowImageView.image = UIImage(named: "backup_status_arrow_right")
        
        // Set up progress bar properties
        progressBar.backgroundColor = .red // Set progress bar color to red
        progressBar.layer.cornerRadius = 1.5 // For rounded corners
        progressBar.isHidden = true // Initially hidden
        
        addSubview(titleLabel)
        addSubview(descriptionLabel)
        addSubview(arrowImageView)
        addSubview(progressBar) // 
        addSubview(iconImageView)
                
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
            self.titleBottomConstraint = make.bottom.equalTo(-12).priority(.required).constraint //make.centerY.equalTo(self.snp.centerY).constraint
            self.titleRightNoArrowConstraint = make.right.equalTo(self.snp.right).offset(-12).constraint
            self.titleRightWithArrowConstraint = make.right.equalTo(arrowImageView.snp.left).offset(-12).constraint
//            if self.pagesSource == .backupList {
//                make.left.equalTo(16)
//            } else {
//                make.left.equalTo(iconImageView.snp.right).offset(12)
//            }
            
            // 无论什么 pagesSource，统一创建两个 left 约束，但只激活一个
            self.titleLeftNoIconConstraint = make.left.equalTo(16).constraint
            self.titleLeftWithIconConstraint = make.left.equalTo(iconImageView.snp.right).offset(12).constraint
            
            // 初始激活状态
            if self.pagesSource == .backupList {
                self.titleLeftNoIconConstraint?.activate()
                self.titleLeftWithIconConstraint?.deactivate()
            } else {
                self.titleLeftWithIconConstraint?.activate()
                self.titleLeftNoIconConstraint?.deactivate()
            }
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
        
        // 添加手势识别器到 iconImageView
        let iconTapGesture = UITapGestureRecognizer(target: self, action: #selector(handleIconTap))
        iconImageView.isUserInteractionEnabled = true // 允许用户交互
        iconTapGesture.delegate = self
        iconImageView.addGestureRecognizer(iconTapGesture)
        
        
        let arrowTapGesture = UITapGestureRecognizer(target: self, action: #selector(handleArrowTap))
        arrowImageView.isUserInteractionEnabled = true
        arrowTapGesture.delegate = self
        arrowImageView.addGestureRecognizer(arrowTapGesture)
        
        // Add tap gesture recognizer to iconImageView
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleStatusViewTap))
        tapGesture.delegate = self // 确保 iconTapGesture 优先
        self.addGestureRecognizer(tapGesture)
  
    }
    
    @objc private func handleTestIconTap() {
        print("[handleTestIconTap]--Test icon tapped")
    }
    
//    public func setBackingUpIcon(localIdentifier: String) {
//        guard case .backingUp = currentBackupStatus, self.pagesSource == .photosBackup  else {
////            print("setBackingUpIcon: Current status is not backing up. Skipping update.")
//            return
//        }
//        
//        // 使用 shouldUpdate 进行频率控制
//        guard shouldUpdate(for: localIdentifier) else { return }
//        
////        DispatchQueue.main.async {
////            // 加载之前先设置默认底图
////            self.iconImageView.image = UIImage(named: "backup_status_backing_default")
////        }
//        DispatchQueue.global(qos: .utility).async {
//            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
//            guard let asset = fetchResult.firstObject else { return }
//            
//            LXPhotosAccess.shared?.getThumbnailImage(from: asset, targetSize: CGSize(width: 42, height: 42)) { [weak self] image in
//                guard let self = self else { return }
//                
//                DispatchQueue.main.async {
//                    self.updateIconImageView(image: image, localIdentifier: localIdentifier)
//                }
//            }
//        }
//    }
    
    public func setBackingUpIcon(localIdentifier: String) {
        guard isBackingUpStatus(currentBackupStatus), self.pagesSource == .photosBackup else {
            return
        }
        
        guard shouldUpdate(for: localIdentifier) else { return }
        
        DispatchQueue.global(qos: .utility).async {
            let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
            guard let asset = fetchResult.firstObject else { return }
            
            LXPhotosAccess.shared?.getThumbnailImage(from: asset, targetSize: CGSize(width: 42, height: 42)) { [weak self] image in
                guard let self = self else { return }
                
                DispatchQueue.main.async {
                    self.updateIconImageView(image: image, localIdentifier: localIdentifier)
                }
            }
        }
    }
    
    public func setRestoringIcon(mediaItem: MediaItem) {
        guard isRestoringStatus(currentBackupStatus), self.pagesSource == .photosBackup else {
            return
        }
        
//        let identifier = mediaItem.uniqueDeviceId()
        // TODO:Comic-[Restore]
        let identifier = "mediaItem.thumbnailCacheKey"
        guard shouldUpdate(for: identifier) else { return }
        
        LXExternalSSDMediaAccess.shared.loadThumbnail(
            from: mediaItem,
            targetSize: CGSize(width: 42, height: 42),
            useCacheOnly: false
        ) { [weak self] image in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.updateIconImageView(image: image, localIdentifier: identifier)
            }
        }
    }
    
    private func updateIconImageView(image: UIImage?, localIdentifier: String) {
        guard isProcessingStatus(currentBackupStatus), self.pagesSource == .photosBackup else {
            logDebug("Status changed, skipping icon update.")
            return
        }
        
        UIView.transition(with: self.iconImageView, duration: 0.1, options: .transitionCrossDissolve, animations: {
            self.iconImageView.image = image
        }, completion: nil)
    }
    
    // Helper method to determine if the update should proceed based on the identifier and time interval
    private func shouldUpdate(for localIdentifier: String?) -> Bool {
        guard let localIdentifier = localIdentifier, !localIdentifier.isEmpty else { return false }
        
        let currentTime = Date()
//        if localIdentifier != lastUpdatedIdentifier || currentTime.timeIntervalSince(lastUpdateTime) > updateInterval {
        if currentTime.timeIntervalSince(lastUpdateTime) > updateInterval {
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
        case .restoring:
               return false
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
    
    private func updateUI(switchedToProcessing: Bool) {
        // 状态切换时停止呼吸灯动画，防止非 .pending 状态下仍有动画
        if case .pending = currentBackupStatus {
            // 如果是 .pending 状态，不停止动画
        } else {
            stopBreathingAnimation()
        }
        
        switch currentBackupStatus {
        case .idle:
            titleLabel.text = "Ready to back up"
            if self.pagesSource == .backupList {
                iconImageView.isHidden = true
            } else {
                iconImageView.image = UIImage(named: "backup_status_pending")
            }
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            progressBar.isHidden = true // Hide progress bar
            
        case .noDetectedDrives:
            titleLabel.text = "app_album_no_backup_drive_detected".lx_localized()
            titleLabel.numberOfLines = 2
            titleLabel.lineBreakMode = .byTruncatingTail
            if self.pagesSource == .backupList {
                iconImageView.isHidden = true
            } else {
                iconImageView.image = UIImage(named: "backup_status_noDetectedDrives")
            }
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            arrowImageView.isHidden = true
            progressBar.isHidden = true // Hide progress bar
            
        case .checking:
            titleLabel.text = "app_album_new_items_checking".lx_localized()
            titleLabel.numberOfLines = 2
            titleLabel.lineBreakMode = .byTruncatingTail
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            iconImageView.isHidden = true
            startIndicatorPlaying()
            arrowImageView.isHidden = true
            progressBar.isHidden = true // Hide progress bar
            
        case .pending(let remainBackup):
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            stopIndicatorPlaying()
            progressBar.isHidden = true // Hide progress bar
            
            if remainBackup > 0 {
                let remainBackupStr = String.formatNumberWithCommas(remainBackup)
                titleLabel.text = String(format:  "app_album_items_to_backup".lx_localized(),remainBackupStr)
                titleLabel.numberOfLines = 1
                titleLabel.lineBreakMode = .byTruncatingTail
                if self.pagesSource == .backupList {
                    descriptionLabel.isHidden = true
                    iconImageView.isHidden = true
                    iconImageView.isHidden = false
                    iconImageView.image = UIImage(named: "backup_status_pending")
                    updateTitleLabelCentering(false)
                    updateTitleLabelCentering(true)
                } else {
                    descriptionLabel.isHidden = false
                    descriptionLabel.numberOfLines = 1
                    descriptionLabel.lineBreakMode = .byTruncatingTail
                    descriptionLabel.text = "app_album_tap_to_backup_tip".lx_localized()
                    iconImageView.isHidden = false
                    iconImageView.image = UIImage(named: "backup_status_pending")
                    updateTitleLabelCentering(false)
                }
                arrowImageView.isHidden = (self.pagesSource == .backupList)
                startBreathingAnimation()
                
            } else {
                titleLabel.text = "app_album_no_new_items".lx_localized()
                titleLabel.numberOfLines = 2
                titleLabel.lineBreakMode = .byTruncatingTail
                if self.pagesSource == .backupList {
                    descriptionLabel.isHidden = true
                    iconImageView.isHidden = true
                } else {
                    descriptionLabel.isHidden = true
                    iconImageView.isHidden = false
                    iconImageView.image = UIImage(named: "backup_status_completed")
                }
                arrowImageView.isHidden = true
                stopBreathingAnimation()
                updateTitleLabelCentering(true)
            }
           
        case .backingUp(let completed, let total, let progress, let speed, let remainingTime):
            let itemsLeft = total - completed
            let itemsLeftStr = String.formatNumberWithCommas(itemsLeft)
            let estimatedTime = calculateEstimatedTime(remainingTime: remainingTime, speed: speed)
            
            titleLabel.text = String(format:  "app_album_items_to_backing_up".lx_localized(),itemsLeftStr)
            titleLabel.numberOfLines = 1
            titleLabel.lineBreakMode = .byTruncatingTail
            if self.pagesSource == .backupList {
                descriptionLabel.isHidden = true
                iconImageView.isHidden = true
                updateTitleLabelCentering(true)
            } else {
                descriptionLabel.isHidden = false
                descriptionLabel.text = estimatedTime
                descriptionLabel.numberOfLines = 1
                descriptionLabel.lineBreakMode = .byTruncatingTail
                iconImageView.isHidden = false
                updateTitleLabelCentering(false)
                if switchedToProcessing {
                    iconImageView.image = UIImage(named: "backup_status_backing_default")
                }
            }
            
            stopIndicatorPlaying()
            
            // 根据 self.pagesSource判断，备份详情页不展示
            arrowImageView.isHidden = (self.pagesSource == .backupList)
            arrowImageView.image = UIImage(named: "backup_status_arrow_right")
           
            progressBar.isHidden = false // Show progress bar
            updateProgressBar(progress: progress) // Update progress bar using the new method
        
        // 处理 Restore
        case .restoring(let completed, let total, let progress, let speed, let remainingTime):
              let itemsLeft = total - completed
              let itemsLeftStr = String.formatNumberWithCommas(itemsLeft)
              
              titleLabel.text = String(format: "app_album_restore_header_msg_ios".lx_localized(), itemsLeftStr)
              titleLabel.numberOfLines = 1
              titleLabel.lineBreakMode = .byTruncatingTail
              
              if self.pagesSource == .backupList {
                  descriptionLabel.isHidden = true
                  iconImageView.isHidden = true
                  updateTitleLabelCentering(true)
              } else {
                  let shouldShowEstimate = speed > 0 && !remainingTime.isEmpty && remainingTime != "calculating".lx_localized()
                  
                  if shouldShowEstimate {
                      descriptionLabel.isHidden = false
                      descriptionLabel.text = calculateEstimatedTime(remainingTime: remainingTime, speed: speed)
                  } else {
                      descriptionLabel.isHidden = false
                      descriptionLabel.text = String(format: "app_album_restore_total_files_count".lx_localized(), String(total))
                  }
                  
                  descriptionLabel.numberOfLines = 1
                  descriptionLabel.lineBreakMode = .byTruncatingTail
                  iconImageView.isHidden = false
                  updateTitleLabelCentering(false)
                  
                  if switchedToProcessing {
                      iconImageView.image = UIImage(named: "backup_status_backing_default")
                  }
              }
              
              stopIndicatorPlaying()
              // TODO:Comic  ✅ 切到 restoring 时，先显示 stop icon
              arrowImageView.isHidden = false
              arrowImageView.image = UIImage(named: "restore_cancle")

              progressBar.isHidden = false
              updateProgressBar(progress: progress)
            
        case .completed:
            titleLabel.text = "app_album_no_new_items".lx_localized()
            titleLabel.numberOfLines = 2
            titleLabel.lineBreakMode = .byTruncatingTail
            arrowImageView.isHidden = true
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            if self.pagesSource == .backupList {
                iconImageView.isHidden = true
            } else {
                iconImageView.isHidden = false
                iconImageView.image = UIImage(named: "backup_status_completed")
            }
            // Update progress bar to full width
            progressBar.isHidden = true
            progressBarWidthConstraint?.update(offset: self.bounds.width) // Full width for completion
            
        case .completedWithError(let failed, let total):
            // 这种状态不展示，UI同completed状态，增加日志
            print("[LXAlbumBackupStatusView]-completedWithError total:\(total) failed:\(failed)")
            titleLabel.text = "app_album_no_new_items".lx_localized()
            titleLabel.numberOfLines = 2
            titleLabel.lineBreakMode = .byTruncatingTail
            arrowImageView.isHidden = true
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            if self.pagesSource == .backupList {
                iconImageView.isHidden = true
            } else {
                iconImageView.isHidden = false
                iconImageView.image = UIImage(named: "backup_status_completed")
            }
            // Update progress bar to full width
            progressBar.isHidden = true
            progressBarWidthConstraint?.update(offset: self.bounds.width) // Full width for
            
            
        case .failed(let error):
            print("[LXAlbumBackupStatusView]-failed failedWithError:\(String(describing: error))")
            titleLabel.text = "app_album_no_new_items".lx_localized()
            titleLabel.numberOfLines = 2
            titleLabel.lineBreakMode = .byTruncatingTail
            arrowImageView.isHidden = true
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            if self.pagesSource == .backupList {
                iconImageView.isHidden = true
            } else {
                iconImageView.isHidden = false
                iconImageView.image = UIImage(named: "backup_status_completed")
            }
            
            // Update progress bar to full width
            progressBar.isHidden = true
            progressBarWidthConstraint?.update(offset: self.bounds.width) // Full width for
            
        case .phoneAlbumPermissionDenied:
            titleLabel.text = "Permission needed"
            titleLabel.numberOfLines = 2
            titleLabel.lineBreakMode = .byTruncatingTail
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            stopIndicatorPlaying()
            if self.pagesSource == .backupList {
                iconImageView.isHidden = true
            } else {
                iconImageView.isHidden = false
                iconImageView.image = UIImage(named: "backup_status_noDetectedDrives")
            }
            arrowImageView.isHidden = true
            progressBar.isHidden = true
        }
    }
    
    // Handle icon tap event
    @objc private func handleStatusViewTap() {
        print("[handleStatusViewTap]--icon tapped")
        if isTappable() {
            statusViewActionClosure?(currentBackupStatus)
        }
    }
    
    @objc private func handleIconTap() {
        print("[handleIconTap]--icon tapped")
        guard case .pending(let remainBackup) = currentBackupStatus, remainBackup > 0 else {
            return
        }
        iconActionClosure?() // 调用 iconActionClosure
    }
    
    @objc private func handleArrowTap() {
        logDebug("[handleArrowTap] arrow tapped")
        
        guard case .restoring = currentBackupStatus else {
            return
        }
        
        stopRestoreClosure?()
    }
    
    
    // 启动未备份扫描的动画
    func startIndicatorPlaying() {
        iconImageView.isHidden = true
//        guard self.pagesSource == .photosBackup else {
//            return
//        }
        if let _ = customIndicator {
            print("[loading动画] startLoadingAnimation --已经执行动画")
        } else {
            var images = [UIImage]()
            for i in 1...30 {
                let imageName = "checking_loading\(i)"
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
        if self.pagesSource == .backupList {
            iconImageView.isHidden = true
        } else {
            iconImageView.isHidden = false
        }
//        iconImageView.isHidden = false
        customIndicator?.stopAnimating()
        customIndicator?.removeFromSuperview()
        customIndicator = nil
    }
    
    private func calculateEstimatedTime(remainingTime: String, speed: Double) -> String {
        var estimatedTimeString = remainingTime
        var speedString = "calculating".lx_localized()
        
        if remainingTime == "calculating".lx_localized() {
            return "calculating".lx_localized()
        }
        
        // 如果 speed > 0，计算速度相关的部分
        if speed > 0 {
            speedString = String(format: "%.0f MB/s", speed / (1024 * 1024))
            // 最终返回格式化后的字符串
            return String(format:  "app_album_copy_speed_about".lx_localized(), estimatedTimeString, speedString)
        } else {
            // 最终返回格式化后的字符串
            return String(format:  "app_album_copy_speed_no_about".lx_localized(), estimatedTimeString, speedString)
        }
    }
    
    // Helper method to center title when description is hidden
//    private func updateTitleLabelCentering(_ center: Bool) {
//        if center {
//            titleTopConstraint?.activate()
//            titleBottomConstraint?.activate()
//            titleRightNoArrowConstraint?.activate()
//            titleRightWithArrowConstraint?.deactivate()
//        } else {
//            titleBottomConstraint?.deactivate()
//            titleTopConstraint?.activate()
//            titleRightNoArrowConstraint?.deactivate()
//            titleRightWithArrowConstraint?.activate()
//        }
//    }
    private func updateTitleLabelCentering(_ center: Bool) {
        // ----- right side logic -----
        if self.pagesSource == .backupList {
            titleRightNoArrowConstraint?.activate()
            titleRightWithArrowConstraint?.deactivate()
        } else {
            if center {
                titleRightNoArrowConstraint?.activate()
                titleRightWithArrowConstraint?.deactivate()
            } else {
                titleRightNoArrowConstraint?.deactivate()
                titleRightWithArrowConstraint?.activate()
            }
        }

        // ----- top / bottom constraints -----
        if center {
            titleTopConstraint?.activate()
            titleBottomConstraint?.activate()
        } else {
            titleBottomConstraint?.deactivate()
            titleTopConstraint?.activate()
        }

        // ----- left constraints -----
        if self.pagesSource == .backupList {
            if iconImageView.isHidden {
                titleLeftNoIconConstraint?.activate()
                titleLeftWithIconConstraint?.deactivate()
            } else {
                titleLeftWithIconConstraint?.activate()
                titleLeftNoIconConstraint?.deactivate()
            }
        } else {
            // 其他页面默认使用 icon 距离约束
            titleLeftWithIconConstraint?.activate()
            titleLeftNoIconConstraint?.deactivate()
        }
    }
    
    // Method to update the progress bar width dynamically
    private func updateProgressBar(progress: Double) {
        guard progress >= 0 && progress <= 1 else { return }
        // Update the stored width constraint with the new value
        progressBarWidthConstraint?.update(offset: progress * self.bounds.width)
    }
    
    // MARK: --呼吸灯动画
    // 呼吸灯动画相关
    private func startBreathingAnimation() {
        guard !isBreathingAnimationActive else { return }
        isBreathingAnimationActive = true
        
        // 设置初始透明度
        currentOpacity = 1.0
        iconImageView.layer.opacity = currentOpacity
        
        // 使用 CADisplayLink 控制呼吸动画的更新
        displayLink = CADisplayLink(target: self, selector: #selector(updateBreathingAnimation))
        displayLink?.add(to: .current, forMode: .common)
    }

    @objc private func updateBreathingAnimation() {
        let duration: CFTimeInterval = 1.5  // 动画时长
        let timestamp = displayLink!.timestamp
        let progress = CGFloat(timestamp.truncatingRemainder(dividingBy: duration) / duration)  // 获取当前时间点的进度
        
        // 使用 ease-in-out 曲线函数来平滑过渡
        let easeInOutProgress = 0.5 - 0.5 * cos(progress * 2 * .pi) // 平滑的过渡函数
        
        // 计算透明度值，使用0.2至1.0之间的值
        let newOpacity = 0.2 + (easeInOutProgress * 0.8) // 从0.2到1.0的平滑过渡
        
        // 更新透明度
//        if self.pagesSource == .photosBackup {
//            iconImageView.layer.opacity = Float(newOpacity)
//        }
        iconImageView.layer.opacity = Float(newOpacity)
    }

    private func stopBreathingAnimation() {
        isBreathingAnimationActive = false
        displayLink?.invalidate()
        displayLink = nil
//        if self.pagesSource == .photosBackup {
//            iconImageView.layer.opacity = 1.0 // 恢复为不透明
//        }
        iconImageView.layer.opacity = 1.0 // 恢复为不透明
    }
    
    // 在移除或销毁 LXAlbumBackupStatusView 时，确保清理 displayLink
    func cleanResource() {
        // 1. 停止并清理 displayLink
        displayLink?.invalidate()
        displayLink = nil
    }
    
    // 允许两个手势同时识别
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        return false
    }
}


// MARK: -- Helper
extension LXAlbumBackupStatusView {
    
    private func isProcessingStatus(_ status: PhotosBackupViewStatus) -> Bool {
        switch status {
        case .backingUp, .restoring:
            return true
        default:
            return false
        }
    }

    private func isBackingUpStatus(_ status: PhotosBackupViewStatus) -> Bool {
        if case .backingUp = status {
            return true
        }
        return false
    }

    private func isRestoringStatus(_ status: PhotosBackupViewStatus) -> Bool {
        if case .restoring = status {
            return true
        }
        return false
    }
}
