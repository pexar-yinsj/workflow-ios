//
//  LexarQuickBackGuideController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/14.
//

import UIKit

class LexarQuickBackGuideController: LXBaseViewController {
    
    var startCompletion: (() -> ())?
    private var imageArray: Array<String> = []
    private var titleArray: Array<String> = []
    private var contentArray: Array<String> = []
    
    private var isSliping: Bool = false
    
    private lazy var guideScrollView: UIScrollView = {
        let view = UIScrollView()
        view.bounces = false
        view.isPagingEnabled = true
        view.showsHorizontalScrollIndicator = false
        view.delegate = self
        view.contentInsetAdjustmentBehavior = .never
        return view
    }()
    
    public lazy var pageControl: UIPageControl = {
        let pageControl = UIPageControl()
        pageControl.numberOfPages = imageArray.count
        pageControl.currentPage = 0
        pageControl.pageIndicatorTintColor = getLexarColor(type: .color_background1)
        pageControl.currentPageIndicatorTintColor = getLexarColor(type: .color_text0)
        pageControl.addTarget(self, action: #selector(pageControlTapped(_:)), for: .valueChanged)
        return pageControl
    }()
    
    public lazy var skipButton: UIButton = {
        let btn = UIButton.init(type: .custom)
        btn.setTitle(NSLocalizedString("skip", comment: ""), for: .normal)
        btn.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
        btn.setTitleColor(getLexarColor(type: .color_text3), for: .normal)
        btn.contentHorizontalAlignment = .right
        btn.addTarget(self, action: #selector(skipBtnClicked), for: .touchUpInside)
        return btn
    }()
    
    public lazy var startButton: UIButton = {
        let btn = getLexarPriaryButton(title: NSLocalizedString("file_manager_backup", comment: ""), sizeType: .s_large)
        btn.isEnabled = true
        btn.addTarget(self, action: #selector(startBtnClicked), for: .touchUpInside)
        return btn
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        initDatas()
        
        setupSubViews()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 记录页面访问跟踪
        LXAppStateManager.shared.visitPage(.quickBackup)
    }
    
    private func setupSubViews() {
        titleView.rightBarType = .r_none
        
        self.view.addSubview(guideScrollView)
        guideScrollView.snp.makeConstraints { make in
            make.left.top.right.bottom.equalTo(0)
        }
        
        guideScrollView.contentSize = CGSizeMake(kScreenWidth * CGFloat(imageArray.count), kScreenHeight)
        
        self.view.addSubview(skipButton)
        skipButton.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.top.equalTo(71)
            make.size.equalTo(CGSize(width: 100, height: 52))
        }
        
        self.view.addSubview(pageControl)
        pageControl.snp.makeConstraints { make in
            make.bottom.equalTo(-102)
            make.centerX.equalTo(self.view.snp.centerX)
            make.height.equalTo(10)
        }
                
        let label0 = getContentLabel()
        let label_t = getTitleLabel()
        
        let top = kScreenHeight - getHeight(text: contentArray[0], font: label0.font, width: kScreenWidth - 48) - 175
        
        let fontSize = label0.font.pointSize
        let negativeKernValue = -0.02 * fontSize
        
        let boldString = NSLocalizedString("guide_iphone15_bold", comment: "")
        let string = contentArray[0]
        let parts = string.components(separatedBy: boldString)
        let p1 = parts.first
        let p2 = parts.last
        
        guard imageArray.count > 0 else { return }
        for index in 0..<(imageArray.count) {
            if index == 0 {
                guideScrollView.addSubview(label0)
                label0.attributed.text = """
                \(p1 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))\(boldString, .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_heading6)), .kern(negativeKernValue))\(p2 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))
                """
                label0.snp.makeConstraints { make in
                    make.width.equalTo(kScreenWidth-48)
                    make.left.equalTo(24)
                    make.top.equalTo(top)
                }
                guideScrollView.addSubview(label_t)
                label_t.text = titleArray[0]
                label_t.snp.makeConstraints { make in
                    make.left.equalTo(0)
                    make.width.equalTo(kScreenWidth)
                    make.height.equalTo(34)
                    make.bottom.equalTo(label0.snp.top).offset(-16)
                }
            } else {
                let content = getContentLabel()
                content.text = contentArray[index]
                guideScrollView.addSubview(content)
                content.snp.makeConstraints { make in
                    make.width.equalTo(kScreenWidth-48)
                    make.left.equalTo(24+kScreenWidth*CGFloat(index))
                    make.top.equalTo(top)
                }
                let title = getTitleLabel()
                title.text = titleArray[index]
                guideScrollView.addSubview(title)
                title.snp.makeConstraints { make in
                    make.left.equalTo(kScreenWidth*CGFloat(index))
                    make.width.equalTo(kScreenWidth)
                    make.height.equalTo(34)
                    make.bottom.equalTo(label0.snp.top).offset(-16)
                }
            }
            let img = UIImageView(image: UIImage(named: imageArray[index]))
            img.contentMode = .scaleAspectFit
            guideScrollView.addSubview(img)
            img.snp.makeConstraints { make in
                make.left.equalTo(24+kScreenWidth*CGFloat(index))
                make.width.equalTo(kScreenWidth-48)
                make.top.equalTo(skipButton.snp.bottom).offset(12)
                make.bottom.equalTo(label_t.snp.top).offset(-32)
            }
        }
        guideScrollView.addSubview(startButton)
        startButton.snp.makeConstraints { make in
            make.left.equalTo(24+kScreenWidth*CGFloat(imageArray.count-1))
            make.size.equalTo(CGSize(width: kScreenWidth-48, height: 52))
            make.centerY.equalTo(kScreenHeight-34-52/2)
        }
    }
    
    func getContentLabel() -> UILabel {
        let content_lbl = UILabel()
        content_lbl.font = getLexarFont(type: .font_body_regular2)
        content_lbl.textColor = getLexarColor(type: .color_text0)
        content_lbl.numberOfLines = 0
        
        return content_lbl
    }
    
    func getTitleLabel() -> UILabel {
        let title_lbl = UILabel()
        title_lbl.textAlignment = .center
        title_lbl.font = getLexarFont(type: .font_heading3)
        title_lbl.textColor = getLexarColor(type: .color_guide_title)
        
        return title_lbl
    }
    
    func initDatas() {
        imageArray = []
        titleArray = [NSLocalizedString("app_filemanager_user_manual_title_1", comment: "")
                        ,NSLocalizedString("app_filemanager_user_manual_title_2", comment: "")
                        ,NSLocalizedString("app_filemanager_user_manual_title_6", comment: "")
                        ,NSLocalizedString("app_filemanager_user_manual_title_5", comment: "")]
        contentArray = [NSLocalizedString("app_filemanager_user_manual_desc_7", comment: "")
                        ,NSLocalizedString("app_filemanager_user_manual_desc_2", comment: "")
                        ,NSLocalizedString("app_filemanager_user_manual_desc_6", comment: "")
                        ,NSLocalizedString("app_filemanager_user_manual_desc_5", comment: "")]
        if kAppCurrentLanguage.contains("zh") {
            for idx in 0..<4 {
                imageArray.append("backup_guide_zh_\(idx)")
            }
        } else {
            for idx in 0..<4 {
                imageArray.append("backup_guide_en_\(idx)")
            }
        }
    }
    
    @objc private func startBtnClicked() {
        self.dismiss(animated: true)
        if self.startCompletion != nil {
            self.startCompletion!()
        }
    }
    
    @objc private func skipBtnClicked() {
        self.dismiss(animated: true)
        if self.startCompletion != nil {
            self.startCompletion!()
        }
    }
    
    @objc func pageControlTapped(_ sender: UIPageControl) {
        let page = sender.currentPage
         guideScrollView.setContentOffset(CGPoint(x: CGFloat(page) * kScreenWidth, y: 0), animated: true)
    }
    
    func getHeight(text: String, font: UIFont, width: CGFloat) -> CGFloat {
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        let boundingBox = text.boundingRect(with: constraintRect,
                                            options: [.usesLineFragmentOrigin, .usesFontLeading],
                                            attributes: [.font: font],
                                            context: nil)
        return ceil(boundingBox.height)
    }
    
}

extension LexarQuickBackGuideController: UIScrollViewDelegate {
    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        
        let totalWidth = UIScreen.main.bounds.size.width * CGFloat((imageArray.count) - 1)
        let offsetX = scrollView.contentOffset.x - totalWidth
        if offsetX > 30 {
            isSliping = true
            UIView.animate(withDuration: 1.0, animations: {
                self.guideScrollView.alpha = 0.0
                var frame = self.guideScrollView.frame
                frame.origin.x = -UIScreen.main.bounds.size.width
                self.guideScrollView.frame = frame
            }) { (_) in
                self.isSliping = false
                self.startBtnClicked()
            }
        }
    }
    
    public func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        let page: Int = Int(scrollView.contentOffset.x / scrollView.bounds.size.width)
        
        pageControl.currentPage = page
        if (imageArray.count) - 1 == page {
            UIView.animate(withDuration: 1.0, animations: {
                self.startButton.alpha  = 1.0
            })
        }
    }
}
