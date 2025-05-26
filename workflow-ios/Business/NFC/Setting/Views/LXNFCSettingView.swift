//
//  LXNFCSettingView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCSettingView: LXBaseView, UIGestureRecognizerDelegate {
    
    // MARK: - Properties
    
    // MARK: - UI Elements
    
    // MARK: - Life Cycle
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
    }
    
    // MARK: - Actions
    
}
