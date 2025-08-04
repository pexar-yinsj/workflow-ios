//
//  LXAlbumBackupSetupView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/14.
//

import UIKit
import Photos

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
    private var diskInfo: LXDiskInfo?
    private let nextButtonDebouncer = LXDebouncer(delay: 2.0)            // 防抖

    var closeClosure: (() -> Void)?
    private(set) var currentPage: PageType = .selectDrive
    private let scrollView = UIScrollView()
    private let pageControl = LXPhotoBackupPageControl()

    private lazy var driveView: LXSelectDriveView = {
        let view = LXSelectDriveView()
        view.selectDriveNextClosure = { [weak self] enable,selectedDiskInfo in
            self?.nextButton.isEnabled = enable
            self?.nextButton.backgroundColor = enable ? .black : getLexarColor(type: .color_disabled0)
            self?.diskInfo = selectedDiskInfo
        }
        return view
    }()

    lazy var albumsView: LXSelectAlbumView = {
        let view = LXSelectAlbumView()
        view.delegate = self
        view.selectAlbumsNextClosure = { [weak self] in
            self?.nextButton.isEnabled = true
            self?.nextButton.backgroundColor = .black
        }
        return view
    }()

    private lazy var setupView: LXSelectBackupRuleView = {
        let view = LXSelectBackupRuleView(frame: .zero, source: pageSource)
        view.finishClosure = { [weak self] in
            self?.nextButton.isEnabled = true
            self?.nextButton.backgroundColor = .black
            self?.handleFinishSetup()
        }
        return view
    }()

    private let contentView: UIView = {
        let contentView = UIView()
        return contentView
    }()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 28)
        label.textColor = .black
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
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
        label.attributedText = "app_album_icloud_can_not_backup".lx_localized().boldSubstring(substring: "iCloud", normalFontSize: 11, boldFontSize: 11, color: getLexarColor(type: .color_text1))
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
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
//        if (self.pageSource == .initialSetup) {
//            // 清除之前本地存储的备份信息
//            LXAlbumBackupSetManager.shared.clearAlbumBackupLocalSet()
//        }
        super.init(frame: .zero)
        setupViews()
        setupPage()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
       print(message: "[deinit]--LXAlbumBackupSetupView")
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
        
        if pageSource == .settingPage {
            scrollView.addSubview(contentView)
            contentView.addSubview(setupView)
            scrollView.snp.makeConstraints { make in
                make.top.equalTo(32)
                make.left.right.equalToSuperview()
                make.bottom.equalTo(-96)
            }
            
            contentView.snp.makeConstraints { make in
                make.edges.equalTo(scrollView)
                make.width.equalTo(scrollView)
            }
        }
        
        if pageSource == .initialSetup {
            let pages = [driveView, albumsView, setupView]
            for page in pages {
                scrollView.addSubview(page)
                page.translatesAutoresizingMaskIntoConstraints = false
            }
        }
        updatePageLayouts((pageSource == .settingPage) ? .selectBackupRule : .selectDrive)
    }
    
    private func updatePageLayouts(_ page: PageType) {
        
        if pageSource == .settingPage {
            let setupViewHeight =  kScreenHeight - 32 - 96 - 46
            setupView.snp.makeConstraints { make in
                make.top.left.right.equalToSuperview()
                make.height.equalTo(setupViewHeight)
            }
        }
        
        if pageSource == .initialSetup {
            titleLabel.snp.makeConstraints { make in
                make.top.equalToSuperview().offset(40)
                make.left.right.equalToSuperview().inset(20)
            }

            descriptionLabel.snp.makeConstraints { make in
                make.top.equalTo(titleLabel.snp.bottom).offset(12)
                make.left.right.equalToSuperview().inset(20)
            }
            
            tipLabel.snp.makeConstraints { make in
                make.top.equalTo(descriptionLabel.snp.bottom).offset(0)
                make.left.right.equalToSuperview().inset(20)
            }

            let scrollViewTop = (page == .selectAlbums) ? tipLabel.snp.bottom : descriptionLabel.snp.bottom
            scrollView.snp.makeConstraints { make in
                make.top.equalTo(scrollViewTop).offset(24)
                make.left.right.equalToSuperview()
                make.bottom.equalTo(nextButton.snp.top).offset(-10)
            }
            
            let pages = [driveView, albumsView, setupView]
            for (index, subPage) in pages.enumerated() {
                subPage.snp.remakeConstraints { make in
                    if subPage == albumsView {
                        make.width.equalTo(self.snp.width).offset(-48) // 减去左右边距24+24
                        make.top.equalTo(scrollView.snp.top).offset(8)  // 顶部偏移
                        make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width + 24) // 左边距偏移
                        make.bottom.equalTo(scrollView.snp.bottom).offset(-46)
                    } else {
                        make.width.equalTo(self.snp.width)
                        make.bottom.equalTo(scrollView.snp.bottom).offset(-46)
                        make.top.equalTo(scrollView.snp.top)
                        make.left.equalTo(scrollView).offset(CGFloat(index) * scrollView.bounds.width)
                    }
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
        
        updatePageLayouts(currentPage)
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
//            descriptionLabel.text = "app_album_set_up_the_rules_tip".lx_localized()
            descriptionLabel.isHidden = true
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
//                descriptionLabel.text = "app_album_set_up_the_rules_tip".lx_localized()
                descriptionLabel.isHidden = true
                nextButton.setTitle("finish".lx_localized(), for: .normal)
                tipLabel.isHidden = true
            }
        }
    }

    @objc private func nextButtonTapped() {
        nextButtonDebouncer.call {
            if self.pageSource == .settingPage {
                self.setupView.finishAction()
            } else {
                switch self.currentPage {
                case .selectDrive:
                    self.checkPhotoLibraryAccessAndLoadAlbums()
                case .selectAlbums:
                    // 先检查是否掉盘
                    LXActivityIndicator.shared.show()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                        guard let self = self else { return }
                        LXActivityIndicator.shared.hide()
                        let isBackupedSSDAccessible = LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
                        if !isBackupedSSDAccessible {
                            self.nextButton.isEnabled = false
                            self.diskInfo = nil
                            return
                        }
                        self.albumsView.nextAction()
                        self.scrollToPage(.selectBackupRule)
                    }
                case .selectBackupRule:
                    self.setupView.finishAction()
                }
            }
        }
    }

    func scrollToPage(_ page: PageType) {
        guard pageSource != .settingPage else { return }
        
        let pageIndex = CGFloat(page.rawValue)
        let offset = CGPoint(x: pageIndex * bounds.width, y: 0)
        scrollView.setContentOffset(offset, animated: true)
        updateLabels(for: page)
        if page == .selectBackupRule {
            setupView.refreshBackupRuleView()
        }
    }
    
    // 设置完备份规则后点击 Finish 进入备份页面
    private func handleFinishSetup() {
        // 将备份规则存储到本地
        LXAlbumBackupSetManager.shared.saveAlbumBackupSetToLocal()
        if let rootURL = self.diskInfo?.findRootDirectory(),
           rootURL.startAccessingSecurityScopedResource(),
           let selectedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums() {
            defer { rootURL.stopAccessingSecurityScopedResource() }
            
            print(message: "[initializeSystemAlbum-handleFinishSetup]--begin")
            // 查询并初始化系统相册
            // 需要先删除磁盘中文件被删除对应的数据库的记录
            LXPhotoBackupManager.shared?.scanDatabaseAndReset { needRefreshData in
                LXPhotosAccess.shared?.initializeAllSystemAlbumMediaItems(selectedAlbums: selectedAlbums) { unbackedAssets in
                    // 处理 unbackedItems，这是未备份的媒体项数组
                    if unbackedAssets == nil {
                        print(message: "[initializeSystemAlbum]--unbackedItems: nil")
                    } else {
                        print(message: "[initializeSystemAlbum-handleFinishSetup]--unbackedItems:\(unbackedAssets.count)")
                    }
                    
                    // 刷新系统相册列表
                    self.delegate?.reloadDataSourceForSystemAlbum()
                    
                    // 检查有没有数据要备份
                    if unbackedAssets == nil || unbackedAssets.isEmpty {
                        print("[initializeAllSystemAlbumMediaItems]-- No unbacked assets found.")
                        self.delegate?.setupDidFetchNoUnbackedMediaItems()
                        return
                    }
            
                    let isExternalDriveReadOnly = LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly()
                    if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() || isExternalDriveReadOnly {
                        print(message: "[backupAlbumsToSSD_V4] -- Auto backup not enabled.")
                        //                        completion(false, nil)
                        // 在所有分页加载完成后才更新状态
                        LXPhotoBackupManager.shared?.currentBackupStatus = .pending
                        // 缓存待备份的assets
                        LXPhotoBackupManager.shared?.updateUnbackedAssets(with:unbackedAssets)
                        // 通知备份主界面刷新
                        NotificationCenter.default.post(name: .autoBackupNotEnabled, object: nil, userInfo: [
                            "status": "pending",
                            "totalItems": unbackedAssets.count,
                            "message": "Auto backup is not enabled. Backup process is pending."
                        ])
                        
                        if isExternalDriveReadOnly {
                            DispatchQueue.main.async {
                                LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
                            }
                        }
                        
                        return
                    }
                    
                    // 接入改造成backupAlbumsToSSD_V4
                    LXPhotoBackupManager.shared?.backupAlbumsToSSD_V4(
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
                            
                        }, sizeCalculationCompletion:{ totalSize in
                            print(message: "[handleFinishSetup--sizeCalculationCompletion]--Total size of assets: \(totalSize) bytes")
                            self.delegate?.updateTotalSizeOfBackingUpMediaItems?(to: totalSize)
                        }
                    )
                }
            }
        }
        delegate?.setupDidFinishSuccessfully()
    }
    
    
    /// 检查相册权限，并加载手机相册
    private func checkPhotoLibraryAccessAndLoadAlbums () {
        // 先检查是否掉盘
        if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false) {
            self.nextButton.isEnabled = false
            self.diskInfo = nil
            return
        }
        driveView.stopDiskMonitoring()
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if status == .authorized {
                // 允许完全访问
                let systemAlbums = LXPhotosAccess.shared?.loadAlbums() ?? []
                runOnMainThread {
                    self.nextButton.isEnabled = true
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
                // 受限访问或无权限
                // 引导用户去开启权限
                runOnMainThread {
                    self.nextButton.isEnabled = false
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
//        self.nextButton.isEnabled = false
    }
    
    func didLimitedPhotoLibraryAccess(albumCount: Int)
    {
//        self.nextButton.isEnabled = albumCount > 0 ? true : false
    }
    
    /// 通知是否可以进行下一步（至少选择了一个相册）
    func albumSelectionDidChange(canProceed: Bool)
    {
        print(message: "[albumSelectionDidChange]-- canProceed:\(canProceed)")
        self.nextButton.isEnabled = canProceed
    }
}
