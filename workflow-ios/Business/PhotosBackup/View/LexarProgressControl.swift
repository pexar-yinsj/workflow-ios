//
//  LexarProgressControl.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit

class LexarProgressControl: UIView {
    var numberOfPages: Int = 0 {
        didSet {
            setupViews()
        }
    }
    
    var currentPage: Int = 0 {
        didSet {
            updateCurrentPageIndicator()
        }
    }
    
    ///  defalt color
    var IndicatorTintColor: UIColor = .lightGray
    /// current and before  tint color
    var currentIndicatorTintColor: UIColor = .black
    var indicatorSize: CGSize = CGSize(width: 20, height: 4)
    var indicatorSpacing: CGFloat = 8
    var indicatorCornerRadius : CGFloat = 2
    
    private var indicators: [UIView] = []
    
    private func setupViews() {
        // 移除所有现有的指示符
        indicators.forEach { $0.removeFromSuperview() }
        indicators.removeAll()
        
        // 创建新的指示符
        for _ in 0..<numberOfPages {
            let indicator = UIView()
            indicator.backgroundColor = IndicatorTintColor
            indicator.layer.cornerRadius = indicatorCornerRadius
            indicators.append(indicator)
            addSubview(indicator)
        }
        setNeedsLayout()
    }
    
    private func updateCurrentPageIndicator() {
        for (index, indicator) in indicators.enumerated() {
            indicator.backgroundColor = index <= currentPage ? currentIndicatorTintColor : IndicatorTintColor
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        let totalWidth = CGFloat(numberOfPages) * indicatorSize.width + CGFloat(numberOfPages - 1) * indicatorSpacing
        let startX = (bounds.width - totalWidth) / 2
        
        for (index, indicator) in indicators.enumerated() {
            let xPosition = startX + CGFloat(index) * (indicatorSize.width + indicatorSpacing)
            indicator.frame = CGRect(x: xPosition, y: (bounds.height - indicatorSize.height) / 2, width: indicatorSize.width, height: indicatorSize.height)
        }
    }
}
