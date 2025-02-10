//
//  LXAlbumBackupSetupView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/14.
//

import UIKit

enum PageSource {
    case initialSetup
    case settingPage
}

@objc enum PageType: Int {
    case selectDrive = 0
    case selectAlbums = 1
    case selectBackupRule = 2
}

@objc protocol LXAlbumBackupSetupViewDelegate: NSObjectProtocol {
    func setupDidFinishSuccessfully()
    func setupDidFetchNoUnbackedMediaItems()
    
    func reloadDataSourceForSystemAlbum()
    @objc optional func didChangePage(to page: PageType)
    @objc optional func updateTotalSizeOfBackingUpMediaItems(to totalSize: Int64)
    @objc optional func updateBackingUpProgressWith(completedPhotos: Int, totalItems: Int, progress: Double, speed: Double, remainingTime: String)
}

class LXAlbumBackupSetupView: LXBaseView, UIScrollViewDelegate, LXSelectAlbumViewDelegate {

    var pageSource: PageSource
    weak var delegate: LXAlbumBackupSetupViewDelegate?

    var closeClosure: (() -> Void)?
    private(set) var currentPage: PageType = .selectDrive
    private let scrollView = UIScrollView()
    private let pageControl = LXPhotoBackupPageControl()

    private lazy var driveView: LXSelectDriveView = {
        let view = LXSelectDriveView()
        view.selectDriveNextClosure = { [weak self] enable in
            self?.nextButton.isEnabled = enable
            self?.nextButton.backgroundColor = enable ? .black : getLexarColor(type: .color_disabled0)
        }
        return view
    }()

    lazy var albumsView: LXSelectAlbumView = {
        let view = LXSelectAlbumView()
        view.delegate = self
        view.selectAlbumsNextClosure = { [weak self] in
            let isDiskAccessible = LXPhotoBackupManager.shared.isBackupedSSDAccessible()
            self?.nextButton.isEnabled = isDiskAccessible
            self?.nextButton.backgroundColor = isDiskAccessible ? .black : getLexarColor(type: .color_disabled0)
        }
        return view
    }()

