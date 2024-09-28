//
//  PhotosBackupStatusView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/3.
//

import UIKit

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


enum PhotosBackupViewStatus {
    case idle
    case checking
    case backingUp(completed: Int, total: Int, speed: Double)
    case completed
    case failed(error: Error?)
}

class PhotosBackupStatusView: UIView {
    
    var statusViewActionClosure: ((PhotosBackupViewStatus) -> Void)?
    
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let arrowImageView = UIImageView()

    private var currentBackupStatus: PhotosBackupViewStatus = .idle {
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
                
        addSubview(iconImageView)
        addSubview(titleLabel)
        addSubview(descriptionLabel)
        addSubview(arrowImageView)
        
        iconImageView.snp.makeConstraints { make in
            make.left.equalTo(16)
            make.centerY.equalTo(self.snp.centerY)
            make.width.height.equalTo(24)
        }
        
        arrowImageView.snp.makeConstraints { make in
            make.right.equalTo(-16)
            make.centerY.equalTo(self.snp.centerY)
            make.width.height.equalTo(24)
        }
        
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(iconImageView.snp.right).offset(12)
            make.top.equalTo(12)
            make.right.equalTo(arrowImageView.snp.left).offset(-12)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.left.equalTo(iconImageView.snp.right).offset(12)
            make.top.equalTo(titleLabel.snp.bottom).offset(4)
            make.right.equalTo(arrowImageView.snp.left).offset(-12)
            make.bottom.equalTo(-12)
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
            iconImageView.image = UIImage(named: "photos_backup_clockwise")
        case .checking:
            titleLabel.text = "Checking for new items..."
            descriptionLabel.text = ""
            iconImageView.image = UIImage(named: "photos_backup_checking")
        case .backingUp(let completed, let total, let speed):
            titleLabel.text = "Backing up \(completed) of \(total) items"
            descriptionLabel.text = String(format: "Speed: %.2f MB/sec", speed / (1024 * 1024))
            iconImageView.image = UIImage(named: "photos_backup_clockwise")
        case .completed:
            titleLabel.text = "Backup completed"
            descriptionLabel.text = "All items are backed up"
            iconImageView.image = UIImage(named: "photos_backup_complete")
        case .failed(let error):
            titleLabel.text = "Backup failed"
            descriptionLabel.text = error?.localizedDescription ?? "An error occurred"
            iconImageView.image = UIImage(named: "photos_backup_error")
        }
    }
}
