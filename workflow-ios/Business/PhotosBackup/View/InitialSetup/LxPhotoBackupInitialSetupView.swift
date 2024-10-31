//
//  LxPhotoBackupInitialSetupView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/14.
//

import UIKit

//enum PageSource {
//    case initialSetup
//    case settingPage
//}
//
//@objc enum PageType: Int {
//    case selectDrive = 0
//    case selectAlbums = 1
//    case setupBackup = 2
//}
//
//@objc protocol LxPhotoBackupInitialSetupViewDelegate: NSObjectProtocol {
//    func setupDidFinishSuccessfully()
//    @objc optional func didChangePage(to page: PageType)
//}
//
//class LxPhotoBackupInitialSetupView: LXBaseView {
//
//    private var selectedAlbumsWithAssets: [Album] = []
//    var pageSource: PageSource
//    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?
//
//    var closeClosure: (() -> Void)?
//    private var diskInfo: LexarDiskInfo?
//    private(set) var currentPage: PageType = .selectDrive
//    private let scrollView = UIScrollView()
//    private let pageControl = LXPhotoBackupPageControl()
// //
//    // Reusable views for each page
//    private lazy var driveView: LexarSelectDriveView = {
//        let view = LexarSelectDriveView()
//        view.selectDriveNextClosure = { [weak self] enable, selectedDiskInfo in
//            self?.nextButton.isEnabled = enable
//            self?.nextButton.backgroundColor = enable ? .black : getLexarColor(type: .color_disabled0)
//            self?.diskInfo = selectedDiskInfo // 更新硬盘信息
//        }
//        return view
//    }()
//
//    private lazy var albumsView: LexarSelectPhotosView = {
//        let view = LexarSelectPhotosView()
//        view.selectPhotosNextClosure = { [weak self] albums in
//            self?.selectedAlbumsWithAssets = albums
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(albums)
//            self?.nextButton.isEnabled = true
//            self?.nextButton.backgroundColor = .black
//        }
//        return view
//    }()
//
//    private lazy var setupView: LexarBackupSetupView = {
//        let view = LexarBackupSetupView(frame: .zero, source: pageSource)
//        view.finishClosure = { [weak self] in
//            self?.handleFinishSetup()
//            self?.nextButton.isEnabled = true
//            self?.nextButton.backgroundColor = .black
//        }
//        return view
//    }()
//
//    // 主标题
//    private let titleLabel: UILabel = {
//        let label = UILabel()
//        label.font = UIFont.boldSystemFont(ofSize: 28)
//        label.textColor = .black
//        label.textAlignment = .center
//        return label
//    }()
//
//    // 描述文案
//    private let descriptionLabel: UILabel = {
//        let label = UILabel()
//        label.font = UIFont.systemFont(ofSize: 15)
//        label.textColor = .gray
//        label.textAlignment = .center
//        label.numberOfLines = 0
//        return label
//    }()
//    
//    // Tip label to show on the selectAlbums page
//      private let tipLabel: UILabel = {
//          let label = UILabel()
//          label.text = "*Currently unable to back up iCloud items"
//          label.font = UIFont.systemFont(ofSize: 12)
//          label.textColor = .red
//          label.textAlignment = .center
//          label.isHidden = true // Hidden by default
//          return label
//      }()
//
//    // 子页面逻辑视图
//    private var contentView: UIView = UIView()
//
//    // 底部按钮
//    private lazy var nextButton: UIButton = {
//        let btnTitle = pageSource == .settingPage ? "Confirm" : "Next"
//        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
//        btn.isEnabled = pageSource == .settingPage ? true : false // 设置为可用状态，因为在 settingPage 模式下应直接可点击
//        btn.addTarget(self, action: #selector(nextButtonTapped), for: .touchUpInside)
//        return btn
//    }()
//
//    // Initialization with PageSource
//    init(pageSource: PageSource) {
//        self.pageSource = pageSource
//        super.init(frame: .zero)
//        setupViews()
//        setupPage()
//    }
//
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//
//    // 设置视图
//    private func setupViews() {
//        self.backgroundColor = getLexarColor(type: .color_background0)
//        if pageSource != .settingPage {
//            addSubview(titleLabel)
//            addSubview(descriptionLabel)
//            addSubview(tipLabel)
//        }
//        
//        pageControl.numberOfPages = 3
//        addSubview(scrollView)
//        addSubview(pageControl)
//        addSubview(nextButton)
//
//        scrollView.addSubview(contentView)
//        scrollView.isScrollEnabled = true
//
//        // 布局
//        if pageSource != .settingPage {
//            titleLabel.snp.makeConstraints { make in
//                make.top.equalToSuperview().offset(40)
//                make.left.right.equalToSuperview().inset(20)
//                make.height.equalTo(34)
//            }
//
//            descriptionLabel.snp.makeConstraints { make in
//                make.top.equalTo(titleLabel.snp.bottom).offset(12)
//                make.left.right.equalToSuperview().inset(20)
//                make.height.equalTo(20)
//            }
//            
//            // Position the tipLabel below the description label
//            tipLabel.snp.makeConstraints { make in
//                make.top.equalTo(descriptionLabel.snp.bottom).offset(0)
//                make.left.right.equalToSuperview().inset(20)
//                make.height.equalTo(14)
//            }
//
//            scrollView.snp.makeConstraints { make in
//                make.top.equalTo(descriptionLabel.snp.bottom).offset(24)
//                make.left.right.equalToSuperview()
//                make.bottom.equalTo(nextButton.snp.top).offset(-10)
//            }
//        } else {
//            // 如果是 settingPage 模式，UI 上移
//            scrollView.snp.makeConstraints { make in
//                make.top.equalToSuperview().offset(32)
//                make.left.right.equalToSuperview()
//                make.bottom.equalTo(nextButton.snp.top).offset(-10)
//            }
//        }
//
//        contentView.snp.makeConstraints { make in
//            make.edges.equalTo(scrollView)
//            make.width.equalTo(scrollView)
//            make.height.equalTo(500) // 假设内容高度为500，后续可根据页面实际情况调整
//        }
//
//        pageControl.snp.makeConstraints { make in
//            make.bottom.equalTo(nextButton.snp.top).offset(-10)
//            make.centerX.equalToSuperview()
//            make.height.equalTo(20)
//            make.width.equalTo(150)  // You can adjust this width as needed
//        }
//
//        nextButton.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.bottom.equalTo(-34)
//            make.height.equalTo(52)
//        }
//    }
//
//    // 根据 pageSource 设置页面逻辑
//    private func setupPage() {
//        if pageSource == .settingPage {
//            // 隐藏 pageControl 和标题、描述，直接加载备份设置页面
//            pageControl.isHidden = true
//            nextButton.isHidden = true
//            updatePage(for: .setupBackup)
//        } else {
//            // 默认进入 selectDrive 页面
//            updatePage(for: .selectDrive)
//        }
//    }
//
//    // 更新页面内容 (仅在非 settingPage 模式下使用)
//    func updatePage(for page: PageType) {
//        currentPage = page
//
//        // Notify the delegate about the page change
//        delegate?.didChangePage?(to: page)
//        
//        tipLabel.isHidden = (page != .selectAlbums)
//        // Prepare the view to load based on the selected page
//        let newView: UIView
//        switch page {
//        case .selectDrive:
//            titleLabel.text = "Select a Drive"
//            descriptionLabel.text = "Please plug-in and select the external drive for your photos backup"
//            newView = driveView
//            pageControl.currentPage = 0
//            nextButton.setTitle("Next", for: .normal) // Reset to "Next"
//        case .selectAlbums:
//            titleLabel.text = "Select Albums"
//            descriptionLabel.text = "Select the albums you want to back up"
//            newView = albumsView
//            pageControl.currentPage = 1
//            nextButton.setTitle("Next", for: .normal) // Reset to "Next"
//        case .setupBackup:
//            titleLabel.text = "Backup Setup"
//            descriptionLabel.text = "Set up the rules you want"
//            newView = setupView
//            nextButton.setTitle("Finish", for: .normal)
//            pageControl.currentPage = 2
//        }
//
//        // Apply animation to transition to the new view
//        UIView.transition(with: contentView, duration: 0.2, options: [.transitionCrossDissolve], animations: {
//            // Remove the old view (if any) and add the new view
//            self.contentView.subviews.forEach { $0.removeFromSuperview() }
//            self.contentView.addSubview(newView)
//
//            // Apply layout constraints based on the specific view
//            if newView == self.albumsView {
//                newView.snp.makeConstraints { make in
//                    make.top.equalToSuperview().offset(8)
//                    make.left.equalToSuperview().offset(24)
//                    make.right.equalToSuperview().offset(-24)
//                }
//            } else {
//                newView.snp.makeConstraints { make in
//                    make.edges.equalTo(self.contentView)
//                }
//            }
//        }, completion: nil)
//    }
//
//    // 处理完成设置逻辑
//    private func handleFinishSetup() {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
//
//        if let rootURL = self.diskInfo?.findRootDirectory(), rootURL.startAccessingSecurityScopedResource() {
//            defer { rootURL.stopAccessingSecurityScopedResource() }
//            // TODO:Comic 改成分页试试
//            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V3(
//                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
//                usbURL: rootURL,
//                progressHandler: { assetId, overallProgress, backedUp, remaining, speed, averageSpeed in
//                    print("Backing up asset backedUp:\(backedUp), remaining: \(remaining)%")
//                    print("Backing up asset \(assetId), progress: \(overallProgress * 100)%")
//                },
//                preBackupCompletion: { backedUpItems in
//                    print("Pre-backup completed for 50 items: \(backedUpItems.count) items")
//                },
//                completion: { success, error in
//                    if success {
//                        print("All albums backed up successfully!")
//                    } else {
//                        print("Backup failed: \(String(describing: error?.localizedDescription))")
//                    }
//                }
//            )
//        } else {
//            print("Failed to access the security-scoped resource.")
//        }
//
//        delegate?.setupDidFinishSuccessfully()
//    }
//    
//    // 按下“下一步”按钮
//    @objc private func nextButtonTapped() {
//        if pageSource == .settingPage {
//            // 在 settingPage 模式下只需要完成备份设置
//            setupView.finishAction() // 触发备份设置的完成操作
//        } else {
//            switch currentPage {
//            case .selectDrive:
//                updatePage(for: .selectAlbums)
//            case .selectAlbums:
//                albumsView.nextAction() // 触发相册选择的下一步操作
//                updatePage(for: .setupBackup)
//            case .setupBackup:
//                setupView.finishAction()
//            }
//        }
//    }
//}

