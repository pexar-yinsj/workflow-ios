//
//  LXMediaPreviewCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/21.
//

import UIKit
import Photos
import AVKit
import PhotosUI

class LXMediaPreviewCell: UICollectionViewCell, UIScrollViewDelegate {
    
    static let identifier = "LXMediaPreviewCell"
    
    private let scrollView = UIScrollView()
    private let imageView = UIImageView()
    private let livePhotoView = PHLivePhotoView()
    private var playerLayer: AVPlayerLayer?
    private var player: AVPlayer?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupScrollView()
        setupLivePhotoView()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // Setup scroll view for zooming (used for images and live photos)
    private func setupScrollView() {
        scrollView.frame = bounds
        scrollView.minimumZoomScale = 1.0
        scrollView.maximumZoomScale = 4.0
        scrollView.delegate = self
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        addSubview(scrollView)
        
        imageView.frame = bounds
        imageView.contentMode = .scaleAspectFit
        scrollView.addSubview(imageView)
    }
    
    // Setup Live Photo View
    private func setupLivePhotoView() {
        livePhotoView.frame = bounds
        livePhotoView.contentMode = .scaleAspectFit
        livePhotoView.isHidden = true
        scrollView.addSubview(livePhotoView)
    }
        
    // Pinch-to-zoom support
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        if livePhotoView.isHidden {
            return imageView // For normal images
        } else {
            return livePhotoView // For live photos
        }
    }
    
    // Reset zoom scale when cell is reused
    override func prepareForReuse() {
        super.prepareForReuse()
        scrollView.setZoomScale(1.0, animated: false)
        playerLayer?.removeFromSuperlayer() // Remove any existing video player
        playerLayer = nil
        player?.pause()
        player = nil
        livePhotoView.isHidden = true
        imageView.isHidden = true
    }
    
    // Configure with PHAsset (for system photos or live photos)
    func configureWithPHAsset(_ asset: PHAsset, targetSize: CGSize) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        
        if asset.mediaSubtypes.contains(.photoLive) {
            // Live photo handling
            let livePhotoOptions = PHLivePhotoRequestOptions()
            livePhotoOptions.deliveryMode = .highQualityFormat
            livePhotoOptions.isNetworkAccessAllowed = true
                        
            LXPhotosAccess.shared.getLivePhoto(from: asset, targetSize: livePhotoView.bounds.size) { [weak self] livePhoto, _ in
                guard let livePhoto = livePhoto else { return }
                self?.livePhotoView.isHidden = false
                self?.livePhotoView.livePhoto = livePhoto
                self?.livePhotoView.startPlayback(with: .full)
            }
            
        } else if asset.mediaType == .image {
            // Normal photo handling
            LXPhotosAccess.shared.getHighQualityImage(from: asset, targetSize: targetSize) {[weak self] image  in
                self?.imageView.isHidden = false
                self?.imageView.image = image
            }
        } else if asset.mediaType == .video {
            // Video handling
            configureVideo(with: asset)
        
        }
    }
    
    // Configure video with PHAsset
    private func configureVideo(with asset: PHAsset) {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .automatic
        
        LXPhotosAccess.shared.getVideo(from: asset) { [weak self] avAsset, _, _ in
            guard let avAsset = avAsset else { return }
            DispatchQueue.main.async {
                self?.setupVideoPlayer(with: avAsset)
            }
        }
    }
    
    // Setup AVPlayer for videos
    private func setupVideoPlayer(with avAsset: AVAsset) {
        let playerItem = AVPlayerItem(asset: avAsset)
        player = AVPlayer(playerItem: playerItem)
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.frame = bounds
        playerLayer?.videoGravity = .resizeAspect
        if let playerLayer = playerLayer {
            layer.addSublayer(playerLayer)
        }
        player?.play()
    }
    
    // Configure with SSD URL (for external SSD photos or videos)
//    func configureWithSSDURL(_ url: URL) {
//        if url.pathExtension.lowercased() == "mp4" { // Assuming video file
//            setupVideoPlayer(url)
//        } else { // Assuming image file
//            imageView.isHidden = false
//            imageView.image = UIImage(contentsOfFile: url.path)
//        }
//    }
//    
    
    // Configure with PHAsset (for system photos or live photos)
    func configureSSDWithMediaItem(_ mediaItem: MediaItem, targetSize: CGSize) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        
        switch mediaItem.mediaItemType {
        case .MediaItem_unknow:
            // TODO:comic
            print(message: "MediaItem_unknow")
        case .MediaItem_image:
            if let imgUrl =  mediaItem.imgUrl{
                LXExternalSSDMediaAccess.shared.getHighQualityImage(from: imgUrl) { [weak self] hdImage in
                    self?.imageView.isHidden = false
                    self?.imageView.image = hdImage
                }
            }
        case .MediaItem_livephoto:
            // TODO:comic
            playLivePhotoWithMediaItem(from: mediaItem)
        case .MediaItem_video:
            if let videoUrl =  mediaItem.videoUrl{
                // TODO:Comic 视频格式判断
                setupVideoPlayer(videoUrl)
            }
        default:
            // TODO
            print(message: "default")
        }
    }
    
    // Set up AVPlayer for SSD video
    private func setupVideoPlayer(_ url: URL) {
        let player = AVPlayer(url: url)
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.frame = bounds
        playerLayer?.videoGravity = .resizeAspect
        if let layer = playerLayer {
            self.layer.addSublayer(layer)
        }
        player.play()
    }
    
    func playLivePhotoWithMediaItem(from mediaItem: MediaItem) {
        guard let imgUrl = mediaItem.imgUrl, let videoUrl = mediaItem.videoUrl else {
            print("Invalid media item")
            // TODO:Comic 读取live photos失败，需要展示imge
            return
        }
        
        let resources = [
            imgUrl, // Image component URL
            videoUrl // Video component URL
        ]
        
        // Request a PHLivePhoto from the provided image and video file URLs
        PHLivePhoto.request(withResourceFileURLs: resources, placeholderImage: nil, targetSize: self.bounds.size, contentMode: .aspectFit) { livePhoto, info in
            guard let livePhoto = livePhoto else {
                print("Failed to load Live Photo")
                // TODO:Comic 读取live photos失败，需要展示imge
                return
            }
            
            // Display the Live Photo in the PHLivePhotoView
            self.livePhotoView.isHidden = false
            self.livePhotoView.livePhoto = livePhoto
            self.livePhotoView.startPlayback(with: .full)
        }
    }
    
    
    func togglePlayControlView() {
        print(message: "cell-togglePlayControlView")
    }
}
