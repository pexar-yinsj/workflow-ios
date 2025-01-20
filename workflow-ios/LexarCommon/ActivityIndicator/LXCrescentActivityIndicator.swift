//
//  LXCrescentActivityIndicator.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/2.
//

class LXCrescentActivityIndicator: UIView {

    private let shapeLayer = CAShapeLayer()

    // 大小
    var indicatorSize: CGFloat = 32 {
        didSet {
            setupIndicator()
        }
    }
    
    // 圈线的宽度
    var lineWidth: CGFloat = 3.0 {
        didSet {
            setupIndicator()
        }
    }
    
    var indicatorColor: UIColor = .white {
        didSet {
            shapeLayer.strokeColor = indicatorColor.cgColor
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupIndicator()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupIndicator()
    }

    private func setupIndicator() {
        // Ensure the frame size is updated based on the custom size
        frame.size = CGSize(width: indicatorSize, height: indicatorSize)
        
        let radius: CGFloat = (indicatorSize / 2) - (shapeLayer.lineWidth / 2)
        let arcCenter = CGPoint(x: indicatorSize / 2, y: indicatorSize / 2)
        let startAngle: CGFloat = .pi * 1.25
        let endAngle: CGFloat = .pi * 1.75

        let path = UIBezierPath(arcCenter: arcCenter, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
        
        shapeLayer.path = path.cgPath
        shapeLayer.strokeColor = indicatorColor.cgColor
        shapeLayer.fillColor = UIColor.clear.cgColor
        shapeLayer.lineWidth = lineWidth
        shapeLayer.lineCap = .round

        layer.sublayers?.forEach { $0.removeFromSuperlayer() } // Remove existing layers before adding the new one
        layer.addSublayer(shapeLayer)
        animate()
    }

    private func animate() {
        let rotationAnimation = CABasicAnimation(keyPath: "transform.rotation")
        rotationAnimation.toValue = 2 * Double.pi
        rotationAnimation.duration = 0.5
        rotationAnimation.repeatCount = .infinity
        layer.add(rotationAnimation, forKey: "rotationAnimation")
    }
    
    func startAnimating() {
        isHidden = false
        
        // Check if the animation is already running
        if layer.animation(forKey: "rotationAnimation") == nil {
            animate()
        }
    }
    
    func stopAnimating() {
        isHidden = true
        // Remove the specific animation
        layer.removeAnimation(forKey: "rotationAnimation")
    }
    
    // Method to configure size and color
    func configure(size: CGFloat, color: UIColor, lineWidth: CGFloat = 3.0) {
        self.indicatorSize = size
        self.indicatorColor = color
        self.lineWidth = lineWidth
        setupIndicator()
    }
}
