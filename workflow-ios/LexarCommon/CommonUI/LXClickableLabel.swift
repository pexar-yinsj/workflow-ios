//
//  LXClickableLabel.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/26.
//

import UIKit

class LXClickableLabel: UILabel {

    // MARK: - Properties

    var onTextTapped: (() -> Void)?

    private var clickableText: String = ""
    private var fullText: String = ""
    private let padding: CGFloat = 10.0
    private var didSetup = false

    // MARK: - Init

    init(frame: CGRect, fullText: String, clickableText: String) {
        self.fullText = fullText
        self.clickableText = clickableText
        super.init(frame: frame)
        self.numberOfLines = 0
        self.lineBreakMode = .byWordWrapping
        self.isUserInteractionEnabled = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        self.numberOfLines = 0
        self.lineBreakMode = .byWordWrapping
        self.isUserInteractionEnabled = true
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        if !didSetup {
            setupLabel()
            didSetup = true
        }
    }

    // MARK: - Label Setup

    private func setupLabel() {
        guard !fullText.isEmpty, !clickableText.isEmpty else { return }

        let attributedString = NSMutableAttributedString(
            string: fullText,
            attributes: [
                .font: self.font as Any,
                .foregroundColor: self.textColor as Any
            ]
        )

        let clickableRange = (fullText as NSString).range(of: clickableText)
        if clickableRange.location != NSNotFound {
            attributedString.addAttribute(.foregroundColor, value: UIColor.colorWith(hexString: "#076EF1"), range: clickableRange)
        }

        self.attributedText = attributedString

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapGesture(_:)))
        self.addGestureRecognizer(tapGesture)
    }

    // MARK: - Tap Handler

    @objc private func handleTapGesture(_ gesture: UITapGestureRecognizer) {
        let tapLocation = gesture.location(in: self)
        guard let range = (self.text as NSString?)?.range(of: clickableText), range.location != NSNotFound else { return }

        let rects = boundingRectsForCharacterRange(range: range)
        for rect in rects {
            let expandedRect = rect.insetBy(dx: -padding, dy: -padding)
            if expandedRect.contains(tapLocation) {
                onTextTapped?()
                return
            }
        }
    }

    // MARK: - Bounding Rects

    private func boundingRectsForCharacterRange(range: NSRange) -> [CGRect] {
        guard let attributedText = self.attributedText else { return [] }

        let textStorage = NSTextStorage(attributedString: attributedText)
        let layoutManager = NSLayoutManager()

        let textContainer = NSTextContainer(size: CGSize(width: self.bounds.width, height: .greatestFiniteMagnitude))
        textContainer.lineFragmentPadding = 0
        textContainer.lineBreakMode = self.lineBreakMode
        textContainer.maximumNumberOfLines = self.numberOfLines

        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)

        layoutManager.ensureLayout(for: textContainer)

        let glyphRange = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)

        var rects: [CGRect] = []
        layoutManager.enumerateEnclosingRects(forGlyphRange: glyphRange, withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0), in: textContainer) { rect, _ in
            rects.append(rect)
        }

        return rects
    }

    // MARK: - Cleanup

    deinit {
        self.attributedText = nil
        self.layer.removeAllAnimations() // 移除所有动画
        self.layer.contents = nil // 释放 layer 内容
        self.gestureRecognizers?.forEach { self.removeGestureRecognizer($0) }
        print("[LXClickableLabel]--deinit")
    }
}
