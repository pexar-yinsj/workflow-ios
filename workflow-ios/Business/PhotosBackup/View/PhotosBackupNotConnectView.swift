//
//  PhotosBackupNotConnectView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/30.
//

import UIKit
import AVKit

class PhotosBackupNotConnectView: UIView {
    
    var diskConnectedClosure: (() -> Void)?
    var refreshClosure: (() -> Void)?
    var changeDriveClosure: (() -> Void)?
    
    // 属性：备份主文件夹名称
    private var backupMainFolderName: String? {
        didSet {
            // 更新 titleLabel 文本
            titleLabel.text = "\(backupMainFolderName ?? "Drive") Not Detected"
        }
    }
    
    // 设置磁盘信息，更新 titleLabel
    public var diskInfo: LexarDiskInfo! {
        didSet {
            titleLabel.text = diskInfo.diskName + " Not Detected"
        }
    }
    
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    
    private lazy var videoView: UIView = {
        let view = UIView()
        return view
    }()
    
    private lazy var titleLabel: UILabel = {
        let title = UILabel()
        title.text = "“Drive” Not Detected"
        title.textColor = getLexarColor(type: .color_text0)
        title.font = getLexarFont(type: .font_heading5)
        title.textAlignment = .center
        return title
    }()
    
    private lazy var reasonLabel: LXClickableLabel = {
        let label = LXClickableLabel(frame: .zero, fullText: """
            1.Connect your external drive, and tap “Refresh”.
            2.Tap Change Drive if you want to select a different drive for backing up your photos.
            """, clickableText: "Change Drive")
        label.textColor = getLexarColor(type: .color_guide_title)
        label.font = getLexarFont(type: .font_body_regular2)
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var refreshButton: UIButton = {
        let btn = getLexarPriaryButton(title: "Retry", sizeType: .s_large)
        btn.isEnabled = true
        btn.addTarget(self, action: #selector(refreshAction), for: .touchUpInside)
        return btn
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
        setupVideoPlayer()
        
        // 初始化 backupMainFolderName 值
        backupMainFolderName = getLastBackupDriveName()
        // 强制更新 titleLabel 文本
           updateTitleLabel()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
        setupVideoPlayer()
        
        // 初始化 backupMainFolderName 值
        backupMainFolderName = getLastBackupDriveName()
        // 强制更新 titleLabel 文本
           updateTitleLabel()
    }
    
    // 新增方法来手动更新 titleLabel
    private func updateTitleLabel() {
        titleLabel.text = "“\(backupMainFolderName ?? "Drive")” Not Detected"
    }
    
    private func createSubViews() {
        self.backgroundColor = .white
        addSubview(videoView)
        addSubview(titleLabel)
        addSubview(reasonLabel)
        addSubview(refreshButton)
        
        reasonLabel.onTextTapped = {
            print("Clickable text was tapped")
            if let changeDrive = self.changeDriveClosure {
                changeDrive()
            }
        }
        
        // Layout constraints for videoView (video)
        videoView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(64)
            make.width.equalTo(345)
            make.height.equalTo(222) // Preserve aspect ratio of 345*222
        }
        
        titleLabel.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(videoView.snp.bottom).offset(24)
            make.height.equalTo(25)
        }
        
        reasonLabel.snp.makeConstraints { make in
            make.left.equalTo(36)
            make.right.equalTo(-36)
            make.top.equalTo(titleLabel.snp.bottom).offset(16)
        }
        
        refreshButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }
    }
    
    // MARK: - 获取备份主文件夹名称
    private func getLastBackupDriveName() -> String? {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.string(forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
    }
    
    @objc func refreshAction() {
        if let refresh = refreshClosure {
            refresh()
        }
    }
    
    // MARK: - Layout subviews
    override func layoutSubviews() {
        super.layoutSubviews()
        // Update the playerLayer frame based on videoView's current bounds
        playerLayer?.frame = videoView.bounds
        
        reasonLabel.setupLabel()
    }
    
    private func setupVideoPlayer() {
        // Configure video player
        guard let path = Bundle.main.path(forResource: "connect_drive_guide_new", ofType: "mov") else {
            print("Video file not found")
            return
        }
        
        let videoURL = URL(fileURLWithPath: path)
        let playerItem = AVPlayerItem(url: videoURL)
        
        // Preload video to avoid lag
        playerItem.preferredForwardBufferDuration = TimeInterval(1.0)  // 设置提前加载的缓冲时长
        
        player = AVPlayer(playerItem: playerItem)
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.videoGravity = .resizeAspect
        playerLayer?.backgroundColor = UIColor.clear.cgColor
        playerLayer?.isOpaque = false
        
        // Add playerLayer to the videoView
        if let playerLayer = playerLayer {
            videoView.layer.addSublayer(playerLayer)
            playerLayer.frame = videoView.bounds
        }
        
        // Start video player and enable loop
        player?.play()
        player?.actionAtItemEnd = .none
        
        NotificationCenter.default.addObserver(self, selector: #selector(restartVideo), name: .AVPlayerItemDidPlayToEndTime, object: player?.currentItem)
    }
        
    @objc private func restartVideo() {
        // Use seek with tolerance to make the transition smoother
        let tolerance: CMTime = CMTime(seconds: 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        
        // Delay 0.5 seconds before restarting the video
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.player?.seek(to: CMTime.zero, toleranceBefore: tolerance, toleranceAfter: tolerance, completionHandler: { [weak self] _ in
                self?.player?.play()
            })
        }
    }
    
    // MARK: - Clean up video resources when the view is removed or deallocated
    private func cleanupVideoResources() {
        // Stop the video playback
        player?.pause()
        playerLayer?.removeFromSuperlayer() // Remove the player layer from the view
        player = nil // Release the AVPlayer
        playerLayer = nil // Release the AVPlayerLayer
    }
    
    deinit {
        // Remove observer and clean up resources when the view is deallocated
        NotificationCenter.default.removeObserver(self)
        cleanupVideoResources()
    }
    
    // Call this method when removing the view manually
    func removeFromSuperviewAndCleanup() {
        // Clean up resources before removing the view
        cleanupVideoResources()
        self.removeFromSuperview()
    }
}
