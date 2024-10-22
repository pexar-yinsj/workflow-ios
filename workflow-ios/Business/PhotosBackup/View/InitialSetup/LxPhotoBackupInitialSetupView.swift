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

enum PageType {
    case selectDrive
    case selectAlbums
    case setupBackup
}

protocol LxPhotoBackupInitialSetupViewDelegate: AnyObject {
    func setupDidFinishSuccessfully()
}

//class LxPhotoBackupInitialSetupView: UIView {
//    private var selectedAlbumsWithAssets: [Album] = []
//    var pageSource: PageSource = .initialSetup
//    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?
//    
//    var closeClosure: (() -> Void)?
//    
//    private var isDocumentPickerPresented = false
//    
//    // Data
//    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//    
//    // Lazy loaded views
//    private lazy var stepper: LexarStepperView = {
//        let stepper = LexarStepperView()
//        return stepper
//    }()
//    
//    private lazy var selectDrive: LexarSelectDriveView = {
//        let selectDrive = LexarSelectDriveView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
//        return selectDrive
//    }()
//    
//    private lazy var selectPhotos: LexarSelectPhotosView = {
//        let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
//        return selectPhotos
//    }()
//    
//    private lazy var backSetupView: LexarBackupSetupView = {
//        let setup = LexarBackupSetupView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight), source: self.pageSource)
//        return setup
//    }()
//    
//    // Initialization with PageSource
//    init(pageSource: PageSource) {
//        self.pageSource = pageSource
//        super.init(frame: .zero)
//        createSubviews()
//    }
//    
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//    
//    // MARK: - Create Subviews
//    private func createSubviews() {
//        switch pageSource {
//        case .initialSetup:
//            addSubview(stepper)
//            addSubview(selectDrive)
//            addSubview(selectPhotos)
//            addSubview(backSetupView)
//            setupStepper()
//            configureStepperViews()
//        case .settingPage:
//            addSubview(backSetupView)
//            configureBackSetupView()  // The missing method is added here
//        }
//    }
//    
//    // MARK: - Stepper Setup
//    private func setupStepper() {
//        // Stepper setup code
////        stepper.titleChangedClosure = { [weak self] title in
////            // Update the view title based on the stepper's current title (if needed)
////        }
////        
////        stepper.backClosure = { [weak self] in
////            if self?.stepper.getCurrentPage() ?? 0 <= 0 {
////                self?.closeClosure?() // Dismiss if on the first page
////            } else {
////                self?.stepper.backAction()
////            }
////        }
//    }
//    
//    // Configure Stepper Views
//    private func configureStepperViews() {
//        configureStepperActions()
//        configureBackSetupViewActions()
//        
//        stepper.snp.makeConstraints { make in
//            make.left.right.bottom.equalTo(0)
//            make.top.equalToSuperview().offset(32)
//        }
//        
//        stepper.configureScrollView(with: [selectDrive, selectPhotos, backSetupView], titles: ["Backup Destination", "Select Phone Albums", "Backup Setup"])
//    }
//    
//    // MARK: - Stepper Actions Configuration
//    private func configureStepperActions() {
//        selectDrive.selectDriveClosure = { [self] in
//            pickDocument()
//        }
//        
//        selectDrive.selectDriveNextClosure = { [self] in
//            stepper.nextAction()
//        }
//        
//        selectPhotos.selectPhotosNextClosure = { [self] assets in
//            selectedAlbumsWithAssets = assets
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets)
//            stepper.nextAction()
//        }
//    }
//
//    // Configure Back Setup View Actions
//    private func configureBackSetupViewActions() {
//        backSetupView.setRulesClosure = { [self] in
//            presentRuleSelection()
//        }
//        
//        backSetupView.finishClosure = { [self] in
//            handleFinishSetup()
//        }
//        
//        backSetupView.selectBackupAlbumClosure = {
//            let selectPhotoVC = LXSelectSystemPhotoAlbumsVC()
//            selectPhotoVC.modalPresentationStyle = .fullScreen
//            selectPhotoVC.selectAlbumsClosure = {
//                self.backSetupView.tableView.reloadData()
//            }
//            
//            if let topController = self.getTopMostViewController() {
//                topController.present(selectPhotoVC, animated: true)
//            }
//        }
//    }
//    
//    // MARK: - Missing Method: configureBackSetupView
//    private func configureBackSetupView() {
//        configureBackSetupViewActions()
//        backSetupView.snp.makeConstraints { make in
//            make.left.right.bottom.equalToSuperview()
//            make.top.equalToSuperview().offset(32)
//        }
//    }
//    
//    // Handle Finish Setup
//    private func handleFinishSetup() {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
//        
//        delegate?.setupDidFinishSuccessfully()
//        
//        let rootURL = diskInfo.findRootDirectory()
//        if rootURL.startAccessingSecurityScopedResource() {
//            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V2(
//                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
//                usbURL: rootURL,
//                progressHandler: { assetId, overallProgress, backedUp, remaining, speed, averageSpeed in
//                    print("Backing up asset \(assetId), progress: \(overallProgress * 100)%")
//                },
//                preBackupCompletion: { backedUpItems in
//                    print("Pre-backup completed for 50 items: \(backedUpItems.count) items")
//                    // Notify UI to refresh or handle the pre-backup state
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
//    }
//    
//    // Present Rule Selection
//    private func presentRuleSelection() {
//        let ruleSelect = LexarActionSheetViewController()
//        ruleSelect.actionSheetType = .backupRules
//        ruleSelect.ruleSelectedClosure = { [self] types in
//            let mmkv = LexarMMKVManager().MMKV_Module_Files()
//            if let firstType = types.first {
//                mmkv.set(Int32(firstType), forKey: Module_FilesManager_keys.k_photos_backup_rules)
//            }
//            backSetupView.tableView.reloadData()
//        }
//        ruleSelect.modalPresentationStyle = .overFullScreen
//        if let topController = getTopMostViewController() {
//            topController.present(ruleSelect, animated: false)
//        }
//    }
//    
//    // MARK: - Handle Document Picker
//    private func pickDocument() {
//        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
//        documentPicker.isModalInPresentation = true
//        documentPicker.presentationController?.delegate = self
//        documentPicker.delegate = self
//        if let topController = getTopMostViewController() {
//            topController.present(documentPicker, animated: true)
//        }
//    }
//    
//    // Helper method to find the top-most view controller
//    private func getTopMostViewController() -> UIViewController? {
//        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
//            if let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
//                var topController = window.rootViewController
//                while let presentedViewController = topController?.presentedViewController {
//                    topController = presentedViewController
//                }
//                return topController
//            }
//        }
//        return nil
//    }
//}