    private lazy var setupView: LXSelectBackupRuleView = {
        let view = LXSelectBackupRuleView(frame: .zero, source: pageSource)
        view.finishClosure = { [weak self] in
            let isDiskAccessible = LXPhotoBackupManager.shared.isBackupedSSDAccessible()
            if isDiskAccessible {
                self?.nextButton.isEnabled = true
                self?.nextButton.backgroundColor = .black
                self?.handleFinishSetup()
            } else {
                self?.nextButton.isEnabled = false
                self?.nextButton.backgroundColor = getLexarColor(type: .color_disabled0)
            }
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
        label.textColor = getLexarColor(type: .color_text1)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.translatesAutoresizingMaskIntoConstraints = false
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
    
    lazy var nextButton: UIButton = {
        let btnTitle = pageSource == .settingPage ? "confirm".lx_localized() : "next".lx_localized()
        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
        btn.isEnabled = pageSource == .settingPage ? true : false
        btn.addTarget(self, action: #selector(nextButtonTapped), for: .touchUpInside)
        return btn
    }()

    init(pageSource: PageSource) {
        self.pageSource = pageSource
        if (self.pageSource == .initialSetup) {
            // 清除之前本地存储的备份信息
            LXAlbumBackupSetManager.shared.clearAlbumBackupLocalSet()
        }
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
                make.height.equalTo(40)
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
                    make.top.equalTo(scrollView.snp.top).offset(8)  // 顶部偏移
                    make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width + 24) // 左边距偏移
                    make.bottom.equalTo(nextButton.snp.top).offset(-56) // 距离 nextButton 顶部 56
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
                    make.top.equalTo(scrollView.snp.top).offset(8)  // 顶部偏移
                    make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width + 24) // 左边距偏移
                    make.bottom.equalTo(nextButton.snp.top).offset(-56) // 距离 nextButton 顶部 56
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
            scrollToPage(.selectBackupRule)
        } else {
            pageControl.currentPage = 0
            scrollToPage(.selectDrive)
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let pageIndex = round(scrollView.contentOffset.x / frame.width)
        pageControl.currentPage = Int(pageIndex)
//        updateLabels(for: PageType(rawValue: pageControl.currentPage) ?? .selectDrive)
    }

    private func updateLabels(for page: PageType) {
        currentPage = page
        delegate?.didChangePage?(to: page)
        
        if pageSource == .settingPage {
            titleLabel.text = "app_album_backup_setup".lx_localized()
            descriptionLabel.text = "app_album_set_up_the_rules_tip".lx_localized()
            tipLabel.isHidden = true
            nextButton.setTitle("confirm".lx_localized(), for: .normal)
        } else {
            switch page {
            case .selectDrive:
                titleLabel.text = "app_album_select_a_driver".lx_localized()
                descriptionLabel.text = "app_album_select_destination_tip".lx_localized()
                tipLabel.isHidden = true
                nextButton.setTitle("next".lx_localized(), for: .normal)
            case .selectAlbums:
                titleLabel.text = "app_album_select_phone_albums".lx_localized()
                descriptionLabel.text = "app_album_select_albums_tip".lx_localized()
                nextButton.setTitle("next".lx_localized(), for: .normal)
                tipLabel.isHidden = false
                
                // Load albums only when this page becomes visible
                albumsView.loadAlbumsIfNeeded()
            case .selectBackupRule:
                titleLabel.text = "app_album_backup_setup".lx_localized()
                descriptionLabel.text = "app_album_set_up_the_rules_tip".lx_localized()
                nextButton.setTitle("finish".lx_localized(), for: .normal)
                tipLabel.isHidden = true
            }
        }
    }

    @objc private func nextButtonTapped() {
        if pageSource == .settingPage {
            setupView.finishAction()
        } else {
            switch currentPage {
            case .selectDrive:
                checkPhotoLibraryAccessAndLoadAlbums()
            case .selectAlbums:
                albumsView.nextAction()
                scrollToPage(.selectBackupRule)
            case .selectBackupRule:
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
    
    // 设置完备份规则后点击 Finish 进入备份页面
    private func handleFinishSetup() {
        // 将备份规则存储到本地
        LXAlbumBackupSetManager.shared.saveAlbumBackupSetToLocal()
        if let rootURL = LXAlbumBackupSetManager.shared.getAlbumBackupSelecteSsdDiskRootUrl(),
           rootURL.startAccessingSecurityScopedResource(),
           let selectedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums() {
            defer { rootURL.stopAccessingSecurityScopedResource() }
            
            print(message: "[initializeSystemAlbum-handleFinishSetup]--begin")
            // 查询并初始化系统相册
            LXPhotosAccess.shared.initializeAllSystemAlbumMediaItems(selectedAlbums: selectedAlbums) { unbackedAssets in
                // 处理 unbackedItems，这是未备份的媒体项数组
                print(message: "[initializeSystemAlbum-handleFinishSetup]--unbackedItems:\(unbackedAssets.count)")
                
                // 刷新系统相册列表
                DispatchQueue.main.async {
                    //                           self.backupPhotoListView.updateDataSourceForSystemAlbum()
                    self.delegate?.setupDidFinishSuccessfully()
                }
                
                // 检查有没有数据要备份
                if unbackedAssets.isEmpty {
                    print("[initializeAllSystemAlbumMediaItems]-- No unbacked assets found.")
                    self.delegate?.setupDidFetchNoUnbackedMediaItems()
                    return
                }
        
                if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() {
                    print(message: "[backupAlbumsToSSD_V4] -- Auto backup not enabled.")
                    //                        completion(false, nil)
                    // 在所有分页加载完成后才更新状态
                    LXPhotoBackupManager.shared.currentBackupStatus = .pending
                    // 缓存待备份的assets
                    LXPhotoBackupManager.shared.updateUnbackedAssets(with:unbackedAssets)
                    // 通知备份主界面刷新
                    NotificationCenter.default.post(name: .autoBackupNotEnabled, object: nil, userInfo: [
                        "status": "pending",
                        "totalItems": unbackedAssets.count,
                        "message": "Auto backup is not enabled. Backup process is pending."
                    ])
                    
                    return
                }
                
                // 接入改造成backupAlbumsToSSD_V4
                LXPhotoBackupManager.shared.backupAlbumsToSSD_V4(
                    unbackedAssets: unbackedAssets,
                    usbURL: rootURL,
                    progressHandler: { assetId, overallProgress, backedUp, remaining, speed, remainingTime in
                        runOnMainThread {
                            self.delegate?.updateBackingUpProgressWith?(completedPhotos: backedUp, totalItems: (backedUp + remaining), progress: overallProgress, speed: speed ,remainingTime: remainingTime)
                        }
                    },
                    completion: { success, error in
                        if success {
                            print("All albums backed up successfully!")
                        } else {
                            print("Backup failed: \(String(describing: error?.localizedDescription))")
                        }
                        
                        //                               let backupFolderURL = LXPhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: rootURL)
                        //                               // 启动扫描磁盘统计和同步本地磁盘文件记录到数据库
                        //                               LXExternalSSDMediaAccess.shared.startScanAndSyncMediaFiles(from: backupFolderURL) { success in
                        //                                   if success {
                        //                                       print("[checkAndScanForUnbackedAssets_V2] Scan and sync completed.")
                        //                                   } else {
                        //                                       print("[checkAndScanForUnbackedAssets_V2] Scan and sync was cancelled or failed.")
                        //                                   }
                        //                               }
                        
                    }, sizeCalculationCompletion:{ totalSize in
                        print(message: "[handleFinishSetup--sizeCalculationCompletion]--Total size of assets: \(totalSize) bytes")
                        self.delegate?.updateTotalSizeOfBackingUpMediaItems?(to: totalSize)
                    }
                )
            }
        }
        delegate?.setupDidFinishSuccessfully()
    }
    
    
    /// 检查相册权限，并加载手机相册
    private func checkPhotoLibraryAccessAndLoadAlbums () {
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if granted {
                let systemAlbums = LXPhotosAccess.shared.loadAlbums()
                runOnMainThread {
                    if !systemAlbums.isEmpty {
                        // 有权限且有相册时跳转选择相册页面
                        self.scrollToPage(.selectAlbums)
                    } else {
                        // 有权限无相册时直接跳转到备份设置页
                        self.albumsView.nextAction()
                        self.scrollToPage(.selectBackupRule)
                    }
                }
            } else {
                // 没有权限时跳转选择相册页面，会引导用户去开启权限
                runOnMainThread {
                    self.scrollToPage(.selectAlbums)
                }
            }
        }
    }
    
    // MARK:-- LXSelectAlbumViewDelegate
    func didGrantPhotoLibraryAccess(){
//        self.nextButton.isEnabled = true
    }
    
    func didDenyPhotoLibraryAccess(){
        self.nextButton.isEnabled = false
    }
    
    func didLimitedPhotoLibraryAccess(albumCount: Int)
    {
//        self.nextButton.isEnabled = albumCount > 0 ? true : false
    }
}
