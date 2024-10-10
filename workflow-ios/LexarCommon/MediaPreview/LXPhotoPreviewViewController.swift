//
//  LXPhotoPreviewViewController.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/21.
//

import UIKit
import Photos
import AVKit

// Enum for source type
enum MediaSourceType {
    case systemAlbum
    case externalSSD
}

class LXPhotoPreviewViewController: LexarViewController, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UIGestureRecognizerDelegate {
    
    var mediaSourceType: MediaSourceType = .systemAlbum
    var initialIndex: IndexPath = IndexPath()
    var mediaSections: [MediaSection] = []
    
    private var videoPlayController: LXVideoPlayController!
    private var currentPlayingCell: LXMediaPreviewCell?
    private var currentPlayingMediaItem: MediaItem?
    
    private var topMaskView: UIView!
    
    // CollectionView for browsing media
    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.itemSize = view.bounds.size
        layout.minimumLineSpacing = 0
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.isPagingEnabled = true
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(LXMediaPreviewCell.self, forCellWithReuseIdentifier: LXMediaPreviewCell.identifier)
        return collectionView
    }()
    
    init(mediaSourceType: MediaSourceType, mediaSections: [MediaSection] = [], initialIndex: IndexPath) {
        self.mediaSourceType = mediaSourceType
        self.mediaSections = mediaSections
        self.initialIndex = initialIndex
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Register for video play/pause state updates
        NotificationCenter.default.addObserver(self, selector: #selector(handlePlayPauseStateUpdate(_:)), name: .videoPlayPauseStateUpdated, object: nil)
        
        // Register for video progress updates
        NotificationCenter.default.addObserver(self, selector: #selector(handleVideoProgressUpdate(_:)), name: .videoProgressUpdated, object: nil)
        
        // Create a topMaskView with a white background
        topMaskView = UIView()
        topMaskView.backgroundColor = .white
        view.addSubview(topMaskView)
        
        view.backgroundColor = .black
        titleView.leftBarType = .l_back_title
        titleView.backgroundColor = .white
        view.addSubview(titleView)
        
        // Set the frame of topMaskView to align with titleView
        topMaskView.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: titleView.frame.maxY)

        setupUI()
        
        // Add tap gesture to hide/show topBar, bottomBar, and playPauseButton
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(toggleUIElements))
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
        
        // Scroll to initial index
        let indexPath = initialIndex
        DispatchQueue.main.async {
            self.collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
            self.updateTitleForIndexPath(indexPath)
        }
    }
    
    deinit {
        // Remove observers
        NotificationCenter.default.removeObserver(self, name: .videoPlayPauseStateUpdated, object: nil)
        NotificationCenter.default.removeObserver(self, name: .videoProgressUpdated, object: nil)
    }
    
    private func setupUI() {
        view.addSubview(collectionView)
        collectionView.frame = CGRect(
            x: 0,
            y: titleView.frame.maxY,
            width: view.bounds.width,
            height: view.bounds.height - titleView.frame.maxY - 98
        )
        setupVideoPlayController()
        view.bringSubviewToFront(titleView)
    }
    
    private func setupVideoPlayController() {
        videoPlayController = LXVideoPlayController(frame: CGRect.zero,mediaSourceType: mediaSourceType)
        view.addSubview(videoPlayController)
        videoPlayController.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            videoPlayController.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            videoPlayController.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            videoPlayController.topAnchor.constraint(equalTo: view.topAnchor),
            videoPlayController.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        videoPlayController.isHidden = false  // Initially hidden
        
        videoPlayController.playPauseAction = { [weak self] isPlaying in
            if isPlaying {
                self?.currentPlayingCell?.playVideo() // Notify the cell to play video
            } else {
                self?.currentPlayingCell?.pauseVideo() // Notify the cell to pause video
            }
        }
        
        videoPlayController.progressSliderAction = { [weak self] progress in
            self?.currentPlayingCell?.seekVideo(to: progress) // Notify the cell to seek video
        }
        
        videoPlayController.saveAction = { [weak self] in
            self?.saveMedia()
        }
        
        videoPlayController.deleteAction = { [weak self] in
            self?.deleteMedia()
        }
        
        videoPlayController.backupAction = { [weak self] in
            self?.backupMedia()
        }
    }
    
    private func saveMedia() {
        print("Save media")
    }
    
    private func deleteMedia() {
        print("Delete media")
    }
    
    private func backupMedia() {
        print("Backup media")
    }
    
    // Toggle UI elements visibility
    @objc private func toggleUIElements() {
        let isHidden = titleView.isHidden
        titleView.isHidden = !isHidden
        topMaskView.isHidden = !isHidden
        videoPlayController.isHidden = !isHidden
    }
    
    private func updateTitleForIndexPath(_ indexPath: IndexPath) {
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        currentPlayingMediaItem = mediaItem
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        titleView.title = dateFormatter.string(from: mediaItem.creationDate)
        
        // Hide video controls if media is not a video
        if mediaItem.mediaItemType != .MediaItem_video {
            videoPlayController.setVideoControlsHidden(true)
        } else {
            videoPlayController.setVideoControlsHidden(false)
        }
    }
    
    // MARK: - UICollectionView DataSource
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return mediaSections.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mediaSections[section].items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LXMediaPreviewCell.identifier, for: indexPath) as! LXMediaPreviewCell
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        
        if mediaSourceType == .systemAlbum {
            cell.configureWithPHAsset(mediaItem.asset!, targetSize: collectionView.size)
        } else if mediaSourceType == .externalSSD {
            cell.configureSSDWithMediaItem(mediaItem, targetSize: collectionView.size)
        }
        
        // Keep reference to the cell that is playing the video
        currentPlayingCell = cell
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return collectionView.bounds.size
    }
    
    // Update title when scrolling
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
        if let visibleIndexPath = visibleIndexPaths.first {
            updateTitleForIndexPath(visibleIndexPath)
        }
    }
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if touch.view?.isDescendant(of: titleView) == true {
            return false
        }
        return true
    }
    
    @objc private func handleVideoProgressUpdate(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let progress = userInfo["progress"] as? Float,
              let currentTime = userInfo["currentTime"] as? String,
              let totalTime = userInfo["totalTime"] as? String else { return }
        
        // Update the progress slider in the videoPlayController
        videoPlayController.progressSlider.value = progress
        
        // Call updateTime to update the time labels
        videoPlayController.updateTime(currentTime: currentTime, totalTime: totalTime)
    }
    
    @objc private func handlePlayPauseStateUpdate(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let isPlaying = userInfo["isPlaying"] as? Bool else { return }
        
        // Update the play/pause button state
        videoPlayController.setPlayPauseState(isPlaying: isPlaying)
    }
}
