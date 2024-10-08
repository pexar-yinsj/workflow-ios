//
//  PhotosBackupStatusView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/3.
//

import UIKit
import SnapKit

//enum BackupState: Equatable {
//    case itemsToBackUp(itemCount: Int)
//    case itemsRemaining(itemCount: Int)
//    case backingUp(itemsLeft: Int)
//    case newItemsChecking
//    case noNewItems
//    case unknown
//}
//
//class PhotosBackupStatusView: UIView {
//    
//    var statusViewActionClosure: ((BackupState) -> Void)?
//    
//    private let iconImageView = UIImageView()
//    private let titleLabel = UILabel()
//    private let descriptionLabel = UILabel()
//    private let arrowImageView = UIImageView()
//    
//    private var currentStatus: BackupState = .unknown {
//        didSet {
//            // TODO:Comic
////            self.isUserInteractionEnabled = !(currentStatus == .newItemsChecking || currentStatus == .noNewItems || currentStatus == .unknown)
//        }
//    }
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        
//        creatSubviews()
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        creatSubviews()
//    }
//    
//    private func creatSubviews() {
//        self.backgroundColor = getLexarColor(type: .color_card0)
//        self.layer.cornerRadius = 12
//        
//        titleLabel.font = getLexarFont(type: .font_body_semibold3)
//        titleLabel.textColor = getLexarColor(type: .color_text0)
//        titleLabel.numberOfLines = 0
//        
//        descriptionLabel.font = getLexarFont(type: .font_body_regular4)
//        descriptionLabel.textColor = getLexarColor(type: .color_text2)
//        descriptionLabel.numberOfLines = 0
//        
//        iconImageView.contentMode = .center
//        arrowImageView.contentMode = .center
//                
//        addSubview(iconImageView)
//        addSubview(titleLabel)
//        addSubview(descriptionLabel)
//        addSubview(arrowImageView)
//        
//        iconImageView.snp.makeConstraints { make in
//            make.left.equalTo(16)
//            make.centerY.equalTo(self.snp.centerY)
//            make.width.height.equalTo(24)
//        }
//        
//        arrowImageView.snp.makeConstraints { make in
//            make.right.equalTo(-16)
//            make.centerY.equalTo(self.snp.centerY)
//            make.width.height.equalTo(24)
//        }
//        
//        titleLabel.snp.makeConstraints { make in
//            make.left.equalTo(iconImageView.snp.right).offset(12)
//            make.top.equalTo(12)
//            make.right.equalTo(arrowImageView.snp.left).offset(-12)
//        }
//        
//        descriptionLabel.snp.makeConstraints { make in
//            make.left.equalTo(iconImageView.snp.right).offset(12)
//            make.top.equalTo(titleLabel.snp.bottom).offset(4)
//            make.right.equalTo(arrowImageView.snp.left).offset(-12)
//            make.bottom.equalTo(-12)
//        }
//                
////        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
////        self.addGestureRecognizer(tapGesture)
////        self.isUserInteractionEnabled = true
//    }
//    
//    public func configure(with state: BackupState) {
//        
//        currentStatus = state
//        
//        switch state {
//        case .itemsToBackUp(let itemCount):
//            iconImageView.image = UIImage(named: "photos_backup_clockwise")
//            titleLabel.text = "\(itemCount) items to back up"
//            descriptionLabel.text = "Tap the backup button for backup"
//            arrowImageView.image = UIImage(named: "chevron_right")
//            break
//        case .itemsRemaining(let itemCount):
//            iconImageView.image = UIImage(named: "photos_backup_clockwise")
//            titleLabel.text = "\(itemCount) items remaining"
//            descriptionLabel.text = "Failed to back up, Insufficient Drive Space"
//            arrowImageView.image = UIImage(named: "chevron_right")
//            break
//        case .backingUp(let itemsLeft):
//            iconImageView.image = UIImage(named: "photos_backup_clockwise")
//            titleLabel.text = "Backing up, \(itemsLeft) items left"
//            descriptionLabel.text = ""
//            arrowImageView.image = UIImage(named: "chevron_right")
//            descriptionLabel.snp.updateConstraints { make in
//                make.top.equalTo(titleLabel.snp.bottom)
//            }
//            break
//        case .newItemsChecking:
//            iconImageView.image = UIImage(named: "photos_backup_checking")
//            titleLabel.text = "New items checking"
//            descriptionLabel.text = ""
//            arrowImageView.image = UIImage(named: "clear_placeholder")
//            descriptionLabel.snp.updateConstraints { make in
//                make.top.equalTo(titleLabel.snp.bottom)
//            }
//            break
//        case .noNewItems:
//            iconImageView.image = UIImage(named: "photos_backup_nonew")
//            titleLabel.text = "No new items to backup"
//            descriptionLabel.text = ""
//            arrowImageView.image = UIImage(named: "clear_placeholder")
//            descriptionLabel.snp.updateConstraints { make in
//                make.top.equalTo(titleLabel.snp.bottom)
//            }
//            break
//        case .unknown:
//            break
//        }
//        
//        if let action = statusViewActionClosure {
//            action(currentStatus)
//        }
//    }
//    
//    @objc func handleTap(_ sender: UITapGestureRecognizer) {
//        if let action = statusViewActionClosure {
//            action(currentStatus)
//        }
//    }
//}




