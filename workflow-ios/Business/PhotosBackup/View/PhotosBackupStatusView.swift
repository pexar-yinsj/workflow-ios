//
//  PhotosBackupStatusView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/3.
//

import UIKit
import SnapKit
import Photos

enum PhotosBackupViewStatus {
    case idle
    case noDetectedDrives
    case checking
    case pending(remainBackup: Int) // checking完，不自动备份
    case backingUp(completed: Int, total: Int, speed: Double)
    case completed
    case completedWithError(failed: Int, total: Int) // 新增的状态，备份过程中有失败项
    case failed(error: Error?)
}

class PhotosBackupStatusView: UIView {
    
    var statusViewActionClosure: ((PhotosBackupViewStatus) -> Void)?
    
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let arrowImageView = UIImageView()
    
    private var lastUpdatedIdentifier: String?
    private var lastUpdateTime: Date = .distantPast
    private let updateInterval: TimeInterval = 0.3
    
    // Store constraints to be able to activate/deactivate them dynamically
    private var titleTopConstraint: Constraint?
    private var titleCenterYConstraint: Constraint?
    
    // Allow read access to the currentBackupStatus outside the class
    private(set) var currentBackupStatus: PhotosBackupViewStatus = .idle {
        didSet {
            DispatchQueue.main.async {
                self.updateUI()
            }
        }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        creatSubviews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        creatSubviews()
    }
    
    private func creatSubviews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        self.layer.cornerRadius = 12
        
        
        titleLabel.font = getLexarFont(type: .font_body_semibold3)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        titleLabel.numberOfLines = 0
        
        descriptionLabel.font = getLexarFont(type: .font_body_regular4)
        descriptionLabel.textColor = getLexarColor(type: .color_text2)
        descriptionLabel.numberOfLines = 0
        
        iconImageView.contentMode = .scaleAspectFill // Make sure the content fits inside the image view
        iconImageView.clipsToBounds = true // Ensure the image doesn't overflow the bounds
        iconImageView.layer.cornerRadius = 6 // Adding corner radius
        
        arrowImageView.contentMode = .center
        arrowImageView.image = UIImage(named: "backup_status_arrow_right")
        
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(descriptionLabel)
        addSubview(arrowImageView)
        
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
        
        // Add tap gesture recognizer to iconImageView
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleStatusViewTap))
        self.addGestureRecognizer(tapGesture)
    }
    
    public func setBackingUpIcon(localIdentifier: String) {
        // Prevent refresh if the same identifier is being processed
        guard shouldUpdate(for: localIdentifier) else { return }
        
        // Fetch the PHAsset using the localIdentifier
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = fetchResult.firstObject else { return }
        
        // Use LXPhotosAccess to get the thumbnail image and set it to the icon
        LXPhotosAccess.shared.getThumbnailImage(from: asset, targetSize: CGSize(width: 42, height: 42)) { [weak self] image in
            guard let self = self else { return }
           
            // Animate the image change with a fade effect
            UIView.transition(with: self.iconImageView, duration: 0.2, options: .transitionCrossDissolve, animations: {
                self.iconImageView.image = image
            }, completion: nil)
            
            // Update the tracking for last updated identifier and time
            self.lastUpdatedIdentifier = localIdentifier
            self.lastUpdateTime = Date()
        }
    }
    
    // Helper method to determine if the update should proceed based on the identifier and time interval
    private func shouldUpdate(for localIdentifier: String?) -> Bool {
        // Ensure the identifier is not nil or an empty string
        guard let localIdentifier = localIdentifier, !localIdentifier.isEmpty else {
            return false
        }
        
        // If the identifier is different, allow the update
        if localIdentifier != lastUpdatedIdentifier {
            return true
        }
        
        // If the last update was more than the interval ago, allow the update
        return Date().timeIntervalSince(lastUpdateTime) > updateInterval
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
    }
    
    private func updateUI() {
        switch currentBackupStatus {
        case .idle:
            titleLabel.text = "Ready to back up"
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_pending")
            
        case .noDetectedDrives:
            titleLabel.text = "No backup drive detected"
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_noDetectedDrives")
            arrowImageView.isHidden = true
            
        case .checking:
            titleLabel.text = "New items checking"
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_checking_", frameCount: 10, animationDuration: 0.8)
            arrowImageView.isHidden = true
            
        case .pending(let remainBackup):
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            iconImageView.stopAnimating()
            
            if remainBackup > 0 {
                titleLabel.text = "\(remainBackup) items to back up"
                descriptionLabel.isHidden = false
                descriptionLabel.text = "Tap the backup button for backup"
                iconImageView.image = UIImage(named: "backup_status_pending")
                arrowImageView.isHidden = false
                updateTitleLabelCentering(false)
            } else {
                titleLabel.text = "No new items to backup"
                iconImageView.image = UIImage(named: "backup_status_completed")
                arrowImageView.isHidden = true
                updateTitleLabelCentering(true)
            }
           
        case .backingUp(let completed, let total, let speed):
//            titleLabel.text = "Backing up \(completed) of \(total) items"
            titleLabel.text = "Backing up , \(total - completed) left"
            descriptionLabel.text = String(format: "About %.2f MB/sec", speed / (1024 * 1024))
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.isHidden = false
            iconImageView.backgroundColor = .lightGray // TODO:Comic 增加place holder
            // By default, start the frame animation, can be changed dynamically
//            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_backuping_", frameCount: 10, animationDuration: 1.5)
            
        case .completed:
            titleLabel.text = "No new items to backup"
//            descriptionLabel.text = "All items are backed up"
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_completed")
            
        case .completedWithError(let failed, let total):
            titleLabel.text = "\(failed) of \(total) items failed to backup"
            descriptionLabel.text = "\(total - failed) items successfully backed up"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_completed")
            arrowImageView.isHidden = false
            
        case .failed(let error):
            titleLabel.text = "Backup failed"
            descriptionLabel.text = error?.localizedDescription ?? "An error occurred"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_pending")
        }
    }
    
    // Handle icon tap event
    @objc private func handleStatusViewTap() {
        if isTappable() {
            statusViewActionClosure?(currentBackupStatus)
        }
    }
    
    // Helper method to start frame animation
    private func startFrameAnimation(imageView: UIImageView, imagePrefix: String, frameCount: Int, animationDuration: Double) {
        if imageView.isAnimating {
            return
        }
        
        var images: [UIImage] = []
        for i in 1...frameCount {
            if let image = UIImage(named: "\(imagePrefix)\(i)") {
                images.append(image)
            }
        }
        imageView.animationImages = images
        imageView.animationDuration = animationDuration
        imageView.animationRepeatCount = 0 // Infinite loop
        imageView.startAnimating()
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
}
