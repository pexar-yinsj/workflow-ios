//
//  UILabel+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/22.
//

import UIKit

extension UILabel {
    /// 获取 UILabel 最后一个字符的 right 和 centerY（相对于 label 自身）
    func lastCharacterFrame() -> CGRect? {
        guard let text = self.text, !text.isEmpty, let font = self.font else { return nil }

        let labelWidth = self.bounds.width
        let textStorage = NSTextStorage(string: text, attributes: [.font: font])
        let textContainer = NSTextContainer(size: CGSize(width: labelWidth, height: CGFloat.greatestFiniteMagnitude))
        textContainer.lineFragmentPadding = 0
        textContainer.maximumNumberOfLines = self.numberOfLines
        textContainer.lineBreakMode = self.lineBreakMode

        let layoutManager = NSLayoutManager()
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)

        layoutManager.ensureLayout(for: textContainer)

        let glyphCount = layoutManager.numberOfGlyphs
        guard glyphCount > 0 else { return nil }

        let lastGlyphIndex = glyphCount - 1
        let lastGlyphLocation = layoutManager.location(forGlyphAt: lastGlyphIndex)

        var lineRange = NSRange()
        let lineRect = layoutManager.lineFragmentUsedRect(forGlyphAt: lastGlyphIndex, effectiveRange: &lineRange)

        let x = lineRect.origin.x + lastGlyphLocation.x
        let y = lineRect.origin.y
        let height = lineRect.height

        return CGRect(x: x, y: y, width: 0, height: height)
    }
    
    /// 获取 UILabel 最后可见字符的 frame（相对于 label 自身）
    func lastVisibleCharacterRect() -> CGRect? {
        guard let text = self.text, !text.isEmpty else { return nil }
        
        let font = self.font ?? UIFont.systemFont(ofSize: 17)
        let attributedText = self.attributedText ?? NSAttributedString(string: text, attributes: [.font: font])
        
        let textStorage = NSTextStorage(attributedString: attributedText)
        let layoutManager = NSLayoutManager()
        let textContainer = NSTextContainer(size: self.bounds.size)
        textContainer.lineFragmentPadding = 0
        textContainer.maximumNumberOfLines = self.numberOfLines
        textContainer.lineBreakMode = self.lineBreakMode
        
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)
        
        // 遍历直到找出最后可见的字符 index
        var lastVisibleRect: CGRect?
        for index in 0..<text.count {
            let glyphIndex = layoutManager.glyphIndexForCharacter(at: index)
            var range = NSRange(location: glyphIndex, length: 1)
            let glyphRect = layoutManager.boundingRect(forGlyphRange: range, in: textContainer)
            if glyphRect.maxY <= self.bounds.height {
                lastVisibleRect = glyphRect
            } else {
                break
            }
        }
        
        return lastVisibleRect
    }
}
