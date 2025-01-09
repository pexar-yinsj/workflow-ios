//
//  LXPhotoBackupPageControl.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/22.
//

import UIKit

class LXPhotoBackupPageControl: UIView {

    var numberOfPages: Int = 0 {
        didSet {
            setupViews()
        }
    }
    
    var currentPage: Int = 0 {
        didSet {
            updateDots()
        }
    }
    
    var customIndicatorWidth: CGFloat = 36
    var customIndicatorHeight: CGFloat = 3
    var customIndicatorSpacing: CGFloat = 4
    var activeTintColor: UIColor = getLexarColor(type:.color_primary_default)
    var inactiveTintColor: UIColor = getLexarColor(type:.color_boarder0)
    
    private var dotViews: [UIView] = []
    
    private func setupViews() {
        // 清空之前的视图
        dotViews.forEach { $0.removeFromSuperview() }
        dotViews.removeAll()
        
        // 创建新的分页符
        for _ in 0..<numberOfPages {
            let dot = UIView()
            dot.layer.cornerRadius = customIndicatorHeight / 2
            dot.clipsToBounds = true
            dot.backgroundColor = inactiveTintColor
            addSubview(dot)
            dotViews.append(dot)
        }
        
        // 布局分页符
        setNeedsLayout()
    }
    
    private func updateDots() {
        for (index, dot) in dotViews.enumerated() {
            if index <= currentPage {
                dot.backgroundColor = activeTintColor // 当前页以及之前的页变红色
            } else {
                dot.backgroundColor = inactiveTintColor // 其余页为灰色
            }
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        // 计算分页符的总宽度
        let totalWidth = CGFloat(numberOfPages) * customIndicatorWidth + CGFloat(numberOfPages - 1) * customIndicatorSpacing
        let startX = (self.bounds.width - totalWidth) / 2
        
        // 设置分页符的位置和大小
        for (index, dot) in dotViews.enumerated() {
            let xPosition = startX + CGFloat(index) * (customIndicatorWidth + customIndicatorSpacing)
            dot.frame = CGRect(x: xPosition, y: (self.bounds.height - customIndicatorHeight) / 2, width: customIndicatorWidth, height: customIndicatorHeight)
        }
    }
}