// MARK: - [Refactor]--New
//class LxPhotoBackupInitialSetupView: UIView {
//    
//    // 添加的逻辑
//    private var selectedAlbumsWithAssets: [Album] = []
//    var pageSource: PageSource = .initialSetup
//    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?
//    
//    var closeClosure: (() -> Void)?
//    private var isDocumentPickerPresented = false
//    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//    
//    // 页面元素
//    private var currentPage: PageType = .selectDrive
//    private let scrollView = UIScrollView()
//    private let pageControl = UIPageControl()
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
//        let button = UIButton()
//        button.setTitle("Next", for: .normal)
//        button.setTitleColor(.white, for: .normal)
//        button.backgroundColor = .gray // 默认为禁用状态
//        button.isEnabled = false
//        button.addTarget(self, action: #selector(nextButtonTapped), for: .touchUpInside)
//        return button
//    }()
//    
//    // 构造方法
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        setupViews()
//        updatePage(for: .selectDrive)
//    }
//    
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//    
//    // 设置视图
//    private func setupViews() {
//        addSubview(titleLabel)
//        addSubview(descriptionLabel)
//        addSubview(scrollView)
//        addSubview(pageControl)
//        addSubview(nextButton)
//        
//        scrollView.addSubview(contentView)
//        scrollView.isScrollEnabled = true
//        
//        // 布局
//        titleLabel.snp.makeConstraints { make in
//            make.top.equalToSuperview().offset(20)
//            make.left.right.equalToSuperview().inset(20)
//        }
//        
//        descriptionLabel.snp.makeConstraints { make in
//            make.top.equalTo(titleLabel.snp.bottom).offset(10)
//            make.left.right.equalToSuperview().inset(20)
//        }
//        
//        scrollView.snp.makeConstraints { make in
//            make.top.equalTo(descriptionLabel.snp.bottom).offset(10)
//            make.left.right.equalToSuperview()
//            make.bottom.equalTo(nextButton.snp.top).offset(-10)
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
//        }
//        
//        nextButton.snp.makeConstraints { make in
//            make.left.right.equalToSuperview().inset(20)
//            make.bottom.equalToSuperview().offset(-20)
//            make.height.equalTo(50)
//        }
//    }
//    
//    // 更新页面内容
//    private func updatePage(for page: PageType) {
//        currentPage = page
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
////        driveView.selectDriveClosure = { [weak self] in
////            self?.pickDocument()
////        }
//        
//        // 假设选择了硬盘，启用按钮
//        driveView.selectDriveNextClosure = { [weak self] in
//            self?.nextButton.isEnabled = true
//            self?.nextButton.backgroundColor = .black
//        }
//    }
//    
//    // 加载“选择相册”页面的视图
//    private func loadSelectAlbumsView() {
//        contentView.subviews.forEach { $0.removeFromSuperview() }
//        
//        let albumsView = LexarSelectPhotosView()
//        contentView.addSubview(albumsView)
//        albumsView.snp.makeConstraints { make in
//            make.edges.equalTo(contentView)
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
//        let setupView = LexarBackupSetupView(frame: .zero, source: .initialSetup)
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
//        let rootURL = diskInfo.findRootDirectory()
//        if rootURL.startAccessingSecurityScopedResource() {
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
//        }
//        
//        delegate?.setupDidFinishSuccessfully()
//    }
//    
////    // 文件选择器逻辑
////    private func pickDocument() {
////        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
////        documentPicker.isModalInPresentation = true
////        documentPicker.presentationController?.delegate = self
////        documentPicker.delegate = self
////        if let topController = getTopMostViewController() {
////            topController.present(documentPicker, animated: true)
////        }
////    }
//    
//    // 按下“下一步”按钮
//    @objc private func nextButtonTapped() {
//        switch currentPage {
//        case .selectDrive:
//            updatePage(for: .selectAlbums)
//        case .selectAlbums:
//            updatePage(for: .setupBackup)
//        case .setupBackup:
//            delegate?.setupDidFinishSuccessfully()
//        }
//    }
//    
//    // Helper to get the topmost view controller
////    private func getTopMostViewController() -> UIViewController? {
////        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
////            if let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
////                var topController = window.rootViewController
////                while let presentedViewController = topController?.presentedViewController {
////                    topController = presentedViewController
////                }
////                return topController
////            }
////        }
////        return nil
////    }
//}
//
//// MARK: - [Refactor]--End
//
//
//// MARK: - UIDocumentPickerDelegate
////extension LxPhotoBackupInitialSetupView: UIDocumentPickerDelegate,UIAdaptivePresentationControllerDelegate {
////    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
////        // Return early if a document has already been selected
////        guard !isDocumentPickerPresented else {
////            print(message: "[LxPhotoBackupInitialSetupView] -- didPickDocumentsAt -- false")
////            return
////        }
////        
////        // Mark as selected to prevent multiple dismissals or selections
////        isDocumentPickerPresented = true
////        
////        print(message: "[LxPhotoBackupInitialSetupView] -- didPickDocumentsAt -- true")
////        
////        guard let url = urls.first else { return }
////        
////        if url.startAccessingSecurityScopedResource() {
////            defer { url.stopAccessingSecurityScopedResource() }
////            
////            do {
////                if let diskInfo = loadDiskSize(url: url) {
////                    self.diskInfo = diskInfo
////                    let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
////                    let backupDiskURL = diskInfo.findRootDirectory()
////                    let backupRootURL = LXPhonePhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
////                    let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
////                    let backupRootURLBookmarkData = try backupRootURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
////                    
////                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
////                    mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
////                    mmkv.set(backupRootURLBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_root_url)
////                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
////                    mmkv.set(rootBackupFolderName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
////                    
////                    selectDrive.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
////                }
////            } catch {
////                print("Error loading disk info: \(error)")
////            }
////        }
////    }
////    
////    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
////        print(message: "[LxPhotoBackupInitialSetupView] -- documentPickerWasCancelled")
////        // 设置loading 状态
////        self.isDocumentPickerPresented = false
////    }
////    
////    @objc private func handleClose() {
////        closeClosure?()
////    }
////}

