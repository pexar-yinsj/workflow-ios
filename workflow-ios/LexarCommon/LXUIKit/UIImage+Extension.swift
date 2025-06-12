//
//  UIImage+Extension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/12.
//

import UIKit

extension UIImage {    
    // 通过传入的 color 生成对应的 UIImage
    convenience init(color: UIColor, size: CGSize = CGSize(width: 1, height: 1)) {
        UIGraphicsBeginImageContext(size)
        color.setFill()
        UIRectFill(CGRect(origin: .zero, size: size))
        let image = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        self.init(cgImage: image.cgImage!)
    }
}
