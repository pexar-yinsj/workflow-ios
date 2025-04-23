//
//  UIImageView+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/22.
//

import UIKit
import SDWebImage

extension UIImageView {
    
    /// 使用 SDWebImage 设置网络图片，并支持本地兜底图
    /// - Parameters:
    ///   - urlString: 网络图片地址（可为 nil 或空）
    ///   - placeholderName: 本地兜底图的名字（Assets 中的图片）
    ///   - options: SDWebImage 的加载选项（可选）
    func lx_setImage(with urlString: String?, placeholder placeholderName: String, options: SDWebImageOptions = [.retryFailed, .refreshCached]) {
        
        let placeholderImage = UIImage(named: placeholderName)
        
        guard let urlString = urlString,
              let url = URL(string: urlString),
              !urlString.isEmpty else {
            self.image = placeholderImage
            return
        }
        
        self.sd_setImage(with: url, placeholderImage: placeholderImage, options: options)
    }
}