class LxPhotoBackupInitialSetupView: LXBaseView {

    private var selectedAlbumsWithAssets: [Album] = []
    var pageSource: PageSource
    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?

    var closeClosure: (() -> Void)?
    private var diskInfo: LexarDiskInfo?
    private var currentPage: PageType = .selectDrive
    private let scrollView = UIScrollView()
    private let pageControl = LXPhotoBackupPageControl()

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
        addSubview(titleLabel)
        addSubview(descriptionLabel)
        addSubview(scrollView)
        addSubview(pageControl)
        addSubview(nextButton)

        scrollView.addSubview(contentView)
        scrollView.isScrollEnabled = true

        // 布局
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

        contentView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView)
            make.width.equalTo(scrollView)
            make.height.equalTo(500) // 假设内容高度为500，后续可根据页面实际情况调整 TODO:Comic 高度要计算给出
        }

        pageControl.snp.makeConstraints { make in
            make.bottom.equalTo(nextButton.snp.top).offset(-10)
            make.centerX.equalToSuperview()
            make.height.equalTo(20)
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
            // 隐藏 pageControl，直接加载备份设置页面
            pageControl.isHidden = true
            titleLabel.text = "Backup Setup"
            descriptionLabel.text = "Set up the rules you want"
            loadSetupBackupView()
        } else {
            // 默认进入 selectDrive 页面
            updatePage(for: .selectDrive)
        }
    }

    // 更新页面内容 (仅在非 settingPage 模式下使用)
    private func updatePage(for page: PageType) {
        currentPage = page
        switch page {
        case .selectDrive:
            titleLabel.text = "Select a Drive"
            descriptionLabel.text = "Please plug-in and select the external drive for your photos backup"
            loadSelectDriveView()
            pageControl.currentPage = 0
        case .selectAlbums:
            titleLabel.text = "Select Albums"
            descriptionLabel.text = "Select the albums you want to back up"
            loadSelectAlbumsView()
            pageControl.currentPage = 1
        case .setupBackup:
            titleLabel.text = "Backup Setup"
            descriptionLabel.text = "Set up the rules you want"
            nextButton.setTitle("Finish", for: .normal)
            loadSetupBackupView()
            pageControl.currentPage = 2
        }
    }

    // 加载“选择硬盘”页面的视图
    private func loadSelectDriveView() {
        contentView.subviews.forEach { $0.removeFromSuperview() }

        let driveView = LexarSelectDriveView()
        contentView.addSubview(driveView)
        driveView.snp.makeConstraints { make in
            make.edges.equalTo(contentView)
        }

        // 选择了硬盘，启用按钮，并且回调硬盘信息
        driveView.selectDriveNextClosure = { [weak self] enable, selectedDiskInfo in
            self?.nextButton.isEnabled = enable
            self?.nextButton.backgroundColor = enable ? .black : .gray
            self?.diskInfo = selectedDiskInfo // 更新硬盘信息
        }
    }

    // 加载“选择相册”页面的视图
    private func loadSelectAlbumsView() {
        contentView.subviews.forEach { $0.removeFromSuperview() }

        let albumsView = LexarSelectPhotosView()
        contentView.addSubview(albumsView)
        albumsView.snp.makeConstraints { make in
            make.edges.equalTo(contentView)
        }

        albumsView.selectPhotosNextClosure = { [weak self] albums in
            self?.selectedAlbumsWithAssets = albums
            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(albums)
            self?.nextButton.isEnabled = true
            self?.nextButton.backgroundColor = .black
        }
    }

    // 加载“备份设置”页面的视图
    private func loadSetupBackupView() {
        contentView.subviews.forEach { $0.removeFromSuperview() }

        let setupView = LexarBackupSetupView(frame: .zero, source: pageSource)
        contentView.addSubview(setupView)
        setupView.snp.makeConstraints { make in
            make.edges.equalTo(contentView)
        }
        
//        setupView.setRulesClosure = { [self] in
//            presentRuleSelection()
//        }

        setupView.finishClosure = { [weak self] in
            self?.handleFinishSetup()
            self?.nextButton.isEnabled = true
            self?.nextButton.backgroundColor = .black
        }
        
//        setupView.selectBackupAlbumClosure = {
//            let selectPhotoVC = LXSelectSystemPhotoAlbumsVC()
//            selectPhotoVC.modalPresentationStyle = .fullScreen
//            selectPhotoVC.selectAlbumsClosure = {
//                setupView.tableView.reloadData()
//            }
//            
//            if let topController = self.getTopMostViewController() {
//                topController.present(selectPhotoVC, animated: true)
//            }
//        }
    }

    // 处理完成设置逻辑
    private func handleFinishSetup() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)

        // 使用 if let 进行可选类型的安全解包
        if let rootURL = self.diskInfo?.findRootDirectory(), rootURL.startAccessingSecurityScopedResource() {
            defer { rootURL.stopAccessingSecurityScopedResource() } // 确保在完成后停止资源访问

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
            if let setupView = contentView.subviews.first(where: { $0 is LexarBackupSetupView }) as? LexarBackupSetupView {
                setupView.finishAction() // 触发备份设置的完成操作
            }
        }
        else
        {
            switch currentPage {
            case .selectDrive:
                updatePage(for: .selectAlbums)
            case .selectAlbums:
                // 调用 LexarSelectPhotosView 中的 nextAction
                if let albumsView = contentView.subviews.first(where: { $0 is LexarSelectPhotosView }) as? LexarSelectPhotosView {
                    albumsView.nextAction() // 触发相册选择的下一步操作
                }
                updatePage(for: .setupBackup)
            case .setupBackup:
                if let setupView = contentView.subviews.first(where: { $0 is LexarBackupSetupView }) as? LexarBackupSetupView {
                    setupView.finishAction() // 触发备份设置的完成操作
                }
            }
        }
    }
}

