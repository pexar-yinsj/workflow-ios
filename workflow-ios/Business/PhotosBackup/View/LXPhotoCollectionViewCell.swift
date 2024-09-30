//
//  LXPhotoCollectionViewCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import Foundation
import UIKit
import AVFoundation

class LXPhotoCollectionViewCell: UICollectionViewCell {
    
    var backuplist: Bool = false
    var isSelectable: Bool = false {
           didSet {
               selectionIndicator.isHidden = !isSelectable
           }
       }
    
//    var isSelectedItem: Bool = false {
//        didSet {
//            selectionIndicator.image = isSelectedItem ? UIImage(named: "cell_choose_selected") : UIImage(named: "cell_choose_normal")
//        }
//    }
    
    private let backupStatus: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.isHidden = true
        return imageView
    }()
    
    private let selectionIndicator: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "cell_choose_normal")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    private let durationLabel: UILabel = {
        let label = UILabel()
        label.textColor = getLexarColor(type: .color_card0)
        label.font = getLexarFont(type: .font_body_regular4)
        label.textAlignment = .right
        label.isHidden = true // 默认隐藏，只有视频时显示
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let durationBg: UIView = {
        let bg = UIView()
        bg.backgroundColor = .colorWith(hexString: "#000000", alpha: 0.65)
        bg.layer.cornerRadius = 4
        bg.isHidden = true
        return bg
    }()
    
    private let livephoto: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "type_livephoto"))
        imageView.contentMode = .scaleAspectFit
        imageView.isHidden = true // 默认隐藏，只有Live Photo时 显示
        return imageView
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        creatSubviews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        creatSubviews()
    }
    
    private func creatSubviews() {
        contentView.addSubview(imageView)
        contentView.addSubview(livephoto)
        contentView.addSubview(backupStatus)
        contentView.addSubview(durationBg)
        durationBg.addSubview(durationLabel)
        contentView.addSubview(selectionIndicator)
        
        imageView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        selectionIndicator.snp.makeConstraints { make in
            make.left.top.equalTo(4)
            make.size.equalTo(CGSize(width: 19, height: 19))
        }
        durationBg.snp.makeConstraints { make in
            make.right.bottom.equalTo(-4)
            make.height.equalTo(16)
        }
        durationLabel.snp.makeConstraints { make in
            make.left.equalTo(4)
            make.right.equalTo(-4)
            make.top.bottom.equalTo(0)
        }
        
        livephoto.snp.makeConstraints { make in
            make.right.bottom.equalTo(-4)
        }
        
        backupStatus.snp.makeConstraints { make in
            make.top.equalTo(4)
            make.right.equalTo(-4)
            make.size.equalTo(CGSize(width: 19, height: 19))
        }
    }
    
    func configureMedia(mediaItem: MediaItem, targetSize: CGSize, desUrl: URL) {
        
        // If selection mode is active, show the selection indicator
//        selectionIndicator.isHidden = !isSelectable || !mediaItem.isSelected
        
        backupStatus.isHidden = true
//        selectionIndicator.isHidden = true
        durationLabel.isHidden = true
        durationBg.isHidden = true
        livephoto.isHidden = true


        if let asset = mediaItem.asset {
            let type =  LXPhotosAccess.getAssetType(asset: asset)
            LXPhotosAccess.shared.getThumbnailImage(from: asset, targetSize: targetSize) { image in
                self.imageView.image = image
            }
            
            // TODO:Comic
            switch type {
            case .MediaItem_unknow:
                break
//                print("Unknown media type")
            case .MediaItem_image:
                break
//                print("Handle image processing")
            case .MediaItem_livephoto:
//                print("Handle live photo processing")
                livephoto.isHidden = false
            case .MediaItem_video:
//                print("Handle video processing")
                durationBg.isHidden = false
                durationLabel.isHidden = false
                durationLabel.text = formatSecondsToString(seconds: Int64(asset.duration), useUnit: false)
            case .MediaItem_audio:
                break
//                print("Handle audio processing")
            default:
                break
            }
       
        }

//        selectionIndicator.isHidden = !mediaItem.isSelected
        
        if backuplist {
            backupStatus.isHidden = false
//            selectionIndicator.isHidden = true
            durationLabel.isHidden = true
            durationBg.isHidden = true
            livephoto.isHidden = true
        }
    }
    
    // External SSD展示
    func configureExternalMedia(mediaItem: MediaItem, targetSize: CGSize, desUrl: URL) {
        
        // If selection mode is active, show the selection indicator
//        selectionIndicator.isHidden = !isSelectable || !mediaItem.isSelected
        
        // Hide all UI elements initially
        backupStatus.isHidden = true
//        selectionIndicator.isHidden = true
        durationLabel.isHidden = true
        durationBg.isHidden = true
        livephoto.isHidden = true

        // Load thumbnail for external media
        LXExternalSSDMediaAccess.shared.loadThumbnail(from: mediaItem, targetSize: targetSize) { [weak self] thumbnail in
            guard let self = self else { return }
            if let thumbnail = thumbnail {
                self.imageView.image = thumbnail
            } else {
                print("Failed to load thumbnail")
            }
        }

        // Handle different media types
        switch mediaItem.mediaItemType {
        case .MediaItem_unknow: 
            break
//            print("Unknown media type")
            
        case .MediaItem_image: 
            break
//            print("Handle image processing")
            
        case .MediaItem_livephoto:
//            print("Handle live photo processing")
            livephoto.isHidden = false
            
        case .MediaItem_video:
//            print("Handle video processing")
            durationBg.isHidden = false
            durationLabel.isHidden = false
            // Set video duration (use appropriate duration value from the media item)
            // TODO:Comic
            durationLabel.text = "00:00"
            
            if let videoUrl = mediaItem.videoUrl {
                let asset = AVAsset(url: videoUrl)
                // TODO:Comic 将时间保存回mediaItem ，减少系统计算时间
                Task {
                    do {
                        let time = try await asset.load(.duration)
                        let duration = CMTimeGetSeconds(time)
//                        print("Video duration: \(duration) seconds")
                        durationLabel.text = formatSecondsToString(seconds: Int64(duration), useUnit: false)
                    } catch {
                        print("Failed to load duration: \(error)")
                    }
                }
            }

        case .MediaItem_audio:
            break
            //print("Handle audio processing")
            
        default:
            break
        }

        // Handle selection state
//        selectionIndicator.isHidden = !mediaItem.isSelected

        // If backuplist is active, adjust the visibility of certain elements
        if backuplist {
            backupStatus.isHidden = false
//            selectionIndicator.isHidden = true
            durationLabel.isHidden = true
            durationBg.isHidden = true
            livephoto.isHidden = true
        }
    }
    
    // Update the selection mode and update selection image
    func updateSelectionMode(isSelectable: Bool) {
        self.isSelectable = isSelectable
//        selectionIndicator.image = isSelectedItem ? UIImage(named: "cell_choose_selected") : UIImage(named: "cell_choose_normal")
    }
    
    func updateSelection(isSelected: Bool) {
        if isSelected {
            selectionIndicator.image = UIImage(named: "cell_choose_selected")
        } else {
            selectionIndicator.image = UIImage(named: "cell_choose_normal")
        }
    }
    
    override var isSelected: Bool {
        didSet {
            updateSelection(isSelected: isSelected)
        }
    }
}
