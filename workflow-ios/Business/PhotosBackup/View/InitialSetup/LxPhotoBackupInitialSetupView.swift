//
//  LxPhotoBackupInitialSetupView.swift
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
    case setupBackup = 2
}

@objc protocol LxPhotoBackupInitialSetupViewDelegate: NSObjectProtocol {
    func setupDidFinishSuccessfully()
    @objc optional func didChangePage(to page: PageType)
}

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
//
//    // 主标题
//    private let titleLabel: UILabel = {
//        let label = UILabel()
//        label.font = UIFont.boldSystemFont(ofSize: 20)
//        label.textColor = .black
//        label.textAlignment = .center
//        return label
//    }()
//
//    // 描述文案
//    private let descriptionLabel: UILabel = {
//        let label = UILabel()
//        label.font = UIFont.systemFont(ofSize: 14)
//        label.textColor = .gray
//        label.textAlignment = .center
//        label.numberOfLines = 0
//        return label
//    }()
//
//    // 子页面逻辑视图
//    private var contentView: UIView = UIView()
//
//    // 底部按钮
//    private lazy var nextButton: UIButton = {
//        let btnTitle = pageSource == .settingPage ? "Confirm" : "Next"
//        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
//        btn.isEnabled = true // 设置为可用状态，因为在 settingPage 模式下应直接可点击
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
//        self.backgroundColor = .white
//        if pageSource != .settingPage {
//            addSubview(titleLabel)
//            addSubview(descriptionLabel)
//        }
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
//                make.top.equalToSuperview().offset(20)
//                make.left.right.equalToSuperview().inset(20)
//            }
//
//            descriptionLabel.snp.makeConstraints { make in
//                make.top.equalTo(titleLabel.snp.bottom).offset(10)
//                make.left.right.equalToSuperview().inset(20)
//            }
//
//            scrollView.snp.makeConstraints { make in
//                make.top.equalTo(descriptionLabel.snp.bottom).offset(10)
//                make.left.right.equalToSuperview()
//                make.bottom.equalTo(nextButton.snp.top).offset(-10)
//            }
//        } else {
//            // 如果是 settingPage 模式，UI 上移
//            scrollView.snp.makeConstraints { make in
//                make.top.equalToSuperview().offset(20)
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
//            loadSetupBackupView()
//        } else {
//            // 默认进入 selectDrive 页面
//            updatePage(for: .selectDrive)
//        }
//    }
//
//    // 更新页面内容 (仅在非 settingPage 模式下使用)
//    func updatePage(for page: PageType) {
//        currentPage = page
//        // Safely unwrap the optional delegate method before calling it
//        if let didChangePage = delegate?.didChangePage {
//            didChangePage(page)
//        }
//        
//        switch page {
//        case .selectDrive:
//            titleLabel.text = "Select a Drive"
//            descriptionLabel.text = "Please plug-in and select the external drive for your photos backup"
//            loadSelectDriveView()
//            pageControl.currentPage = 0
//        case .selectAlbums:
//            titleLabel.text = "Select Albums"
//            descriptionLabel.text = "Select the albums you want to back up"
//            loadSelectAlbumsView()
//            pageControl.currentPage = 1
//        case .setupBackup:
//            titleLabel.text = "Backup Setup"
//            descriptionLabel.text = "Set up the rules you want"
//            nextButton.setTitle("Finish", for: .normal)
//            loadSetupBackupView()
//            pageControl.currentPage = 2
//        }
//    }
//
//    // 加载“选择硬盘”页面的视图
//    private func loadSelectDriveView() {
//        contentView.subviews.forEach { $0.removeFromSuperview() }
//
//        let driveView = LexarSelectDriveView()
//        contentView.addSubview(driveView)
//        driveView.snp.makeConstraints { make in
//            make.edges.equalTo(contentView)
//        }
//
//        // 选择了硬盘，启用按钮，并且回调硬盘信息
//        driveView.selectDriveNextClosure = { [weak self] enable, selectedDiskInfo in
//            self?.nextButton.isEnabled = enable
//            self?.nextButton.backgroundColor = enable ? .black : .gray
//            self?.diskInfo = selectedDiskInfo // 更新硬盘信息
//        }
//    }
//
//    // 加载“选择相册”页面的视图
//    private func loadSelectAlbumsView() {
//        contentView.subviews.forEach { $0.removeFromSuperview() }
//
//        let albumsView = LexarSelectPhotosView()
//        contentView.addSubview(albumsView)
//        
//        albumsView.snp.makeConstraints { make in
//            make.top.equalTo(24)
//            make.left.equalToSuperview().offset(24)
//            make.right.equalToSuperview().offset(-24)
//            make.bottom.equalTo(-24)
//        }
//
//        albumsView.selectPhotosNextClosure = { [weak self] albums in
//            self?.selectedAlbumsWithAssets = albums
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(albums)
//            self?.nextButton.isEnabled = true
//            self?.nextButton.backgroundColor = .black
//        }
//    }
//
//    // 加载“备份设置”页面的视图
//    private func loadSetupBackupView() {
//        contentView.subviews.forEach { $0.removeFromSuperview() }
//
//        let setupView = LexarBackupSetupView(frame: .zero, source: pageSource)
//        contentView.addSubview(setupView)
//        setupView.snp.makeConstraints { make in
//            make.edges.equalTo(contentView)
//        }
//
//        setupView.finishClosure = { [weak self] in
//            self?.handleFinishSetup()
//            self?.nextButton.isEnabled = true
//            self?.nextButton.backgroundColor = .black
//        }
//    }
//
//    // 处理完成设置逻辑
//    private func handleFinishSetup() {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
//
//        if let rootURL = self.diskInfo?.findRootDirectory(), rootURL.startAccessingSecurityScopedResource() {
//            defer { rootURL.stopAccessingSecurityScopedResource() }
//
//            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V2(
//                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
//                usbURL: rootURL,
//                progressHandler: { assetId, overallProgress, backedUp, remaining, speed, averageSpeed in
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
//            if let setupView = contentView.subviews.first(where: { $0 is LexarBackupSetupView }) as? LexarBackupSetupView {
//                setupView.finishAction() // 触发备份设置的完成操作
//            }
//        }
//        else
//        {
//            switch currentPage {
//            case .selectDrive:
//                updatePage(for: .selectAlbums)
//            case .selectAlbums:
//                // 调用 LexarSelectPhotosView 中的 nextAction
//                if let albumsView = contentView.subviews.first(where: { $0 is LexarSelectPhotosView }) as? LexarSelectPhotosView {
//                    albumsView.nextAction() // 触发相册选择的下一步操作
//                }
//                updatePage(for: .setupBackup)
//            case .setupBackup:
//                if let setupView = contentView.subviews.first(where: { $0 is LexarBackupSetupView }) as? LexarBackupSetupView {
//                    setupView.finishAction() // 触发备份设置的完成操作
//                }
//            }
//        }
//    }
//}

