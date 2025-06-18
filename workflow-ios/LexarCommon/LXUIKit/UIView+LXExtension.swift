//
//  UIView+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/22.
//

import UIKit

extension UIView {
    // MARK: - origin

    var origin: CGPoint {
        get {
            return frame.origin
        }
        set {
            frame = CGRect(origin: newValue, size: size)
        }
    }

    var x: CGFloat {
        get {
            return origin.x
        }
        set {
            origin = CGPoint(x: newValue, y: y)
        }
    }

    var y: CGFloat {
        get {
            return origin.y
        }
        set {
            origin = CGPoint(x: x, y: newValue)
        }
    }

    // MARK: - Size

    var size: CGSize {
        get {
            return frame.size
        }
        set {
            frame = CGRect(origin: origin, size: newValue)
        }
    }

    var width: CGFloat {
        get {
            return size.width
        }
        set {
            size = CGSize(width: newValue, height: height)
        }
    }

    var height: CGFloat {
        get {
            return size.height
        }
        set {
            size = CGSize(width: width, height: newValue)
        }
    }
}

extension UIView {
    var viewController: UIViewController? {
        var response = next
        while response != nil  {
            if (response as? UIViewController) != nil {
                break
            }
            response = response?.next
        }
        return response as? UIViewController
    }
}

extension UIView {
    // 递归遍历 View 上的子控件
    func traverseAllSubviews(_ visit: (UIView) -> Void) {
        visit(self)
        for subview in subviews {
            subview.traverseAllSubviews(visit)
        }
    }
}

extension UIView {
    
    /// 给 UIView 添加四个角的不同圆角
    /// - Parameters:
    ///   - topLeft: 左上角圆角半径
    ///   - topRight: 右上角圆角半径
    ///   - bottomLeft: 左下角圆角半径
    ///   - bottomRight: 右下角圆角半径
    func lx_setCornerRadius(topLeft: CGFloat,
                         topRight: CGFloat,
                         bottomLeft: CGFloat,
                         bottomRight: CGFloat) {
        
        let path = UIBezierPath()
        
        let bounds = self.bounds
        let width = bounds.width
        let height = bounds.height
        
        // 四个角的中心点
        let topLeftCenter = CGPoint(x: bounds.minX + topLeft, y: bounds.minY + topLeft)
        let topRightCenter = CGPoint(x: bounds.maxX - topRight, y: bounds.minY + topRight)
        let bottomRightCenter = CGPoint(x: bounds.maxX - bottomRight, y: bounds.maxY - bottomRight)
        let bottomLeftCenter = CGPoint(x: bounds.minX + bottomLeft, y: bounds.maxY - bottomLeft)
        
        // 起点
        path.move(to: CGPoint(x: bounds.minX + topLeft, y: bounds.minY))
        
        // top line
        path.addLine(to: CGPoint(x: bounds.maxX - topRight, y: bounds.minY))
        path.addArc(withCenter: topRightCenter, radius: topRight,
                    startAngle: -CGFloat.pi/2, endAngle: 0, clockwise: true)
        
        // right line
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.maxY - bottomRight))
        path.addArc(withCenter: bottomRightCenter, radius: bottomRight,
                    startAngle: 0, endAngle: CGFloat.pi/2, clockwise: true)
        
        // bottom line
        path.addLine(to: CGPoint(x: bounds.minX + bottomLeft, y: bounds.maxY))
        path.addArc(withCenter: bottomLeftCenter, radius: bottomLeft,
                    startAngle: CGFloat.pi/2, endAngle: CGFloat.pi, clockwise: true)
        
        // left line
        path.addLine(to: CGPoint(x: bounds.minX, y: bounds.minY + topLeft))
        path.addArc(withCenter: topLeftCenter, radius: topLeft,
                    startAngle: CGFloat.pi, endAngle: -CGFloat.pi/2, clockwise: true)
        
        // 完成路径
        path.close()
        
        // 创建 shape layer
        let mask = CAShapeLayer()
        mask.path = path.cgPath
        self.layer.mask = mask
    }
    
    
    /// 添加左上角圆角
    func lx_roundTopLeft(radius: CGFloat) {
        lx_roundCorners(corners: [.topLeft], radius: radius)
    }
    
    /// 添加右上角圆角
    func lx_roundTopRight(radius: CGFloat) {
        lx_roundCorners(corners: [.topRight], radius: radius)
    }
    
    /// 添加左下角圆角
    func lx_roundBottomLeft(radius: CGFloat) {
        lx_roundCorners(corners: [.bottomLeft], radius: radius)
    }
    
    /// 添加右下角圆角
    func lx_roundBottomRight(radius: CGFloat) {
        lx_roundCorners(corners: [.bottomRight], radius: radius)
    }
    
    /// 私有方法：指定圆角方向和半径
    private func lx_roundCorners(corners: UIRectCorner, radius: CGFloat) {
        let path = UIBezierPath(roundedRect: bounds,
                                byRoundingCorners: corners,
                                cornerRadii: CGSize(width: radius, height: radius))
        let mask = CAShapeLayer()
        mask.path = path.cgPath
        layer.mask = mask
    }
}