// MARK:-- First

enum PageSource {
    case initialSetup
    case settingPage
}

@objc enum PageType: Int {
    case selectDrive = 0
    case selectAlbums = 1
    case setupBackup = 2
}

@objc protocol LxPhotoBackupInitialSetupViewDelegate: NSObjectProtocol {
    func setupDidFinishSuccessfully()
    @objc optional func didChangePage(to page: PageType)
}
//
//class LxPhotoBackupInitialSetupView: LXBaseView, UIScrollViewDelegate {
//    
//    private var selectedAlbumsWithAssets: [Album] = []
//    var pageSource: PageSource
//    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?
//    
//    var closeClosure: (() -> Void)?
//    private var diskInfo: LexarDiskInfo?
//    private(set) var currentPage: PageType = .selectDrive
//    private let scrollView = UIScrollView()
//    private let pageControl = LXPhotoBackupPageControl()
//    
//    private lazy var driveView: LexarSelectDriveView = {
//        let view = LexarSelectDriveView()
//        view.selectDriveNextClosure = { [weak self] enable, selectedDiskInfo in
//            self?.nextButton.isEnabled = enable
//            self?.nextButton.backgroundColor = enable ? .black : getLexarColor(type: .color_disabled0)
//            self?.diskInfo = selectedDiskInfo
//        }
//        return view
//    }()
//    
//    private lazy var albumsView: LexarSelectPhotosView = {
//        let view = LexarSelectPhotosView()
//        view.selectPhotosNextClosure = { [weak self] albums in
//            self?.selectedAlbumsWithAssets = albums
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(albums)
//            self?.nextButton.isEnabled = true
//            self?.nextButton.backgroundColor = .black
//        }
//        return view
//    }()
//    
//    private lazy var setupView: LexarBackupSetupView = {
//        let view = LexarBackupSetupView(frame: .zero, source: pageSource)
//        view.finishClosure = { [weak self] in
//            self?.handleFinishSetup()
//            self?.nextButton.isEnabled = true
//            self?.nextButton.backgroundColor = .black
//        }
//        return view
//    }()
//    
//    private let titleLabel: UILabel = {
//        let label = UILabel()
//        label.font = UIFont.boldSystemFont(ofSize: 28)
//        label.textColor = .black
//        label.textAlignment = .center
//        return label
//    }()
//    
//    private let descriptionLabel: UILabel = {
//        let label = UILabel()
//        label.font = UIFont.systemFont(ofSize: 15)
//        label.textColor = .gray
//        label.textAlignment = .center
//        label.numberOfLines = 0
//        return label
//    }()
//    
//    private let tipLabel: UILabel = {
//        let label = UILabel()
//        label.text = "*Currently unable to back up iCloud items"
//        label.font = UIFont.systemFont(ofSize: 12)
//        label.textColor = .red
//        label.textAlignment = .center
//        label.isHidden = true
//        return label
//    }()
//    
//    private lazy var nextButton: UIButton = {
//        let btnTitle = pageSource == .settingPage ? "Confirm" : "Next"
//        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
//        btn.isEnabled = pageSource == .settingPage ? true : false
//        btn.addTarget(self, action: #selector(nextButtonTapped), for: .touchUpInside)
//        return btn
//    }()
//    
//    init(pageSource: PageSource) {
//        self.pageSource = pageSource
//        super.init(frame: .zero)
//        setupViews()
//        setupScrollView()
//        setupPageViews()
//        setupPage()
//    }
//    
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//    
//    private func setupViews() {
//        self.backgroundColor = getLexarColor(type: .color_background0)
//        if pageSource != .settingPage {
//            addSubview(titleLabel)
//            addSubview(descriptionLabel)
//            addSubview(tipLabel)
//        }
//        
//        pageControl.numberOfPages = 3
//        addSubview(scrollView)
//        addSubview(pageControl)
//        addSubview(nextButton)
//        
//        scrollView.isPagingEnabled = true
//        scrollView.showsHorizontalScrollIndicator = false
//        scrollView.delegate = self
//        
//        if pageSource != .settingPage {
//            titleLabel.snp.makeConstraints { make in
//                make.top.equalToSuperview().offset(40)
//                make.left.right.equalToSuperview().inset(20)
//                make.height.equalTo(34)
//            }
//            
//            descriptionLabel.snp.makeConstraints { make in
//                make.top.equalTo(titleLabel.snp.bottom).offset(12)
//                make.left.right.equalToSuperview().inset(20)
//                make.height.equalTo(20)
//            }
//            
//            tipLabel.snp.makeConstraints { make in
//                make.top.equalTo(descriptionLabel.snp.bottom).offset(0)
//                make.left.right.equalToSuperview().inset(20)
//                make.height.equalTo(14)
//            }
//            
//            scrollView.snp.makeConstraints { make in
//                make.top.equalTo(descriptionLabel.snp.bottom).offset(24)
//                make.left.right.equalToSuperview()
//                make.bottom.equalTo(nextButton.snp.top).offset(-10)
//            }
//        } else {
//            scrollView.snp.makeConstraints { make in
//                make.top.equalToSuperview().offset(32)
//                make.left.right.equalToSuperview()
//                make.bottom.equalTo(nextButton.snp.top).offset(-10)
//            }
//        }
//        
//        pageControl.snp.makeConstraints { make in
//            make.bottom.equalTo(nextButton.snp.top).offset(-10)
//            make.centerX.equalToSuperview()
//            make.height.equalTo(20)
//            make.width.equalTo(150)
//        }
//        
//        nextButton.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.bottom.equalTo(-34)
//            make.height.equalTo(52)
//        }
//    }
//    
//    private func setupScrollView() {
//        scrollView.contentSize = CGSize(width: frame.width * 3, height: frame.height)
//    }
//    
//    private func setupPageViews() {
//        let pages = [driveView, albumsView, setupView]
//        for (index, page) in pages.enumerated() {
//            scrollView.addSubview(page)
//            page.frame = CGRect(
//                x: CGFloat(index) * frame.width,
//                y: 0,
//                width: frame.width,
//                height: scrollView.frame.height
//            )
//        }
//    }
//        
//    private func setupPage() {
//        if pageSource == .settingPage {
//            pageControl.isHidden = true
//            nextButton.isHidden = true
//            scrollToPage(.setupBackup) // 替换 updatePage
//        } else {
//            scrollToPage(.selectDrive) // 替换 updatePage
//        }
//    }
//    
//    func scrollViewDidScroll(_ scrollView: UIScrollView) {
//        let pageIndex = round(scrollView.contentOffset.x / frame.width)
//        pageControl.currentPage = Int(pageIndex)
//        updateLabels(for: PageType(rawValue: pageControl.currentPage) ?? .selectDrive)
//    }
//    
//    private func updateLabels(for page: PageType) {
//        currentPage = page
//        delegate?.didChangePage?(to: page)
//        
//        switch page {
//        case .selectDrive:
//            titleLabel.text = "Select a Drive"
//            descriptionLabel.text = "Please plug-in and select the external drive for your photos backup"
//            tipLabel.isHidden = true
//            nextButton.setTitle("Next", for: .normal)
//        case .selectAlbums:
//            titleLabel.text = "Select Albums"
//            descriptionLabel.text = "Select the albums you want to back up"
//            tipLabel.isHidden = false
//            nextButton.setTitle("Next", for: .normal)
//        case .setupBackup:
//            titleLabel.text = "Backup Setup"
//            descriptionLabel.text = "Set up the rules you want"
//            tipLabel.isHidden = true
//            nextButton.setTitle("Finish", for: .normal)
//        }
//    }
//    
//    private func handleFinishSetup() {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
//        
//        if let rootURL = self.diskInfo?.findRootDirectory(), rootURL.startAccessingSecurityScopedResource() {
//            defer { rootURL.stopAccessingSecurityScopedResource() }
//            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V3(
//                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
//                usbURL: rootURL,
//                progressHandler: { assetId, overallProgress, backedUp, remaining, speed, averageSpeed in
//                    print("Backing up asset backedUp:\(backedUp), remaining: \(remaining)%")
//                },
//                preBackupCompletion: { backedUpItems in
//                    print("Pre-backup completed for 50 items: \(backedUpItems.count) items")
//                },
//                completion: { success, error in
//                    if success {
//                        print("All albums backed up successfully!")
//                    } else {
//                        print("Backup failed: \(String(describing: error?.localizedDescription))")
//                    }
//                }
//            )
//        }
//        delegate?.setupDidFinishSuccessfully()
//    }
//    
//    @objc private func nextButtonTapped() {
//        if pageSource == .settingPage {
//            // 在 settingPage 模式下只需要完成备份设置
//            setupView.finishAction() // 触发备份设置的完成操作
//        } else {
//            switch currentPage {
//            case .selectDrive:
//                scrollToPage(.selectAlbums)
//            case .selectAlbums:
//                albumsView.nextAction() // 触发相册选择的下一步操作
//                scrollToPage(.setupBackup)
//            case .setupBackup:
//                setupView.finishAction()
//            }
//        }
//    }
//    
//    func scrollToPage(_ page: PageType) {
//        let pageIndex = CGFloat(page.rawValue)
//        let offset = CGPoint(x: pageIndex * frame.width, y: 0)
//        scrollView.setContentOffset(offset, animated: true)
//        updateLabels(for: page)
//    }
//}