//class PhotosBackupStatusView: UIView {
//    
//    var statusViewActionClosure: ((PhotosBackupViewStatus) -> Void)?
//    
//    private let iconImageView = UIImageView()
//    private let titleLabel = UILabel()
//    private let descriptionLabel = UILabel()
//    private let arrowImageView = UIImageView()
//
//    private var currentBackupStatus: PhotosBackupViewStatus = .idle {
//        didSet {
//            DispatchQueue.main.async {
//                self.updateUI()
//            }
//        }
//    }
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        creatSubviews()
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        creatSubviews()
//    }
//    
//    private func creatSubviews() {
//        self.backgroundColor = getLexarColor(type: .color_card0)
//        self.layer.cornerRadius = 12
//        
//        titleLabel.font = getLexarFont(type: .font_body_semibold3)
//        titleLabel.textColor = getLexarColor(type: .color_text0)
//        titleLabel.numberOfLines = 0
//        
//        descriptionLabel.font = getLexarFont(type: .font_body_regular4)
//        descriptionLabel.textColor = getLexarColor(type: .color_text2)
//        descriptionLabel.numberOfLines = 0
//        
//        iconImageView.contentMode = .center
//        arrowImageView.contentMode = .center
//                
//        addSubview(iconImageView)
//        addSubview(titleLabel)
//        addSubview(descriptionLabel)
//        addSubview(arrowImageView)
//        
//        iconImageView.snp.makeConstraints { make in
//            make.left.equalTo(16)
//            make.centerY.equalTo(self.snp.centerY)
//            make.width.height.equalTo(24)
//        }
//        
//        arrowImageView.snp.makeConstraints { make in
//            make.right.equalTo(-16)
//            make.centerY.equalTo(self.snp.centerY)
//            make.width.height.equalTo(24)
//        }
//        
//        titleLabel.snp.makeConstraints { make in
//            make.left.equalTo(iconImageView.snp.right).offset(12)
//            make.top.equalTo(12)
//            make.right.equalTo(arrowImageView.snp.left).offset(-12)
//        }
//        
//        descriptionLabel.snp.makeConstraints { make in
//            make.left.equalTo(iconImageView.snp.right).offset(12)
//            make.top.equalTo(titleLabel.snp.bottom).offset(4)
//            make.right.equalTo(arrowImageView.snp.left).offset(-12)
//            make.bottom.equalTo(-12)
//        }
//    }
//    
//    public func configure(with status: PhotosBackupViewStatus) {
//        self.currentBackupStatus = status
//    }
//
//    private func updateUI() {
//        switch currentBackupStatus {
//        case .idle:
//            titleLabel.text = "Ready to back up"
//            descriptionLabel.text = "Tap the backup button"
//            iconImageView.image = UIImage(named: "photos_backup_clockwise")
//        case .checking:
//            titleLabel.text = "Checking for new items..."
//            descriptionLabel.text = ""
//            iconImageView.image = UIImage(named: "photos_backup_checking")
//        case .backingUp(let completed, let total, let speed):
//            titleLabel.text = "Backing up \(completed) of \(total) items"
//            descriptionLabel.text = String(format: "Speed: %.2f MB/sec", speed / (1024 * 1024))
//            iconImageView.image = UIImage(named: "photos_backup_clockwise")
//        case .completed:
//            titleLabel.text = "Backup completed"
//            descriptionLabel.text = "All items are backed up"
//            iconImageView.image = UIImage(named: "photos_backup_complete")
//        case .failed(let error):
//            titleLabel.text = "Backup failed"
//            descriptionLabel.text = error?.localizedDescription ?? "An error occurred"
//            iconImageView.image = UIImage(named: "photos_backup_error")
//        }
//    }
//}

