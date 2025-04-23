//
//  LXDiscordLabel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/23.
//

import UIKit
import SnapKit

class LXDiscordLabel: UIView {

    private let label = UILabel()
    private let imageView = UIImageView()
    private let maxLines = 5

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }

    private func setupViews() {
        label.numberOfLines = maxLines
        label.lineBreakMode = .byTruncatingTail
        label.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        label.textAlignment = .left
        label.textColor = getLexarColor(type:.color_card0)

        addSubview(label)
        addSubview(imageView)

        label.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        imageView.snp.makeConstraints { make in
            make.width.height.equalTo(16)
        }
    }

    func configure(text: String, textColor: UIColor, image: UIImage?) {
        let attrText = NSAttributedString(string: text, attributes: [
            .font: label.font!,
            .foregroundColor: label.textColor!
        ])
        label.attributedText = attrText
        imageView.image = image

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.001) {
            self.updateImagePosition()
        }
    }

    private func updateImagePosition() {
        guard let labelText = label.attributedText, let font = label.font else { return }

        let textStorage = NSTextStorage(attributedString: labelText)
        let textContainer = NSTextContainer(size: label.bounds.size)
        textContainer.lineFragmentPadding = 0
        textContainer.maximumNumberOfLines = maxLines
        textContainer.lineBreakMode = .byTruncatingTail

        let layoutManager = NSLayoutManager()
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)

        layoutManager.ensureLayout(for: textContainer)

        var glyphRange = layoutManager.glyphRange(for: textContainer)
        if glyphRange.length == 0 { return }

        // 找到最后一行的 rect
        var lineRect: CGRect = .zero
        var lastLineUsedGlyphRange: NSRange = .init(location: 0, length: 0)
        var lineCount = 0

        layoutManager.enumerateLineFragments(forGlyphRange: glyphRange) { rect, usedRect, textContainer, glyphRange, stop in
            lineRect = usedRect
            lastLineUsedGlyphRange = glyphRange
            lineCount += 1
            if lineCount == self.maxLines {
                stop.pointee = true
            }
        }

        let lastCharIndex = NSMaxRange(lastLineUsedGlyphRange) - 1
        let lastCharRect = layoutManager.boundingRect(forGlyphRange: NSRange(location: lastCharIndex, length: 1), in: textContainer)

        let imageX = lastCharRect.maxX + 8
        let imageY = lineRect.minY + (lineRect.height - 16) / 2

        imageView.frame = CGRect(x: imageX, y: imageY, width: 16, height: 16)
    }
}
