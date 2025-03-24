//
//  LXLoadingView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/21.
//

class LXLoadingView: UIView {
    
    private let loadingImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private var isAnimating: Bool = false
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLoadingAnimation()
        setupSubviews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupSubviews() {
        addSubview(loadingImageView)
        loadingImageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            loadingImageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            loadingImageView.centerYAnchor.constraint(equalTo: centerYAnchor),
            loadingImageView.widthAnchor.constraint(equalToConstant: 100),
            loadingImageView.heightAnchor.constraint(equalToConstant: 100)
        ])
    }

    private func setupLoadingAnimation() {
        var animationImages: [UIImage] = []
        
        for i in 1...36 {
            guard let image = UIImage(named: "loading_\(i).png") else {
                print("Image loading_\(i)@2x.png not found!")
                continue
            }
            animationImages.append(image)
        }
        
        if !animationImages.isEmpty {
            loadingImageView.animationImages = animationImages
            loadingImageView.animationDuration = 0.6 // Set animation duration
        } else {
            print("No images found for the animation!")
        }
    }
    
    func startLoading() {
        // 确保 frame 设置正确
        if self.superview != nil {
            self.frame = self.superview?.bounds ?? .zero
        }
        
        guard let animationImages = loadingImageView.animationImages, !animationImages.isEmpty else {
            print("Cannot start loading animation: No animation images set.")
            return
        }
        
        if !isAnimating {
            isAnimating = true
            loadingImageView.startAnimating()
        }
    }
    
    func stopLoading() {
        if isAnimating {
            isAnimating = false
            loadingImageView.stopAnimating()
        }
    }
}