enum PhotosBackupViewStatus {
    case idle
    case checking
    case pending(remainBackup: Int) // checking完，不自动备份
    case backingUp(completed: Int, total: Int, speed: Double)
    case completed
    case failed(error: Error?)
}

//class PhotosBackupStatusView: UIView {
//    
//    var statusViewActionClosure: ((PhotosBackupViewStatus) -> Void)?
//    
//    private let iconImageView = UIImageView()
//    private let titleLabel = UILabel()
//    private let descriptionLabel = UILabel()
//    private let arrowImageView = UIImageView()
//
//    private var currentBackupStatus: PhotosBackupViewStatus = .idle {
//        didSet {
//            DispatchQueue.main.async {
//                self.updateUI()
//            }
//        }
//    }
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        creatSubviews()
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        creatSubviews()
//    }
//    
//    private func creatSubviews() {
//        self.backgroundColor = getLexarColor(type: .color_card0)
//        self.layer.cornerRadius = 12
//        
//        titleLabel.font = getLexarFont(type: .font_body_semibold3)
//        titleLabel.textColor = getLexarColor(type: .color_text0)
//        titleLabel.numberOfLines = 0
//        
//        descriptionLabel.font = getLexarFont(type: .font_body_regular4)
//        descriptionLabel.textColor = getLexarColor(type: .color_text2)
//        descriptionLabel.numberOfLines = 0
//        
//        iconImageView.contentMode = .center
//        arrowImageView.contentMode = .center
//        arrowImageView.image = UIImage(named: "backup_status_arrow_right")
//                
//        addSubview(iconImageView)
//        addSubview(titleLabel)
//        addSubview(descriptionLabel)
//        addSubview(arrowImageView)
//        
//        iconImageView.snp.makeConstraints { make in
//            make.left.equalTo(16)
//            make.centerY.equalTo(self.snp.centerY)
//            make.width.height.equalTo(32)
//        }
//        
//        arrowImageView.snp.makeConstraints { make in
//            make.right.equalTo(-16)
//            make.centerY.equalTo(self.snp.centerY)
//            make.width.height.equalTo(24)
//        }
//        
//        titleLabel.snp.makeConstraints { make in
//            make.left.equalTo(iconImageView.snp.right).offset(12)
//            make.top.equalTo(12)
//            make.right.equalTo(arrowImageView.snp.left).offset(-12)
//        }
//        
//        descriptionLabel.snp.makeConstraints { make in
//            make.left.equalTo(iconImageView.snp.right).offset(12)
//            make.top.equalTo(titleLabel.snp.bottom).offset(4)
//            make.right.equalTo(arrowImageView.snp.left).offset(-12)
//            make.bottom.equalTo(-12)
//        }
//    }
//    
//    public func configure(with status: PhotosBackupViewStatus) {
//        self.currentBackupStatus = status
//    }
//
//    private func updateUI() {
//        switch currentBackupStatus {
//        case .idle:
//            titleLabel.text = "Ready to back up"
//            descriptionLabel.text = "Tap the backup button"
//            iconImageView.stopAnimating() // Stop any animations if present
//            iconImageView.image = UIImage(named: "photos_backup_clockwise")
//            
//        case .checking:
//            titleLabel.text = "Checking for new items..."
//            descriptionLabel.text = ""
//            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_checking_", frameCount: 10, animationDuration: 1.0)
//            arrowImageView.isHidden = true
//            
//        case .pending(let remainBuckun):
//            if remainBuckun > 0 {
//                titleLabel.text = "\(remainBuckun) items to back up"
//                descriptionLabel.text = "Tap the backup button for backup"
//                iconImageView.image = UIImage(named: "backup_status_pending")
//            }
//            else{
//                titleLabel.text = "No new items to backup"
//                descriptionLabel.text = ""
//                iconImageView.image = UIImage(named: "backup_status_done")
//            }
//            arrowImageView.isHidden = true
//        
//        case .backingUp(let completed, let total, let speed):
//            titleLabel.text = "Backing up \(completed) of \(total) items"
//            descriptionLabel.text = String(format: "Speed: %.2f MB/sec", speed / (1024 * 1024))
//            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_backuping_", frameCount: 10, animationDuration: 1.0)
//            
//        case .completed:
//            titleLabel.text = "Backup completed"
//            descriptionLabel.text = "All items are backed up"
//            iconImageView.stopAnimating()
//            iconImageView.image = UIImage(named: "backup_status_done")
//            
//        case .failed(let error):
//            titleLabel.text = "Backup failed"
//            descriptionLabel.text = error?.localizedDescription ?? "An error occurred"
//            iconImageView.stopAnimating()
//            iconImageView.image = UIImage(named: "photos_backup_error")
//        }
//    }
//
//    // Helper method to start frame animation
//    private func startFrameAnimation(imageView: UIImageView, imagePrefix: String, frameCount: Int, animationDuration: Double) {
//        var images: [UIImage] = []
//        for i in 0..<frameCount {
//            if let image = UIImage(named: "\(imagePrefix)\(i)") {
//                images.append(image)
//            }
//        }
//        imageView.animationImages = images
//        imageView.animationDuration = animationDuration
//        imageView.animationRepeatCount = 0 // Infinite loop
//        imageView.startAnimating()
//    }
//}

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
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleIconTap))
        iconImageView.isUserInteractionEnabled = true
        iconImageView.addGestureRecognizer(tapGesture)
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
            iconImageView.isUserInteractionEnabled = false  // Disable tapping
            
        case .checking:
            titleLabel.text = "Checking for new items..."
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)  // Center title when no description
            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_checking_", frameCount: 10, animationDuration: 0.8)
            arrowImageView.isHidden = true
            iconImageView.isUserInteractionEnabled = false  // Disable tapping
            
        case .pending(let remainBackup):
            descriptionLabel.text = ""
            descriptionLabel.isHidden = true
            updateTitleLabelCentering(true)  // Center title when no description
            
            if remainBackup > 0 {
                titleLabel.text = "\(remainBackup) items to back up"
                descriptionLabel.isHidden = false
                iconImageView.image = UIImage(named: "backup_status_pending")
                iconImageView.isUserInteractionEnabled = true  // Enable tapping
            } else {
                titleLabel.text = "No new items to backup"
                iconImageView.image = UIImage(named: "backup_status_done")
                iconImageView.isUserInteractionEnabled = false  // Disable tapping
            }
            arrowImageView.isHidden = true
            
        case .backingUp(let completed, let total, let speed):
            titleLabel.text = "Backing up \(completed) of \(total) items"
            descriptionLabel.text = String(format: "Speed: %.2f MB/sec", speed / (1024 * 1024))
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            startFrameAnimation(imageView: iconImageView, imagePrefix: "ssd_backuping_", frameCount: 10, animationDuration: 1.5)
            iconImageView.isUserInteractionEnabled = false  // Disable tapping
            
        case .completed:
            titleLabel.text = "Backup completed"
            descriptionLabel.text = "All items are backed up"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "backup_status_done")
            iconImageView.isUserInteractionEnabled = false  // Disable tapping
            
        case .failed(let error):
            titleLabel.text = "Backup failed"
            descriptionLabel.text = error?.localizedDescription ?? "An error occurred"
            descriptionLabel.isHidden = false
            updateTitleLabelCentering(false)
            iconImageView.stopAnimating()
            iconImageView.image = UIImage(named: "photos_backup_error")
            iconImageView.isUserInteractionEnabled = false  // Disable tapping
        }
    }

    // Handle icon tap event
    @objc private func handleIconTap() {
        if let statusAction = statusViewActionClosure {
            statusAction(currentBackupStatus)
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
