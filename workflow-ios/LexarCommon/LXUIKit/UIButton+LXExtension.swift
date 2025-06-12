//
//  UIButton+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/1/10.
//

import UIKit

/// 给 UIbutton 增加可点击区域
extension UIButton {
    
    private static var clickEdgeInsets = "clickEdgeInsets"

    /// 扩充点击的范围
    /// 使用方式 btn.enlargeEdgeInsets = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
    public var enlargeEdgeInsets: UIEdgeInsets? {
        set {
            objc_setAssociatedObject(self, &Self.clickEdgeInsets, newValue, objc_AssociationPolicy.OBJC_ASSOCIATION_COPY)
        }
        get {
            return objc_getAssociatedObject(self, &Self.clickEdgeInsets) as? UIEdgeInsets ?? UIEdgeInsets.zero
        }
    }

    /// 重写系统方法修改点击区域
    override open func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard let inset = enlargeEdgeInsets else {
            return super.point(inside: point, with: event)
        }
        var bounds = self.bounds

        let x: CGFloat = -inset.left
        let y: CGFloat = -inset.top
        let width: CGFloat = bounds.width + inset.left + inset.right
        let height: CGFloat = bounds.height + inset.top + inset.bottom
        bounds = CGRect(x: x, y: y, width: width, height: height) // 负值是方法响应范围

        return bounds.contains(point)
    }
}
