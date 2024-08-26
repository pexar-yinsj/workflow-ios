//
//  LexarProgressView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/30.
//

import UIKit

class LexarProgressView: UIView {
    
    public var progress: Float = 0 {
        didSet {
            gradientLayer.frame = bounds
            var bounds = gradientLayer.bounds
            bounds.size.width *= CGFloat(progress)
            maskLayer.frame = bounds
        }
    }
    
    lazy var gradientLayer: CAGradientLayer = {
        
        let layer = CAGradientLayer()
        layer.startPoint = .zero
        layer.endPoint = CGPoint(x: 1.0, y: 0)
        layer.cornerRadius = layer.bounds.height / 2
        return layer
    }()
    
    lazy var maskLayer: CALayer = {
        let layer  = CALayer()
        layer.backgroundColor = getLexarColor(type: .color_background1).cgColor
        layer.cornerRadius = self.height / 2
        layer.masksToBounds = true
        return layer
    }()
    
    //进度条完成部分的渐变颜色，设置单个为纯色，设置多个为渐变色
    public var progressColors: [UIColor] = [] {
        didSet{
            if progressColors.count == 0 {
                gradientLayer.colors = nil
            }else{
                gradientLayer.colors = progressColors.map({ (color) -> CGColor in
                    return color.cgColor
                })
            }
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
    }
    
    func createSubViews()  {
        self.layer.cornerRadius = 4
        self.layer.masksToBounds = true
        self.backgroundColor = getLexarColor(type: .color_background1)
        
        gradientLayer.mask = maskLayer
        layer.addSublayer(gradientLayer)
    }
    
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        gradientLayer.frame = bounds
        var bounds = gradientLayer.bounds
        bounds.size.width *= CGFloat(progress)
        maskLayer.frame = bounds
    
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
}
