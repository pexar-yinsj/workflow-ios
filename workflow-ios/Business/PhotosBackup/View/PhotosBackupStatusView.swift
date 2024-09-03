//
//  PhotosBackupStatusView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/3.
//

import UIKit

enum BackupState {
    case itemsToBackUp(itemCount: Int)
    case itemsRemaining(itemCount: Int)
    case backingUp(itemsLeft: Int)
    case newItemsChecking
    case noNewItems
}

class PhotosBackupStatusView: UIView {
    
    var statusViewActionClosure: (() -> Void)?
    
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let arrowImageView = UIImageView()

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
    
    public func configure(with state: BackupState) {
        switch state {
        case .itemsToBackUp(let itemCount):
            iconImageView.image = UIImage(named: "photos_backup_clockwise")
            titleLabel.text = "\(itemCount) items to back up"
            descriptionLabel.text = "Tap the backup button for backup"
            arrowImageView.image = UIImage(named: "chevron_right")
            break
        case .itemsRemaining(let itemCount):
            iconImageView.image = UIImage(named: "photos_backup_clockwise")
            titleLabel.text = "\(itemCount) items remaining"
            descriptionLabel.text = "Failed to back up, Insufficient Drive Space"
            arrowImageView.image = UIImage(named: "chevron_right")
            break
        case .backingUp(let itemsLeft):
            iconImageView.image = UIImage(named: "photos_backup_clockwise")
            titleLabel.text = "Backing up, \(itemsLeft) items left"
            descriptionLabel.text = ""
            arrowImageView.image = UIImage(named: "chevron_right")
            descriptionLabel.snp.updateConstraints { make in
                make.top.equalTo(titleLabel.snp.bottom)
            }
            break
        case .newItemsChecking:
            iconImageView.image = UIImage(named: "photos_backup_checking")
            titleLabel.text = "New items checking"
            descriptionLabel.text = ""
            arrowImageView.image = UIImage(named: "")
            descriptionLabel.snp.updateConstraints { make in
                make.top.equalTo(titleLabel.snp.bottom)
            }
            break
        case .noNewItems:
            iconImageView.image = UIImage(named: "photos_backup_nonew")
            titleLabel.text = "No new items to backup"
            descriptionLabel.text = ""
            arrowImageView.image = UIImage(named: "")
            descriptionLabel.snp.updateConstraints { make in
                make.top.equalTo(titleLabel.snp.bottom)
            }
            break
        }
    }
}