class LxPhotoBackupInitialSetupView: LXBaseView {

    private var selectedAlbumsWithAssets: [Album] = []
    var pageSource: PageSource
    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?

    var closeClosure: (() -> Void)?
    private var diskInfo: LexarDiskInfo?
    private(set) var currentPage: PageType = .selectDrive
    private let scrollView = UIScrollView()
    private let pageControl = LXPhotoBackupPageControl()
 //
    // Reusable views for each page
    private lazy var driveView: LexarSelectDriveView = {
        let view = LexarSelectDriveView()
        view.selectDriveNextClosure = { [weak self] enable, selectedDiskInfo in
            self?.nextButton.isEnabled = enable
            self?.nextButton.backgroundColor = enable ? .black : .gray
            self?.diskInfo = selectedDiskInfo // 更新硬盘信息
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

    // 主标题
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 20)
        label.textColor = .black
        label.textAlignment = .center
        return label
    }()

    // 描述文案
    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.textColor = .gray
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    // 子页面逻辑视图
    private var contentView: UIView = UIView()

    // 底部按钮
    private lazy var nextButton: UIButton = {
        let btnTitle = pageSource == .settingPage ? "Confirm" : "Next"
        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
        btn.isEnabled = true // 设置为可用状态，因为在 settingPage 模式下应直接可点击
        btn.addTarget(self, action: #selector(nextButtonTapped), for: .touchUpInside)
        return btn
    }()

    // Initialization with PageSource
    init(pageSource: PageSource) {
        self.pageSource = pageSource
        super.init(frame: .zero)
        setupViews()
        setupPage()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // 设置视图
    private func setupViews() {
        self.backgroundColor = .white
        if pageSource != .settingPage {
            addSubview(titleLabel)
            addSubview(descriptionLabel)
        }
        
        pageControl.numberOfPages = 3
        addSubview(scrollView)
        addSubview(pageControl)
        addSubview(nextButton)

        scrollView.addSubview(contentView)
        scrollView.isScrollEnabled = true

        // 布局
        if pageSource != .settingPage {
            titleLabel.snp.makeConstraints { make in
                make.top.equalToSuperview().offset(20)
                make.left.right.equalToSuperview().inset(20)
            }

            descriptionLabel.snp.makeConstraints { make in
                make.top.equalTo(titleLabel.snp.bottom).offset(10)
                make.left.right.equalToSuperview().inset(20)
            }

            scrollView.snp.makeConstraints { make in
                make.top.equalTo(descriptionLabel.snp.bottom).offset(10)
                make.left.right.equalToSuperview()
                make.bottom.equalTo(nextButton.snp.top).offset(-10)
            }
        } else {
            // 如果是 settingPage 模式，UI 上移
            scrollView.snp.makeConstraints { make in
                make.top.equalToSuperview().offset(20)
                make.left.right.equalToSuperview()
                make.bottom.equalTo(nextButton.snp.top).offset(-10)
            }
        }

        contentView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView)
            make.width.equalTo(scrollView)
            make.height.equalTo(500) // 假设内容高度为500，后续可根据页面实际情况调整
        }

        pageControl.snp.makeConstraints { make in
            make.bottom.equalTo(nextButton.snp.top).offset(-10)
            make.centerX.equalToSuperview()
            make.height.equalTo(20)
            make.width.equalTo(150)  // You can adjust this width as needed
        }

        nextButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }
    }

    // 根据 pageSource 设置页面逻辑
    private func setupPage() {
        if pageSource == .settingPage {
            // 隐藏 pageControl 和标题、描述，直接加载备份设置页面
            pageControl.isHidden = true
            nextButton.isHidden = true
            updatePage(for: .setupBackup)
        } else {
            // 默认进入 selectDrive 页面
            updatePage(for: .selectDrive)
        }
    }

    // 更新页面内容 (仅在非 settingPage 模式下使用)
    func updatePage(for page: PageType) {
        currentPage = page

        // Notify the delegate about the page change
        delegate?.didChangePage?(to: page)

        // Prepare the view to load based on the selected page
        let newView: UIView
        switch page {
        case .selectDrive:
            titleLabel.text = "Select a Drive"
            descriptionLabel.text = "Please plug-in and select the external drive for your photos backup"
            newView = driveView
            pageControl.currentPage = 0
            nextButton.setTitle("Next", for: .normal) // Reset to "Next"
        case .selectAlbums:
            titleLabel.text = "Select Albums"
            descriptionLabel.text = "Select the albums you want to back up"
            newView = albumsView
            pageControl.currentPage = 1
            nextButton.setTitle("Next", for: .normal) // Reset to "Next"
        case .setupBackup:
            titleLabel.text = "Backup Setup"
            descriptionLabel.text = "Set up the rules you want"
            newView = setupView
            nextButton.setTitle("Finish", for: .normal)
            pageControl.currentPage = 2
        }

        // Apply animation to transition to the new view
        UIView.transition(with: contentView, duration: 0.2, options: [.transitionCrossDissolve], animations: {
            // Remove the old view (if any) and add the new view
            self.contentView.subviews.forEach { $0.removeFromSuperview() }
            self.contentView.addSubview(newView)

            // Apply layout constraints based on the specific view
            if newView == self.albumsView {
                newView.snp.makeConstraints { make in
                    make.top.equalToSuperview().offset(24)
                    make.left.equalToSuperview().offset(24)
                    make.right.equalToSuperview().offset(-24)
                    make.bottom.equalToSuperview().offset(-24)
                }
            } else {
                newView.snp.makeConstraints { make in
                    make.edges.equalTo(self.contentView)
                }
            }
        }, completion: nil)
    }

    // 处理完成设置逻辑
    private func handleFinishSetup() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)

        if let rootURL = self.diskInfo?.findRootDirectory(), rootURL.startAccessingSecurityScopedResource() {
            defer { rootURL.stopAccessingSecurityScopedResource() }

            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V2(
                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
                usbURL: rootURL,
                progressHandler: { assetId, overallProgress, backedUp, remaining, speed, averageSpeed in
                    print("Backing up asset \(assetId), progress: \(overallProgress * 100)%")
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
        } else {
            print("Failed to access the security-scoped resource.")
        }

        delegate?.setupDidFinishSuccessfully()
    }
    
    // 按下“下一步”按钮
    @objc private func nextButtonTapped() {
        if pageSource == .settingPage {
            // 在 settingPage 模式下只需要完成备份设置
            setupView.finishAction() // 触发备份设置的完成操作
        } else {
            switch currentPage {
            case .selectDrive:
                updatePage(for: .selectAlbums)
            case .selectAlbums:
                albumsView.nextAction() // 触发相册选择的下一步操作
                updatePage(for: .setupBackup)
            case .setupBackup:
                setupView.finishAction()
            }
        }
    }
}
