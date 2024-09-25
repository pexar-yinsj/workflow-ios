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

class LXPhotoPreviewViewController: LexarViewController, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout,UIGestureRecognizerDelegate {
    
    // Properties to hold the data source type, and the initial index to be displayed
    var mediaSourceType: MediaSourceType = .systemAlbum
    var initialIndex: IndexPath = IndexPath()
    
    // Data sources
//    var photoAssets: [PHAsset] = [] // System album assets
//    var ssdMediaURLs: [URL] = []    // External SSD media URLs (image, video)
    
    var mediaSections: [MediaSection] = []
    
    private var videoPlayController: LXVideoPlayController!
    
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
        collectionView.register(LXMediaPreviewCell.self, forCellWithReuseIdentifier: "LXMediaPreviewCell")
        return collectionView
    }()
        
    // Custom initializer to pass data and set the initial index
    init(mediaSourceType: MediaSourceType, mediaSections: [MediaSection] = [], ssdMediaURLs: [URL] = [], initialIndex: IndexPath) {
        self.mediaSourceType = mediaSourceType
        self.mediaSections = mediaSections
//        self.ssdMediaURLs = ssdMediaURLs
        self.initialIndex = initialIndex
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        titleView.leftBarType = .l_back_title
        titleView.title = "Backup Photos Backup"
        view.addSubview(titleView)
        
        setupUI()
        
        // Add tap gesture to hide/show topBar, bottomBar, and playPauseButton
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(toggleUIElements))
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
        
        let indexPath = initialIndex
        DispatchQueue.main.async {
            self.collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
        }
    }
    
    private func setupUI() {
        view.addSubview(collectionView)
        view.sendSubviewToBack(collectionView)
        collectionView.frame = view.bounds
        setupVideoPlayController()
        
        view.bringSubviewToFront(titleView)
    }
    
    private func setupVideoPlayController() {
        videoPlayController = LXVideoPlayController(frame: CGRect.zero)
        view.addSubview(videoPlayController)
        videoPlayController.translatesAutoresizingMaskIntoConstraints = false
        
        // Add constraints to make videoPlayController the same size as the view
        NSLayoutConstraint.activate([
            videoPlayController.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            videoPlayController.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            videoPlayController.topAnchor.constraint(equalTo: view.topAnchor),
            videoPlayController.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        videoPlayController.isHidden = true  // Initially hidden
        
        // Set button actions
        videoPlayController.playPauseAction = { [weak self] isPlaying in
            if isPlaying {
                self?.playVideo()
            } else {
                self?.pauseVideo()
            }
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
    
    private func playVideo() {
        // Implement logic to play video
        print("Play video")
    }
    
    private func pauseVideo() {
        // Implement logic to pause video
        print("Pause video")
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
        videoPlayController.isHidden = !isHidden
    }
    
    @objc private func didTapBackButton() {
        dismiss(animated: true, completion: nil)
    }

    // MARK: - UICollectionView DataSource
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return mediaSections.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if mediaSourceType == .systemAlbum {
            // systemAlbum
             return mediaSections[section].items.count
        } else if mediaSourceType == .externalSSD{
            //externalSSD
            return mediaSections[section].items.count
        }
        
        return 0
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LXMediaPreviewCell.identifier, for: indexPath) as! LXMediaPreviewCell
        if mediaSourceType == .systemAlbum {
            // systemAlbum
            let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
            cell.configureWithPHAsset(mediaItem.asset!,targetSize: collectionView.size)
            
            
        } else if mediaSourceType == .externalSSD{
//            let mediaURL = ssdMediaURLs[indexPath.item]
            let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
            cell.configureSSDWithMediaItem(mediaItem, targetSize: collectionView.size) // Configure for SSD photos or videos
        }
        return cell
    }

    // UICollectionViewDelegateFlowLayout for size configuration
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return collectionView.bounds.size
    }
    
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let cell = collectionView.cellForItem(at: indexPath) as? LXMediaPreviewCell else { return }
        
        // Toggle the visibility of the playControlView in the tapped cell
        cell.togglePlayControlView()
    }

    // UIGestureRecognizerDelegate to ignore taps on titleView
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // Ignore taps on titleView or its subviews (like buttons)
        if touch.view?.isDescendant(of: titleView) == true {
            return false
        }
        return true
    }
}
