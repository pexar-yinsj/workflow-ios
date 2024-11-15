//
//  LexarProgressView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/30.
//

import UIKit

//class LexarProgressView: UIView {
//    
//    public var progress: Float = 0 {
//        didSet {
//            gradientLayer.frame = bounds
//            var bounds = gradientLayer.bounds
//            bounds.size.width *= CGFloat(progress)
//            maskLayer.frame = bounds
//        }
//    }
//    
//    lazy var gradientLayer: CAGradientLayer = {
//        
//        let layer = CAGradientLayer()
//        layer.startPoint = .zero
//        layer.endPoint = CGPoint(x: 1.0, y: 0)
//        layer.cornerRadius = layer.bounds.height / 2
//        return layer
//    }()
//    
//    lazy var maskLayer: CALayer = {
//        let layer  = CALayer()
//        layer.backgroundColor = getLexarColor(type: .color_background1).cgColor
//        layer.cornerRadius = self.height / 2
//        layer.masksToBounds = true
//        return layer
//    }()
//    
//    //进度条完成部分的渐变颜色，设置单个为纯色，设置多个为渐变色
//    public var progressColors: [UIColor] = [] {
//        didSet{
//            if progressColors.count == 0 {
//                gradientLayer.colors = nil
//            }else{
//                gradientLayer.colors = progressColors.map({ (color) -> CGColor in
//                    return color.cgColor
//                })
//            }
//        }
//    }
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        
//        createSubViews()
//    }
//    
//    func createSubViews()  {
//        self.layer.cornerRadius = 4
//        self.layer.masksToBounds = true
//        self.backgroundColor = getLexarColor(type: .color_background1)
//        
//        gradientLayer.mask = maskLayer
//        layer.addSublayer(gradientLayer)
//    }
//    
//    
//    override func layoutSubviews() {
//        super.layoutSubviews()
//        
//        gradientLayer.frame = bounds
//        var bounds = gradientLayer.bounds
//        bounds.size.width *= CGFloat(progress)
//        maskLayer.frame = bounds
//    
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//    }
//    
//}
class LexarProgressView: UIView {

    private let progressView = UIProgressView(progressViewStyle: .default)

    // Progress value, from 0.0 to 1.0
    public var progress: Float = 0 {
        didSet {
            progressView.setProgress(progress, animated: true)
        }
    }

    // Gradient colors for the progress view
    public var progressColors: [UIColor] = [] {
        didSet {
            updateProgressGradient()
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupProgressView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupProgressView()
    }

    private func setupProgressView() {
        // Add the progress view to the view hierarchy
        addSubview(progressView)

        // Configure the progress view appearance
        progressView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            progressView.leadingAnchor.constraint(equalTo: leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: trailingAnchor),
            progressView.centerYAnchor.constraint(equalTo: centerYAnchor),
            progressView.heightAnchor.constraint(equalToConstant: 8)
        ])

        // Set default appearance
        progressView.trackTintColor = UIColor.lightGray.withAlphaComponent(0.5)
        progressView.clipsToBounds = true
        progressView.layer.cornerRadius = 4 // Half of height to make it fully rounded
        progressView.subviews.first?.clipsToBounds = true // Ensure the progress sublayer is clipped
        updateProgressGradient()
    }

    // Set gradient colors to progress bar using an image
    private func updateProgressGradient() {
        guard !progressColors.isEmpty else {
            progressView.progressTintColor = UIColor.systemBlue
            return
        }

        // Create gradient layer with colors
        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = progressColors.map { $0.cgColor }
        gradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = 4 // Match progress view corner radius

        // Render the gradient to an image and set it as the progress tint
        UIGraphicsBeginImageContext(gradientLayer.frame.size)
        gradientLayer.render(in: UIGraphicsGetCurrentContext()!)
        let gradientImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        // Apply the gradient image to progress
        progressView.progressImage = gradientImage?.withRoundedCorners(radius: 4)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Ensure gradient image matches new size
        updateProgressGradient()
    }
}

// UIImage extension to create rounded corners for progress image
extension UIImage {
    func withRoundedCorners(radius: CGFloat) -> UIImage? {
        let rect = CGRect(origin: CGPoint.zero, size: self.size)
        UIGraphicsBeginImageContextWithOptions(self.size, false, self.scale)
        UIBezierPath(roundedRect: rect, cornerRadius: radius).addClip()
        self.draw(in: rect)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image
    }
}
