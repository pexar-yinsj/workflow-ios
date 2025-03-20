//
//  LXClickableLabel.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/26.
//

import UIKit

class LXClickableLabel: UILabel {
    
    // Closure for handling the tap on the clickable text
    var onTextTapped: (() -> Void)?
    
    // Clickable text and full text properties
    private var clickableText: String
    private var fullText: String
    
    // Padding for expanding the clickable area
    private let padding: CGFloat = 50.0
    
    // Initializer with customizable clickable text and full text
    init(frame: CGRect, fullText: String, clickableText: String) {
        self.fullText = fullText
        self.clickableText = clickableText
        super.init(frame: frame)
        setupLabel()
    }
    
    required init?(coder: NSCoder) {
        self.fullText = "You can now switch between drives. Change Drive"
        self.clickableText = "app_album_connect_error_tip_2_highlight".lx_localized()
        super.init(coder: coder)
        setupLabel()
    }
    
    func setupLabel() {
        // Enable user interaction
        self.isUserInteractionEnabled = true
        
        // Create attributed string
        let attributedString = NSMutableAttributedString(string: fullText)
        
        // Range of the clickable text
        let clickableRange = (fullText as NSString).range(of: clickableText)
        
        // Make the clickable text blue and clickable
        attributedString.addAttribute(.foregroundColor, value:  UIColor.colorWith(hexString: "#076EF1"), range: clickableRange)
//        attributedString.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: clickableRange)
        
        // Set the attributed string to the label
        self.attributedText = attributedString
        
        // Add tap gesture recognizer
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapGesture(_:)))
        self.addGestureRecognizer(tapGesture)
    }
    
    @objc private func handleTapGesture(_ gesture: UITapGestureRecognizer) {
        let fullText = self.text ?? ""
        let range = (fullText as NSString).range(of: clickableText)
        
        // Get the tapped location
        let tapLocation = gesture.location(in: self)
        
        // Convert the label's frame into the text bounding rect
        guard let textBoundingBox = self.boundingRectForCharacterRange(range: range) else { return }
        
        // Expand the clickable area by adding padding
        let expandedBoundingBox = textBoundingBox.insetBy(dx: -padding, dy: -padding)
        
        // Check if the tap is within the expanded bounds of the clickable text
        if expandedBoundingBox.contains(tapLocation) {
            // Trigger the closure if the clickable text was tapped
            onTextTapped?()
        }
        
//        
//        // Check if the tap is within the bounds of the clickable text
//        if textBoundingBox.contains(tapLocation) {
//            // Trigger the closure if the clickable text was tapped
//            onTextTapped?()
//        }
    }
    
    // Helper method to get the bounding box for a text range
    private func boundingRectForCharacterRange(range: NSRange) -> CGRect? {
        guard let attributedText = self.attributedText else { return nil }
        
        let textStorage = NSTextStorage(attributedString: attributedText)
        let layoutManager = NSLayoutManager()
        let textContainer = NSTextContainer(size: self.bounds.size)
        
        textStorage.addLayoutManager(layoutManager)
        layoutManager.addTextContainer(textContainer)
        
        textContainer.lineFragmentPadding = 0.0
        textContainer.lineBreakMode = self.lineBreakMode
        textContainer.maximumNumberOfLines = self.numberOfLines
        
        var glyphRange = NSRange()
        layoutManager.characterRange(forGlyphRange: range, actualGlyphRange: &glyphRange)
        
        return layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)
    }
    
    deinit {
        self.attributedText = nil
        self.layer.removeAllAnimations() // 移除所有动画
        self.layer.contents = nil // 释放 layer 内容
        self.gestureRecognizers?.forEach { self.removeGestureRecognizer($0) } // 移除手势
        print("[LXClickableLabel]--deinit")
    }
}
