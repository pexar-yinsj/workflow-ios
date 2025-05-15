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

extension UIImage {
    func decode() -> UIImage {
        guard let cgImage = self.cgImage else { return self }
        let width = cgImage.width
        let height = cgImage.height
        let bitsPerComponent = cgImage.bitsPerComponent
        let bytesPerRow = ByteAlignForCoreAnimation(bytesPerRow: width * 4)
        let bitmapInfo = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        let context: CGContext = CGContext(data: nil, width: width, height: height, bitsPerComponent: bitsPerComponent, bytesPerRow: bytesPerRow, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: bitmapInfo)!
        context.draw(cgImage, in: CGRect(origin: CGPoint.zero, size: CGSize(width: width, height: height)))
        let inflatedCGImage = context.makeImage()!
        return UIImage(cgImage: inflatedCGImage)
    }

    private func ByteAlignForCoreAnimation(bytesPerRow: Int) -> Int {
        return ((bytesPerRow + (64 - 1)) / 64) * 64
    }

    func scale(width: CGFloat) -> UIImage {
        let size = CGSize(width: width, height: width / self.size.width * self.size.height)
        UIGraphicsBeginImageContext(size)
        draw(in: CGRect(origin: CGPoint(x: 0,y: 0), size: size))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage!
    }

    func square() -> UIImage {
        let rect: CGRect
        if size.width > size.height {
            rect = CGRect(x: (size.width-size.height)/2, y: 0, width: size.height, height: size.height)
        }
        else if size.width < size.height {
            rect = CGRect(x: 0, y: (size.height-size.width)/2, width: size.width, height: size.width)
        }
        else {
            return self
        }

        if let imageRef = cgImage!.cropping(to: rect) {
            return UIImage(cgImage: imageRef)
        }
        return self
    }
}