class LxPhotoBackupInitialSetupView: LXBaseView, UIScrollViewDelegate {

    private var selectedAlbumsWithAssets: [Album] = []
    var pageSource: PageSource
    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?

    var closeClosure: (() -> Void)?
    private var diskInfo: LexarDiskInfo?
    private(set) var currentPage: PageType = .selectDrive
    private let scrollView = UIScrollView()
    private let pageControl = LXPhotoBackupPageControl()

    private lazy var driveView: LexarSelectDriveView = {
        let view = LexarSelectDriveView()
        view.selectDriveNextClosure = { [weak self] enable, selectedDiskInfo in
            self?.nextButton.isEnabled = enable
            self?.nextButton.backgroundColor = enable ? .black : getLexarColor(type: .color_disabled0)
            self?.diskInfo = selectedDiskInfo
        }
        return view
    }()

    private lazy var albumsView: LexarSelectPhotosView = {
        let view = LexarSelectPhotosView()
        view.selectPhotosNextClosure = { [weak self] albums in
            self?.selectedAlbumsWithAssets = albums
            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(albums)
            self?.nextButton.isEnabled = true
            self?.nextButton.backgroundColor = .black
        }
        return view
    }()

    private lazy var setupView: LexarBackupSetupView = {
        let view = LexarBackupSetupView(frame: .zero, source: pageSource)
        view.finishClosure = { [weak self] in
            self?.handleFinishSetup()
            self?.nextButton.isEnabled = true
            self?.nextButton.backgroundColor = .black
        }
        return view
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 28)
        label.textColor = .black
        label.textAlignment = .center
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15)
        label.textColor = .gray
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private let tipLabel: UILabel = {
        let label = UILabel()
        label.text = "*Currently unable to back up iCloud items"
        label.font = UIFont.systemFont(ofSize: 12)
        label.textColor = .red
        label.textAlignment = .center
        label.isHidden = true
        return label
    }()

    private lazy var nextButton: UIButton = {
        let btnTitle = pageSource == .settingPage ? "Confirm" : "Next"
        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
        btn.isEnabled = pageSource == .settingPage ? true : false
        btn.addTarget(self, action: #selector(nextButtonTapped), for: .touchUpInside)
        return btn
    }()

    init(pageSource: PageSource) {
        self.pageSource = pageSource
        super.init(frame: .zero)
        setupViews()
        setupPage()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        if pageSource != .settingPage {
            addSubview(titleLabel)
            addSubview(descriptionLabel)
            addSubview(tipLabel)
        }

        pageControl.numberOfPages = 3
        addSubview(scrollView)
        addSubview(pageControl)
        addSubview(nextButton)

        scrollView.isPagingEnabled = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.delegate = self
        scrollView.isScrollEnabled = false

        if pageSource != .settingPage {
            titleLabel.snp.makeConstraints { make in
                make.top.equalToSuperview().offset(40)
                make.left.right.equalToSuperview().inset(20)
                make.height.equalTo(34)
            }

            descriptionLabel.snp.makeConstraints { make in
                make.top.equalTo(titleLabel.snp.bottom).offset(12)
                make.left.right.equalToSuperview().inset(20)
                make.height.equalTo(20)
            }

            tipLabel.snp.makeConstraints { make in
                make.top.equalTo(descriptionLabel.snp.bottom).offset(0)
                make.left.right.equalToSuperview().inset(20)
                make.height.equalTo(14)
            }

            scrollView.snp.makeConstraints { make in
                make.top.equalTo(descriptionLabel.snp.bottom).offset(24)
                make.left.right.equalToSuperview()
                make.bottom.equalTo(nextButton.snp.top).offset(-10)
            }
        } else {
            scrollView.snp.makeConstraints { make in
                make.top.equalToSuperview().offset(32)
                make.left.right.equalToSuperview()
                make.bottom.equalTo(nextButton.snp.top).offset(-10)
            }
        }

        pageControl.snp.makeConstraints { make in
            make.bottom.equalTo(nextButton.snp.top).offset(-10)
            make.centerX.equalToSuperview()
            make.height.equalTo(20)
            make.width.equalTo(150)
        }

        nextButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }

        setupPageViews()
    }

    private func setupPageViews() {
        let pages: [UIView] = pageSource == .settingPage ? [setupView] : [driveView, albumsView, setupView]
        for (index, page) in pages.enumerated() {
            scrollView.addSubview(page)
            page.translatesAutoresizingMaskIntoConstraints = false
            
            // 设置不同的布局规则：albumsView 需要内边距，其它视图填充整个页面
            if page == albumsView {
                page.snp.makeConstraints { make in
                    make.width.equalTo(self.snp.width).offset(-48) // 减去左右边距24+24
                    make.height.equalTo(albumsView.dynamicHeight) // 适应两行高度
                    make.top.equalTo(scrollView.snp.top).offset(8)  // 顶部偏移
                    make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width + 24) // 左边距偏移
                }
            } else {
                page.snp.makeConstraints { make in
                    make.width.equalTo(self.snp.width)
                    make.height.equalTo(scrollView.snp.height)
                    make.top.equalTo(scrollView.snp.top)
                    make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width)
                }
            }
        }
    }
    
    
    private func updatePageLayouts() {
        let pages: [UIView] = pageSource == .settingPage ? [setupView] : [driveView, albumsView, setupView]
        for (index, page) in pages.enumerated() {
            page.snp.remakeConstraints { make in
                if page == albumsView {
                    make.width.equalTo(self.snp.width).offset(-48) // 减去左右边距24+24
                    make.height.equalTo(albumsView.dynamicHeight) // 适应两行高度
                    make.top.equalTo(scrollView.snp.top).offset(8)  // 顶部偏移
                    make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width + 24) // 左边距偏移
                } else {
                    make.width.equalTo(self.snp.width)
                    make.height.equalTo(scrollView.snp.height)
                    make.top.equalTo(scrollView.snp.top)
                    make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width)
                }
            }
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        if pageSource == .settingPage {
            scrollView.contentSize = CGSize(width: frame.width, height: scrollView.bounds.height)
        } else {
            scrollView.contentSize = CGSize(width: frame.width * 3, height: scrollView.bounds.height)
        }
        
        updatePageLayouts()
        scrollToPage(currentPage)
    }

    private func setupPage() {
        if pageSource == .settingPage {
            pageControl.isHidden = true
            nextButton.isHidden = true
            scrollToPage(.setupBackup)
        } else {
            pageControl.currentPage = 0
            scrollToPage(.selectDrive)
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let pageIndex = round(scrollView.contentOffset.x / frame.width)
        pageControl.currentPage = Int(pageIndex)
        updateLabels(for: PageType(rawValue: pageControl.currentPage) ?? .selectDrive)
    }

    private func updateLabels(for page: PageType) {
        currentPage = page
        delegate?.didChangePage?(to: page)
        
        if pageSource == .settingPage {
            titleLabel.text = "Backup Setup"
            descriptionLabel.text = "Set up the rules you want"
            tipLabel.isHidden = true
            nextButton.setTitle("Confirm", for: .normal)
        } else {
            switch page {
            case .selectDrive:
                titleLabel.text = "Select a Drive"
                descriptionLabel.text = "Please plug-in and select the external drive for your photos backup"
                tipLabel.isHidden = true
                nextButton.setTitle("Next", for: .normal)
            case .selectAlbums:
                titleLabel.text = "Select Albums"
                descriptionLabel.text = "Select the albums you want to back up"
                tipLabel.isHidden = false
                nextButton.setTitle("Next", for: .normal)
            case .setupBackup:
                titleLabel.text = "Backup Setup"
                descriptionLabel.text = "Set up the rules you want"
                tipLabel.isHidden = true
                nextButton.setTitle("Finish", for: .normal)
            }
        }
    }

    @objc private func nextButtonTapped() {
        if pageSource == .settingPage {
            setupView.finishAction()
        } else {
            switch currentPage {
            case .selectDrive:
                scrollToPage(.selectAlbums)
            case .selectAlbums:
                albumsView.nextAction()
                scrollToPage(.setupBackup)
            case .setupBackup:
                setupView.finishAction()
            }
        }
    }

    func scrollToPage(_ page: PageType) {
        guard pageSource != .settingPage else { return }
        
        let pageIndex = CGFloat(page.rawValue)
        let offset = CGPoint(x: pageIndex * bounds.width, y: 0)
        scrollView.setContentOffset(offset, animated: true)
        updateLabels(for: page)
    }

//    private func handleFinishSetup() {
//        // Handle completion of setup
//        delegate?.setupDidFinishSuccessfully()
//    }
    
    private func handleFinishSetup() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
        
        if let rootURL = self.diskInfo?.findRootDirectory(), rootURL.startAccessingSecurityScopedResource() {
            defer { rootURL.stopAccessingSecurityScopedResource() }
            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V3(
                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
                usbURL: rootURL,
                progressHandler: { assetId, overallProgress, backedUp, remaining, speed, averageSpeed in
                    print("Backing up asset backedUp:\(backedUp), remaining: \(remaining)")
                },
                preBackupCompletion: { backedUpItems in
                    print("Pre-backup completed for 50 items: \(backedUpItems.count) items")
                },
                completion: { success, error in
                    if success {
                        print("All albums backed up successfully!")
                    } else {
                        print("Backup failed: \(String(describing: error?.localizedDescription))")
                    }
                }
            )
        }
        delegate?.setupDidFinishSuccessfully()
    }
}
