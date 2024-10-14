//
//  PhotosBackupStatusView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/3.
//

import UIKit
import SnapKit

enum PhotosBackupViewStatus {
    case idle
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
        
        iconImageView.contentMode = .center
        arrowImageView.contentMode = .center
        arrowImageView.image = UIImage(named: "backup_status_arrow_right")
                
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(descriptionLabel)
        addSubview(arrowImageView)
        
        iconImageView.snp.makeConstraints { make in
            make.left.equalTo(16)
            make.centerY.equalTo(self.snp.centerY)
            make.width.height.equalTo(32)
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
            descriptionLabel.text = "Tap the backup button"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating() // Stop any animations if present
            iconImageView.image = UIImage(named: "photos_backup_clockwise")
            
        case .checking:
            titleLabel.text = "Checking for new items..."
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)  // Center title when no description
            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_checking_", frameCount: 10, animationDuration: 0.8)
            arrowImageView.isHidden = true
            
        case .pending(let remainBackup):
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)  // Center title when no description
            
            if remainBackup > 0 {
                titleLabel.text = "\(remainBackup) items to back up"
                descriptionLabel.isHidden = false
                iconImageView.image = UIImage(named: "backup_status_pending")
            } else {
                titleLabel.text = "No new items to backup"
                iconImageView.stopAnimating()
                iconImageView.image = UIImage(named: "backup_status_done")
            }
            arrowImageView.isHidden = true
            
        case .backingUp(let completed, let total, let speed):
            titleLabel.text = "Backing up \(completed) of \(total) items"
            descriptionLabel.text = String(format: "Speed: %.2f MB/sec", speed / (1024 * 1024))
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_backuping_", frameCount: 10, animationDuration: 1.5)
            
        case .completed:
            titleLabel.text = "No new items to backup"
            descriptionLabel.text = "All items are backed up"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_done")
        
        // 新增 completedWithError 的处理逻辑
        case .completedWithError(let failed, let total):
            titleLabel.text = "\(failed) of \(total) items failed to backup"
            descriptionLabel.text = "\(total - failed) items successfully backed up"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_pending")
            arrowImageView.isHidden = false

        case .failed(let error):
            titleLabel.text = "Backup failed"
            descriptionLabel.text = error?.localizedDescription ?? "An error occurred"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_done")
        }
    }

    // Handle icon tap event
    @objc private func handleStatusViewTap() {
        
        if isTappable() {
            // Trigger the tappable closure if available
            if let statusAction = statusViewActionClosure {
                statusAction(currentBackupStatus)
            }
        }
    }

    // Helper method to start frame animation
    private func startFrameAnimation(imageView: UIImageView, imagePrefix: String, frameCount: Int, animationDuration: Double) {
        if imageView.isAnimating{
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
            titleTopConstraint?.deactivate() // Deactivate top alignment
            titleCenterYConstraint?.activate() // Activate center alignment
        } else {
            titleCenterYConstraint?.deactivate() // Deactivate center alignment
            titleTopConstraint?.activate() // Activate top alignment
        }
    }
}
