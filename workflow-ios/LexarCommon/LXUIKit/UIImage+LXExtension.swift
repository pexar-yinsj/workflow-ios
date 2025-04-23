//
//  UIImage+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/23.
//

import UIKit
import SDWebImage

extension UIImage {
    
    /// 传入 URL，返回 UIImage 对象
    static func lx_fromURL(_ url: String?, completion: @escaping (UIImage?) -> Void) {
        guard let urlString = url,
              let imageUrl = URL(string: urlString) else {
            completion(nil)
            return
        }
        
        SDWebImageManager.shared.loadImage(
            with: imageUrl,
            options: .highPriority,
            progress: nil
        ) { image, data, error, cacheType, finished, imageURL in
            if let image = image, finished {
                completion(image)
            } else {
                completion(nil)
            }
        }
    }
}
