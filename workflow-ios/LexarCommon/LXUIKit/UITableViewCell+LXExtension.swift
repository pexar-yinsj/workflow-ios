//
//  UITableViewCell+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/22.
//

import UIKit

extension UITableViewCell {
    
    /// 给 cell 添加圆角样式，模拟 section 卡片效果
    /// - Parameters:
    ///   - rowIndex: 当前行下标（IndexPath.row）
    ///   - rowCount: 当前 section 的总行数
    ///   - cornerRadius: 圆角半径（默认 12）
    ///   - inset: 左右边距（默认 0）
    func lx_applySectionCorners(rowIndex: Int, rowCount: Int, cornerRadius: CGFloat = 12, inset: CGFloat = 0) {
        var corners: UIRectCorner = []

        if rowCount == 1 {
            corners = [.topLeft, .topRight, .bottomLeft, .bottomRight]
        } else if rowIndex == 0 {
            corners = [.topLeft, .topRight]
        } else if rowIndex == rowCount - 1 {
            corners = [.bottomLeft, .bottomRight]
        } else {
            corners = []
        }

        // 圆角路径
        let roundedRect = bounds.insetBy(dx: inset, dy: 0)
        let path = UIBezierPath(
            roundedRect: roundedRect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: cornerRadius, height: cornerRadius)
        )

        let maskLayer = CAShapeLayer()
        maskLayer.path = path.cgPath

        // 背景视图
        let bgView = UIView(frame: bounds)
        bgView.backgroundColor = .white
        bgView.layer.mask = maskLayer

        backgroundView = bgView
        contentView.backgroundColor = .clear
        backgroundColor = .clear
    }
}
