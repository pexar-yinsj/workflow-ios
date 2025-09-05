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
import SDWebImage

extension NSNotification.Name {
    static let videoPlayPauseStateUpdated = NSNotification.Name("videoPlayPauseStateUpdated")
    static let videoProgressUpdated = NSNotification.Name("videoProgressUpdated")
    
    static func backupPhotolistViewDidUpdate(for mediaSourceType: MediaSourceType) -> NSNotification.Name {
        switch mediaSourceType {
        case .systemAlbum:
            return NSNotification.Name("LXAlbumBackupContainerViewDidUpdateFromSystemAlbum")
        case .externalSSD:
            return NSNotification.Name("LXAlbumBackupContainerViewDidUpdateFromSSD")
        }
    }
}

extension AVPlayer {
    var isPlaying: Bool {
        return rate != 0 && error == nil
    }
}

class LXMediaPreviewCell: UICollectionViewCell, UIScrollViewDelegate {
    
    static let identifier = "LXMediaPreviewCell"
    
    private let scrollView = UIScrollView()
    private let imageView = UIImageView()
    private let gifImageView = SDAnimatedImageView()
    private let livePhotoView = PHLivePhotoView()
    private var playerLayer: AVPlayerLayer?
    private var player: AVPlayer?
    private var timeObserverToken: Any?
    
    private var videoRequestID: PHImageRequestID?
    
    // Add Video Play Controller
    var videoPlayController: LXVideoPlayController?
    private var isVideoReadyToPlay = false
    
