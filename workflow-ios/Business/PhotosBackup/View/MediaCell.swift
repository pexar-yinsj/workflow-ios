//
//  MediaCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/6.
//

import UIKit

class MediaCell: UICollectionViewCell {
    
    var backuplist: Bool = false
    
    private let backupStatus: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.isHidden = true
        return imageView
    }()
    
    private let selectionIndicator: UIImageView = {
        let imageView = UIImageView()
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
    
    private func creatSubviews() {
        contentView.addSubview(imageView)
        contentView.addSubview(selectionIndicator)
        contentView.addSubview(livephoto)
        contentView.addSubview(backupStatus)
        contentView.addSubview(durationBg)
        durationBg.addSubview(durationLabel)
        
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
    
    func configure(listType: PhotosListType, mediaItem: MediaItem, targetSize: CGSize, desUrl: URL) {
        
        backupStatus.isHidden = true
        selectionIndicator.isHidden = true
        durationLabel.isHidden = true
        durationBg.isHidden = true
        livephoto.isHidden = true
        
        if listType == .drive {
            if desUrl.startAccessingSecurityScopedResource() {
                defer {
                    desUrl.stopAccessingSecurityScopedResource()
                }
                
                if let url = mediaItem.imgUrl {
                    if let vUrl = mediaItem.videoUrl {
                        runOnMainThread {
                            fetchAssetThumbnailCachingManager().fetchImageUrlThumbnail(from: url, targetSize: targetSize, completion: { image in
                                runOnMainThread {
                                    self.imageView.image = image
                                    self.livephoto.isHidden = false
                                }
                            })
                        }
                    }
                    
                    checkUrlType(url: url) { type in
                        if type == .MediaItem_image {
                            fetchAssetThumbnailCachingManager().fetchImageUrlThumbnail(from: url, targetSize: targetSize, completion: { image in
                                runOnMainThread {
                                    self.imageView.image = image
                                }
                            })
                        }
                        
                        if type == .MediaItem_video {
                            fetchAssetThumbnailCachingManager().fetchVideoUrlThumbnail(for: url, targetSize: targetSize) { image in
                                runOnMainThread {
                                    self.imageView.image = image
                                    self.durationBg.isHidden = false
                                    self.durationLabel.isHidden = false
                                    self.durationLabel.text = formatSecondsToString(seconds: Int64(mediaItem.asset?.duration ?? 0), useUnit: false)
                                }
                            }
                        }
                    }
                    
                    
                }
            }
        }
        if listType == .phone {
            if let asset = mediaItem.asset {
                let type = LXPhotosAccess.getAssetType(asset: asset)
                if type == .MediaItem_image {
                    fetchAssetThumbnailCachingManager().fetchImageAssetThumbnail(for: asset, targetSize: targetSize) { image in
                        runOnMainThread {
                            self.imageView.image = image
                        }
                    }
                }
                if type == .MediaItem_video {
                    fetchAssetThumbnailCachingManager().fetchVideoAssetThumbnail(for: asset, targetSize: targetSize) { image in
                        runOnMainThread {
                            self.imageView.image = image
                        }
                    }
                    
                    durationBg.isHidden = false
                    durationLabel.isHidden = false
                    durationLabel.text = formatSecondsToString(seconds: Int64(asset.duration), useUnit: false)
                }
                
                if type == .MediaItem_livephoto {
                    livephoto.isHidden = false
                    fetchAssetThumbnailCachingManager().fetchLivePhotoThumbnail(for: asset, targetSize: targetSize) { image in
                        runOnMainThread {
                            self.imageView.image = image
                        }
                    }
                }
            }
        }
        
        selectionIndicator.isHidden = !mediaItem.isSelected
        
        if backuplist {
            backupStatus.isHidden = false
            selectionIndicator.isHidden = true
            durationLabel.isHidden = true
            durationBg.isHidden = true
            livephoto.isHidden = true
        }
    }
    
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        creatSubviews()
    }
    
}
