//
//  LexarStepperView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit

class LexarStepperView: UIView {
    
    var titleChangedClosure: ((String) -> Void)?
//    var finishActionClosure: (() -> Void)?
    
    private var viewTitles:[String] = []
            
    private lazy var progressControl: LexarProgressControl = {
        let progressControl = LexarProgressControl()
        progressControl.currentIndicatorTintColor = getLexarColor(type: .color_text0)
        progressControl.IndicatorTintColor = getLexarColor(type: .color_page_control)
        progressControl.indicatorSpacing = 10
        progressControl.indicatorSize = CGSizeMake(114, 8)
        progressControl.indicatorCornerRadius = 4
        return progressControl
    }()
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView(frame: bounds)
        scrollView.isPagingEnabled = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.isScrollEnabled = false
        scrollView.delegate = self
        return scrollView
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        creatSubviews()
    }
    
    private func creatSubviews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        addSubview(scrollView)
        addSubview(progressControl)
        
        progressControl.snp.makeConstraints { make in
            make.left.right.top.equalToSuperview()
            make.height.equalTo(8)
        }
        
        scrollView.snp.makeConstraints { make in
            make.left.right.bottom.equalToSuperview()
            make.top.equalTo(progressControl.snp.bottom)
        }
    }
    
    func configureScrollView(with views: [UIView], titles: [String]) {
        
        viewTitles = titles
        
        var lastView: UIView?
        
        for view in views {
            scrollView.addSubview(view)
            view.snp.makeConstraints { make in
                make.top.bottom.equalTo(0)
                make.width.equalTo(kScreenWidth)
                
                if let lastView = lastView {
                    make.left.equalTo(lastView.snp.right)
                } else {
                    make.left.equalTo(0)
                }
                make.height.equalTo(scrollView.snp.height)
            }
            lastView = view
        }
        
        if let lastView = lastView {
            scrollView.snp.makeConstraints { make in
                make.right.equalTo(lastView.snp.right)
            }
        }
        scrollView.contentSize = CGSize(width: bounds.width*CGFloat(views.count), height: bounds.height)
        
        progressControl.numberOfPages = views.count
        progressControl.currentPage = 0
        if let change = titleChangedClosure {
            change(viewTitles[0])
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        creatSubviews()
    }
    
    public func getCurrentPage() -> Int {
        return progressControl.currentPage
    }
    
    public func backAction() {
        var page = getCurrentPage()
        page -= 1
        let offset = CGPoint(x: CGFloat(page) * scrollView.frame.width, y: 0)
        scrollView.setContentOffset(offset, animated: true)
    }
    
    @objc func nextAction() {
        var page = getCurrentPage()
        if page == progressControl.numberOfPages - 1 {
//            if let finish = finishActionClosure {
//                finish()
//            }
            return
        }
        page += 1
        let offset = CGPoint(x: CGFloat(page) * scrollView.frame.width, y: 0)
        scrollView.setContentOffset(offset, animated: true)
    }
}

extension LexarStepperView: UIScrollViewDelegate {
    
    // ScrollView 滚动时更新 PageControl
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let pageIndex = round(scrollView.contentOffset.x / scrollView.frame.width)
        progressControl.currentPage = Int(pageIndex)
        if let change = titleChangedClosure {
            change(viewTitles[Int(pageIndex)])
        }
    }
}