    // Add a UIImageView for the Live Photo icon
    private let livePhotoIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "preview_backup_livephoto") // Use the appropriate image
        imageView.contentMode = .scaleAspectFit
        imageView.isHidden = true // Initially hidden
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = getLexarColor(type: .color_background0)
        setupScrollView()
        setupLivePhotoView()
        setupLivePhotoIcon()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        print("LXMediaPreviewCell deinitialized")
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
        
        gifImageView.frame = bounds
        gifImageView.contentMode = .scaleAspectFit
        gifImageView.isHidden = true
        scrollView.addSubview(gifImageView)
    }
    
    // Setup Live Photo View
    private func setupLivePhotoView() {
        livePhotoView.frame = bounds
        livePhotoView.contentMode = .scaleAspectFit
        livePhotoView.isHidden = true
        scrollView.addSubview(livePhotoView)
    }
    
    // Setup Live Photo Icon
    private func setupLivePhotoIcon() {
        addSubview(livePhotoIcon)
        
        // Add constraints for the live photo icon
        NSLayoutConstraint.activate([
            livePhotoIcon.widthAnchor.constraint(equalToConstant: 65.5),
            livePhotoIcon.heightAnchor.constraint(equalToConstant: 28),
            livePhotoIcon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            livePhotoIcon.topAnchor.constraint(equalTo: topAnchor, constant: kUIStatusBarHeight + 40 + 17)
        ])
    }
        
    // Pinch-to-zoom support
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        if livePhotoView.isHidden {
            return imageView // For normal images
        } else {
            return livePhotoView // For live photos
        }
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        if let videoRequestID = videoRequestID {
            PHImageManager.default().cancelImageRequest(videoRequestID)
            self.videoRequestID = nil
        }
        
        scrollView.setZoomScale(1.0, animated: false)
        removePlayer()
        livePhotoView.isHidden = true
        imageView.isHidden = true
        livePhotoIcon.isHidden = true // Hide the live photo icon by default
        isVideoReadyToPlay = false // 重置状态
        // Clean up videoPlayController
        videoPlayController?.removeFromSuperview()
        videoPlayController = nil
    }
    
    private func removePlayer() {
        print(message: "LXMediaPreviewCell--[removePlayer]")
        if let timeObserverToken = timeObserverToken {
            player?.removeTimeObserver(timeObserverToken)
            self.timeObserverToken = nil
        }
        NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: player?.currentItem)
        player?.currentItem?.removeObserver(self, forKeyPath: "status")
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        pauseVideo()
        player = nil
    }
    
    // Configure with PHAsset (for system photos or live photos)
    func configureWithPHAsset(_ asset: PHAsset, targetSize: CGSize) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = false
        
        LXPhotosAccess.shared?.getHighQualityImage(from: asset) {[weak self] image  in
            self?.isGIFWithAsset(asset: asset) { [self] isGif in
                if isGif {
                    self?.imageView.isHidden = true
                    self?.gifImageView.isHidden = false
                    self?.loadAndPlayGIFWithAsset(from: asset)
                } else {
                    self?.imageView.isHidden = false
                    self?.gifImageView.isHidden = true
                    self?.imageView.image = image
                }
            }
        }
        
        if asset.mediaSubtypes.contains(.photoLive) {
            // Live photo handling
            let livePhotoOptions = PHLivePhotoRequestOptions()
            livePhotoOptions.deliveryMode = .highQualityFormat
            livePhotoOptions.isNetworkAccessAllowed = true
                        
            LXPhotosAccess.shared?.getLivePhoto(from: asset, targetSize: livePhotoView.bounds.size) { [weak self] livePhoto, _ in
                guard let livePhoto = livePhoto else { return }
                self?.livePhotoView.isHidden = false
                self?.livePhotoView.livePhoto = livePhoto
                self?.livePhotoView.startPlayback(with: .full)
                self?.imageView.isHidden = true
                self?.gifImageView.isHidden = true
            }
            
            livePhotoIcon.isHidden = false
            
        } else if asset.mediaType == .image {
            // Normal photo handling
//            LXPhotosAccess.shared?.getHighQualityImage(from: asset, targetSize: targetSize) {[weak self] image  in
//                self?.imageView.isHidden = false
//                self?.imageView.image = image
//            }
            livePhotoIcon.isHidden = true
            imageView.isHidden = false
            gifImageView.isHidden = true
        } else if asset.mediaType == .video {
            // Video handling
            livePhotoIcon.isHidden = true
            configureVideo(with: asset)
        }
    }
    
    // Configure video with PHAsset
    private func configureVideo(with asset: PHAsset) {
        let options = PHVideoRequestOptions()
//        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = false
        
        // Cancel any ongoing request before making a new one
        if let videoRequestID = videoRequestID {
            PHImageManager.default().cancelImageRequest(videoRequestID)
        }
        
        LXPhotosAccess.shared?.getVideo(from: asset) { [weak self] avAsset, _, _ in
//            guard let avAsset = avAsset else { return }
//            DispatchQueue.main.async {
//                self?.setupVideoPlayer(with: avAsset)
//            }
            DispatchQueue.main.async {
                if let avAsset = avAsset {
                    // ** 视频本地存在，正常播放**
                    self?.setupVideoPlayer(with: avAsset)
                } else {
                    // ** 视频不在本地，仍然显示播放按钮**
                    print("[getVideo] avAsset 在 iCloud 上，显示播放按钮但无法播放")
                    self?.setupEmptyVideoPlayer()
                }
            }
        }
    }
    
    // 判断资源是否为 GIF 图
    private func isGIFWithAsset(asset: PHAsset, completion: @escaping (Bool) -> Void) {
        let resources = PHAssetResource.assetResources(for: asset)
        if let resource = resources.first(where: { $0.type == .photo }) {
            let fileExtension = (resource.originalFilename as NSString).pathExtension.lowercased()
            completion(fileExtension == "gif")
        } else {
            completion(false)
        }
    }
    
    // 播放 GIF 图
    private func loadAndPlayGIFWithAsset(from asset: PHAsset) {
        self.imageView.isHidden = true
        self.gifImageView.isHidden = false
        
        let options = PHImageRequestOptions()
        options.isSynchronous = false
        options.version = .original
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = false
        PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
            guard let data = data else {
                print("无法获取 GIF 数据")
                return
            }
            // 使用 SDAnimatedImage 来显示 GIF
            DispatchQueue.main.async {
                if let gifImage = SDAnimatedImage(data: data) {
                    self.gifImageView.image = gifImage
                }
            }
        }
    }
    
    /// 判断 URL 是否指向 GIF 图片
    private func isGIFWithUrl(imgUrl: URL?, completion: @escaping (Bool) -> Void) {
        // 1. 先检查 URL 后缀
        if imgUrl?.pathExtension.lowercased() == "gif" {
            completion(true)
        } else {
            completion(false)
        }
    }
    
    // 播放 GIF 图
    private func loadAndPlayGIFWithUrl(url: URL?) {
        guard let imgUrl = url else { return }
        
        self.imageView.isHidden = true
        self.gifImageView.isHidden = false
        
        // 使用 SDAnimatedImage 来显示 GIF
        DispatchQueue.main.async {
            if let gifImage = SDAnimatedImage(contentsOfFile: imgUrl.path) {
                self.gifImageView.image = gifImage
            }
        }
    }
    
    // Setup AVPlayer for videos
    private func setupVideoPlayer(with avAsset: AVAsset) {
        // Remove any existing player or player layer to avoid overlapping
        removePlayer()
        
        // Initialize AVPlayer with the provided AVAsset
        let playerItem = AVPlayerItem(asset: avAsset)
        player = AVPlayer(playerItem: playerItem)
//        player?.seek(to: .zero)
        // 精准地 seek 到起点
        player?.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
        player?.automaticallyWaitsToMinimizeStalling = false
        videoPlayController?.progressSlider.value = 0
        
        print(message: "LXMediaPreviewCell--[setupVideoPlayer]")
        // Initialize AVPlayerLayer to display the video
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.frame = bounds  // Set the frame to the cell's bounds
        playerLayer?.videoGravity = .resizeAspect  // Ensure proper video aspect ratio
        
        // Add playerLayer to the cell's layer hierarchy
        if let playerLayer = playerLayer {
            layer.addSublayer(playerLayer)
        }
        
//        addPeriodicTimeObserver()
        
        // Observer to reset player at end of video
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(videoDidReachEnd),
            name: .AVPlayerItemDidPlayToEndTime,
            object: playerItem
        )
        playerItem.addObserver(self, forKeyPath: "status", options: .new, context: nil)
        
        // Optionally auto-play the video after setting it up
