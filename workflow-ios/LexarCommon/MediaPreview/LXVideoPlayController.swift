//
//  LXVideoPlayController.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/21.
//

import UIKit


class LXVideoPlayController: UIView {
    
    // UI Elements
    var playPauseButton: UIButton!
    var progressSlider: UISlider!
    var currentTimeLabel: UILabel!
    var totalTimeLabel: UILabel!
    var isPlaying = false {
        didSet {
            updatePlayPauseButtonImage()
        }
    }

    // Closures for external callbacks
    var playPauseAction: ((Bool) -> Void)? // isPlaying
    var progressSliderAction: ((Float) -> Void)? // Slider progress value

    // Bottom bar component
    private let bottomBar = LXPhotoPreviewBottomBar()

    // Closures for bottom bar actions
    var saveAction: (() -> Void)?
    var deleteAction: (() -> Void)?
    var backupAction: (() -> Void)?
    
    // MediaSourceType (externalSSD or systemAlbum)
    private let mediaSourceType: MediaSourceType

    // Initialize the controller with a media source type
    init(frame: CGRect, mediaSourceType: MediaSourceType) {
        self.mediaSourceType = mediaSourceType
        super.init(frame: frame)
        setupBottomBar()  // Setup the bottom bar based on media source type
        setupControls()   // Setup the video play controls
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupControls() {
        playPauseButton = UIButton(type: .custom)
        updatePlayPauseButtonImage()
        playPauseButton.addTarget(self, action: #selector(didTapPlayPause), for: .touchUpInside)
        addSubview(playPauseButton)

        // Center playPauseButton and set size to 100x100
        playPauseButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            playPauseButton.centerXAnchor.constraint(equalTo: centerXAnchor),
            playPauseButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            playPauseButton.widthAnchor.constraint(equalToConstant: 56),
            playPauseButton.heightAnchor.constraint(equalToConstant: 56)
        ])

        progressSlider = UISlider()
        progressSlider.minimumValue = 0
        progressSlider.maximumValue = 1
        progressSlider.addTarget(self, action: #selector(didSlideProgress), for: .valueChanged)

        currentTimeLabel = UILabel()
        currentTimeLabel.text = "00:00"
        currentTimeLabel.textAlignment = .left

        totalTimeLabel = UILabel()
        totalTimeLabel.text = "00:00"
        totalTimeLabel.textAlignment = .right

        let stackView = UIStackView(arrangedSubviews: [currentTimeLabel, progressSlider, totalTimeLabel])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 8
        addSubview(stackView)

        stackView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stackView.bottomAnchor.constraint(equalTo: bottomBar.topAnchor, constant: -10),  // 10px above bottomBar
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            stackView.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    // Update the play/pause button image based on the isPlaying state
    private func updatePlayPauseButtonImage() {
        let imageName = isPlaying ? "preview_video_pause" : "preview_video_play"
        playPauseButton.setImage(UIImage(named: imageName), for: .normal)
    }

    @objc private func didTapPlayPause() {
        isPlaying.toggle()  // Toggle the playing state
        playPauseAction?(isPlaying)  // Notify any listeners about the state change
    }

    @objc private func didSlideProgress() {
        progressSliderAction?(progressSlider.value)  // Trigger progress slider closure
    }

    // Setup bottom bar
    private func setupBottomBar() {
        bottomBar.mediaSourceType = self.mediaSourceType
        addSubview(bottomBar)
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: bottomAnchor),
            bottomBar.heightAnchor.constraint(equalToConstant: 98)
        ])

        bottomBar.updateButtonsState(canSave: true, canDelete: true, canBackup: true)

        bottomBar.saveAction = { [weak self] in
            self?.saveMedia()
        }

        bottomBar.deleteAction = { [weak self] in
            self?.deleteMedia()
        }

        bottomBar.backupAction = { [weak self] in
            self?.backupMedia()
        }
    }

    private func saveMedia() {
        saveAction?()  // Trigger external save closure
    }

    private func deleteMedia() {
        deleteAction?()  // Trigger external delete closure
    }

    private func backupMedia() {
        backupAction?()  // Trigger external backup closure
    }

    // Function to update the current time and total time
    func updateTime(currentTime: String, totalTime: String) {
        currentTimeLabel.text = currentTime
        totalTimeLabel.text = totalTime
    }

    // Function to update the state of the buttons on the bottom bar
    func updateBottomBarState(canSave: Bool, canDelete: Bool, canBackup: Bool) {
        bottomBar.updateButtonsState(canSave: canSave, canDelete: canDelete, canBackup: canBackup)
    }
    
    func setPlayPauseState(isPlaying: Bool) {
        // Only update if there's an actual change in state
        if self.isPlaying != isPlaying {
            self.isPlaying = isPlaying
        }
    }
    
    // Hide controls for non-video media
    func setVideoControlsHidden(_ hidden: Bool) {
        playPauseButton.isHidden = hidden
        progressSlider.isHidden = hidden
        currentTimeLabel.isHidden = hidden
        totalTimeLabel.isHidden = hidden
    }
    
    // Override hitTest to only allow playPauseButton and progressSlider to intercept touches
      override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
          let hitView = super.hitTest(point, with: event)

          // Check if the hit view is the playPauseButton or progressSlider
          if hitView == playPauseButton || hitView == progressSlider {
              return hitView // Allow these controls to handle their events
          }

          // For other areas, pass the touches through to the collectionView
          return nil
      }
}
