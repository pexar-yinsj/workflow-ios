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
        // Customize progressSlider appearance
        progressSlider.minimumTrackTintColor = .white  // Color of progress track
        progressSlider.maximumTrackTintColor = getLexarColor(type: .color_text2)  // Color of remaining track
        
        // Set the custom thumb image for the slider
        let thumbImage = UIImage.circle(diameter: 18, color: .white)  // Create a circular image
        progressSlider.setThumbImage(thumbImage, for: .normal)
        progressSlider.addTarget(self, action: #selector(didSlideProgress), for: .valueChanged)

        currentTimeLabel = UILabel()
        currentTimeLabel.textColor = .white
        currentTimeLabel.text = "00:00"
        currentTimeLabel.textAlignment = .left

        totalTimeLabel = UILabel()
        totalTimeLabel.textColor = .white
        totalTimeLabel.text = "00:00"
        totalTimeLabel.textAlignment = .right

        let stackView = UIStackView(arrangedSubviews: [currentTimeLabel, progressSlider, totalTimeLabel])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 8
        addSubview(stackView)

        stackView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),  // 10px above bottom
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24), // Updated to 24px
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24), // Updated to 24px
            stackView.heightAnchor.constraint(equalToConstant: 50)
        ])
        
        // Fix the width of currentTimeLabel and totalTimeLabel to prevent resizing
        currentTimeLabel.translatesAutoresizingMaskIntoConstraints = false
        totalTimeLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            currentTimeLabel.widthAnchor.constraint(equalToConstant: 50),  // Fixed width for time label
            totalTimeLabel.widthAnchor.constraint(equalToConstant: 50)     // Fixed width for time label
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

    // Function to update the current time and total time
    func updateTime(currentTime: String, totalTime: String) {
        currentTimeLabel.text = currentTime
        totalTimeLabel.text = totalTime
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
        
        // 扩大 progressSlider 的点击区域
        let expandedSliderFrame = progressSlider.frame.insetBy(dx: -40, dy: -20) // 扩大20px左右和10px上下
        
        // 如果点击在 progressSlider 的附近，允许交互
        if expandedSliderFrame.contains(point) {
            return progressSlider
        }
        
        // 如果点击在 playPauseButton 上，则允许交互
        if hitView == playPauseButton {
            return playPauseButton
        }
        
        // 对其他区域的触摸交互保持默认行为
        return hitView
    }
}


// Helper function to create a circular image
extension UIImage {
    static func circle(diameter: CGFloat, color: UIColor) -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
        UIGraphicsBeginImageContextWithOptions(rect.size, false, 0)
        let context = UIGraphicsGetCurrentContext()
        context?.setFillColor(color.cgColor)
        context?.fillEllipse(in: rect)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image!
    }
}