//        playVideo()
        
        imageView.isHidden = true // Hide static image after loading video
        isVideoReadyToPlay = true // 视频准备好了
        
        // Initialize and add the videoPlayController to control video playback
        videoPlayController = LXVideoPlayController(frame: bounds, mediaSourceType: .systemAlbum)
        videoPlayController?.isHidden = false
        addSubview(videoPlayController!)
        
        setTimeLabelToOriginal(avPlayer: player)
        
        videoPlayController?.playPauseAction = { [weak self] isPlaying in
            if isPlaying {
                self?.playVideo()
            } else {
                self?.pauseVideo()
            }
        }
        
        videoPlayController?.progressSliderAction = { [weak self] progress in
            self?.seekVideo(to: progress)
        }
    }
    
    @objc private func videoDidReachEnd() {
        if let timeObserverToken = timeObserverToken {
            player?.removeTimeObserver(timeObserverToken)
            self.timeObserverToken = nil
        }
//        player?.seek(to: .zero)
        player?.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
        setTimeLabelToOriginal(avPlayer: player)
        videoPlayController?.progressSlider.value = 0
        videoPlayController?.setPlayPauseState(isPlaying: false)
        isVideoReadyToPlay = false
    }
    
    /// KVO 监听播放器的播放状态
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == "status" {
            if let playerItem = object as? AVPlayerItem, playerItem.status == .failed {
                print("====== AVPlayer 播放失败")
//                LXAlertView.showLXAlertView(topImageName: nil,
//                                            title: nil,
//                                            description: "file_manager_backup_source_storage_error".lx_localized(),
//                                            attributedDescription: nil,
//                                            allowBtnTitle: "ok".lx_localized(),
//                                            cancleBtnTitle: "",
//                                            allowCallback: nil,
//                                            cancleCallBack: nil)
                var description = "file_manager_backup_source_storage_error".lx_localized()
                if let urlAsset = playerItem.asset as? AVURLAsset {
                    let videoURL = urlAsset.url
                    if !FileManager.default.fileExists(atPath: videoURL.path) {
                        print("❌ 视频文件不存在：\(videoURL)")
                        description = "drive_file_deleted".lx_localized()
                    }
                }
                
                LXAlertView.showLXAlertView(
                    topImageName: nil,
                    title: nil,
                    description: description,
                    attributedDescription: nil,
                    allowBtnTitle: "ok".lx_localized(),
                    cancleBtnTitle: "",
                    allowCallback: nil,
                    cancleCallBack: nil
                )
                
            } else if let playerItem = object as? AVPlayerItem, playerItem.status == .readyToPlay {
                let duration = CMTimeGetSeconds(playerItem.duration)
                if duration.isNaN {
                    print("时长获取失败")
                } else {
                    setTimeLabelToOriginal(avPlayer: player)
                }
            }
        }
    }
    
    // 未开始播放或者播放完毕时将展示时间的两个 label 归位
    private func setTimeLabelToOriginal (avPlayer: AVPlayer?) {
        guard let item = player?.currentItem else {
            return
        }
        let totalDuration = CMTimeGetSeconds(item.duration)
        if (totalDuration > 0) {
            let totalTimeString = formatTimelabelToString(seconds: Int64(totalDuration.rounded()), useUnit: false)
            let startTimeString = totalTimeString.map { $0.isNumber ? "0" : String($0) }.joined()
            videoPlayController?.updateTime(currentTime: startTimeString, totalTime: totalTimeString)
        }
    }
 
    /// 先加载缩略图
    func addPreviewImageWithMediaItem(_ mediaItem: MediaItem, targetSize: CGSize) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = false
        
        LXExternalSSDMediaAccess.shared.generatePreviewImage(for: mediaItem, targetSize: targetSize) { [weak self] thumbnail in
            guard let self = self else { return }
            if let thumbnail = thumbnail {
                runOnMainThread {
                    self.imageView.image = thumbnail
                }
            } else {
                print("Failed to load thumbnail")
            }
        }
    }
    
    // Configure with PHAsset (for system photos or live photos)
    func configureSSDWithMediaItem(_ mediaItem: MediaItem, targetSize: CGSize) {
//        self.addPreviewImageWithMediaItem(mediaItem, targetSize: targetSize)
       
        switch mediaItem.mediaItemType {
        case .MediaItem_unknow:
            // TODO:comic
            print(message: "MediaItem_unknow")
        case .MediaItem_image:
            if let imgUrl =  mediaItem.imgUrl{
                isGIFWithUrl(imgUrl: imgUrl, completion: { [self] isGif in
                    if isGif {
                        self.imageView.isHidden = true
                        self.gifImageView.isHidden = false
                        self.loadAndPlayGIFWithUrl(url: imgUrl)
                    } else {
                        self.gifImageView.isHidden = true
                        LXExternalSSDMediaAccess.shared.getHighQualityImage(from: imgUrl) { [weak self] hdImage in
                            self?.imageView.isHidden = false
                            self?.imageView.image = hdImage
                        }
                    }
                })
                livePhotoIcon.isHidden = true
            }
        case .MediaItem_livephoto:
            // TODO:comic
            livePhotoIcon.isHidden = false
            playLivePhotoWithMediaItem(from: mediaItem)
        case .MediaItem_video:
            if let videoUrl =  mediaItem.videoUrl{
                // TODO:Comic 视频格式判断
                setupVideoPlayer(videoUrl)
            }
            livePhotoIcon.isHidden = true
        default:
            // TODO
            print(message: "default")
        }
    }
    
    // Set up AVPlayer for videos from URL
    private func setupVideoPlayer(_ url: URL) {
        // Remove any existing player or player layer to avoid overlapping
        removePlayer()
        
        // Initialize AVPlayer with the video URL
        player = AVPlayer(url: url)
//        player?.seek(to: .zero)
        player?.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
        videoPlayController?.progressSlider.value = 0
        print(message: "LXMediaPreviewCell--[setupVideoPlayer]")
        // Initialize AVPlayerLayer to display the video
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.frame = bounds  // Set the frame to the cell's bounds
        playerLayer?.videoGravity = .resizeAspect  // Ensure proper video aspect ratio
        
        // Add playerLayer to the cell's layer hierarchy
        if let playerLayer = playerLayer {
            layer.addSublayer(playerLayer)
        }
        
//        addPeriodicTimeObserver()
        
        // Add observer for end-of-video detection
        if let currentItem = player?.currentItem {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(videoDidReachEnd),
                name: .AVPlayerItemDidPlayToEndTime,
                object: currentItem
            )
            currentItem.addObserver(self, forKeyPath: "status", options: .new, context: nil)
        }
        
        // Optionally auto-play the video after setting it up
//        playVideo()
        
        self.imageView.isHidden = true
        isVideoReadyToPlay = true // 视频准备好了
        
        if videoPlayController != nil {
            videoPlayController?.removeFromSuperview()
            videoPlayController = nil
        }
                
        // Initialize and add the videoPlayController to control video playback
        videoPlayController = LXVideoPlayController(frame: bounds, mediaSourceType: .systemAlbum)
        videoPlayController?.isHidden = false
        addSubview(videoPlayController!)
        
        setTimeLabelToOriginal(avPlayer: player)
        
        videoPlayController?.playPauseAction = { [weak self] isPlaying in
            if isPlaying {
                self?.playVideo()
            } else {
                self?.pauseVideo()
            }
        }
        
        videoPlayController?.progressSliderAction = { [weak self] progress in
            self?.seekVideo(to: progress)
        }
    }
    
    // 空页面AVPlayer
    private func setupEmptyVideoPlayer() {
        removePlayer()

        // **1️⃣ 创建一个 "空" 的 AVPlayer**
        player = AVPlayer()

        if videoPlayController != nil {
            videoPlayController?.removeFromSuperview()
            videoPlayController = nil
        }
        
        // **2️⃣ 初始化 `LXVideoPlayController`，确保 UI 有播放按钮**
        videoPlayController = LXVideoPlayController(frame: bounds, mediaSourceType: .systemAlbum)
        videoPlayController?.isHidden = false
        addSubview(videoPlayController!)

        print("✅ [setupEmptyVideoPlayer] 创建空播放器，显示播放按钮")

        // **3️⃣ 处理播放按钮逻辑**
        videoPlayController?.playPauseAction = { [weak self] isPlaying in
            guard let self = self else { return }

            if isPlaying {
                print("[setupEmptyVideoPlayer] 用户点击播放，但 `avAsset` 在 iCloud 上，无法播放")
                // ✅ 这里可以触发 `PHImageManager` 下载视频
            }
            self.videoPlayController?.isPlaying = false
            
            DispatchQueue.main.async {
                // 显示自定义弹框 // TODO:[国际化]
                LXAlertView.showLXAlertView(topImageName: "connection_error",
                                            title: "app_album_unable_to_play".lx_localized(),
                                            description: "app_album_icloud_video_unable_to_play".lx_localized(),
                                            attributedDescription: nil,
                                            allowBtnTitle: "ok".lx_localized(),
                                            cancleBtnTitle: "",
                                            allowCallback: nil,
                                            cancleCallBack: nil)
            }
        }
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
                //  读取live photos失败，需要展示imge
                self.imageView.isHidden = false
                return
            }
            
            // Display the Live Photo in the PHLivePhotoView
            self.livePhotoView.isHidden = false
            self.livePhotoView.livePhoto = livePhoto
            self.livePhotoView.startPlayback(with: .full)
            self.imageView.isHidden = true // Hide static image after loading live photo
        }
    }
    
    
    func togglePlayControlView() {
        print(message: "cell-togglePlayControlView")
    }
    
    //MARK: --
    // Add periodic time observer to track video progress
    private func addPeriodicTimeObserver() {
        let interval = CMTime(seconds: 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))

        if let timeObserverToken = timeObserverToken {
            player?.removeTimeObserver(timeObserverToken)
            self.timeObserverToken = nil
        }

        // Add a new periodic time observer
        timeObserverToken = player?.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self, let currentItem = self.player?.currentItem else { return }

            let currentTime = CMTimeGetSeconds(time)
            let totalDuration = CMTimeGetSeconds(currentItem.duration)

            // Ensure totalDuration and currentTime are valid
            guard !totalDuration.isNaN, !totalDuration.isInfinite, !currentTime.isNaN else {
                return // Skip invalid time values
            }

            if totalDuration > 0 {
                let progress = Float(currentTime / totalDuration)
                // Format and send time updates
                let currentTimeString = formatTimelabelToString(seconds: Int64(currentTime.rounded()), useUnit: false)
                let totalTimeString = formatTimelabelToString(seconds: Int64(totalDuration.rounded()), useUnit: false)

                videoPlayController?.progressSlider.value = progress
                
                // Call updateTime to update the time labels
                videoPlayController?.updateTime(currentTime: currentTimeString, totalTime: totalTimeString)
            }
        }
    }
        
    // MARK: - Control Video Playback
    // 在滚动停止时，开始播放视频
    func startPlayingVideoIfReady() {
        if isVideoReadyToPlay {
            playVideo()
        }
    }
    
    func playVideo() {
        guard let player = player else { return }
        
        // 确保有声音
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
        try? AVAudioSession.sharedInstance().setActive(true)
        player.volume = 1.0
        
        addPeriodicTimeObserver()
        player.play()
        videoPlayController?.setPlayPauseState(isPlaying: true)
    }
    
    func pauseVideo() {
        player?.pause()
        videoPlayController?.setPlayPauseState(isPlaying: false)
    }
    
    func seekVideo(to progress: Float) {
        guard let duration = player?.currentItem?.duration else { return }
        let totalDuration = CMTimeGetSeconds(duration)
        let newTime = totalDuration * Double(progress)
//        player?.seek(to: CMTime(seconds: newTime, preferredTimescale: CMTimeScale(NSEC_PER_SEC)))
        let seekTime = CMTime(seconds: newTime, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        player?.seek(to: seekTime, toleranceBefore: .zero, toleranceAfter: .zero)
    }
}
