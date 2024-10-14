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
//protocol LxPhotoBackupInitialSetupViewDelegate: AnyObject {
//    func setupDidFinishSuccessfully()
//}
//
//class LxPhotoBackupInitialSetupView: UIView {
//    private var selectedAlbumsWithAssets: [Album] = []
//    var pageSource: PageSource = .initialSetup
//    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?
//    
//    var closeClosure: (() -> Void)?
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
//            configureBackSetupView()
//        }
//    }
//    
//    private func setupStepper() {
//        // Stepper setup code
//    }
//    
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
//    private func configureBackSetupViewActions() {
//        backSetupView.setRulesClosure = { [self] in
//            presentRuleSelection()
//        }
//        
//        backSetupView.finishClosure = { [self] in
//            handleFinishSetup()
//        }
//    }
//    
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
//                progressHandler: { assetId, overallProgress, backedUp, remaining, speed in
//                    print("Backing up asset \(assetId), progress: \(overallProgress * 100)%")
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
//        if let topController = UIApplication.shared.windows.first?.rootViewController {
//            topController.present(ruleSelect, animated: false)
//        }
//    }
//    
//    // Handle document picker
//    private func pickDocument() {
//        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
//        documentPicker.delegate = self
//        if let topController = UIApplication.shared.windows.first?.rootViewController {
//            topController.present(documentPicker, animated: true)
//        }
//    }
//}
//
//extension LxPhotoBackupInitialSetupView: UIDocumentPickerDelegate {
//    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
//        guard let url = urls.first else { return }
//        
//        if url.startAccessingSecurityScopedResource() {
//            defer { url.stopAccessingSecurityScopedResource() }
//            
//            do {
//                if let diskInfo = loadDiskSize(url: url) {
//                    self.diskInfo = diskInfo
//                    let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
//                    let backupDiskURL = diskInfo.findRootDirectory()
//                    let backupRootURL = LXPhonePhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
//                    let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
//                    let backupRootURLBookmarkData = try backupRootURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
//                    
//                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                    mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
//                    mmkv.set(backupRootURLBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_root_url)
//                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
//                    mmkv.set(rootBackupFolderName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
//                    
//                    selectDrive.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
//                }
//            } catch {
//                print("Error loading disk info: \(error)")
//            }
//        }
//    }
//    
//    @objc private func handleClose() {
//        // Call the closure to remove the view from its superview
//        closeClosure?()
//    }
//}


//enum PageSource {
//    case initialSetup
//    case settingPage
//}
//
//protocol LxPhotoBackupInitialSetupViewDelegate: AnyObject {
//    func setupDidFinishSuccessfully()
//}
//
//class LxPhotoBackupInitialSetupView: UIView {
//    private var selectedAlbumsWithAssets: [Album] = []
//    var pageSource: PageSource = .initialSetup
//    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?
//    
//    var closeClosure: (() -> Void)?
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
//            configureBackSetupView()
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
//                progressHandler: { assetId, overallProgress, backedUp, remaining, speed in
//                    print("Backing up asset \(assetId), progress: \(overallProgress * 100)%")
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
//        if let topController = UIApplication.shared.windows.first?.rootViewController {
//            topController.present(ruleSelect, animated: false)
//        }
//    }
//    
//    // MARK: - Handle Document Picker
//    private func pickDocument() {
//        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
//        documentPicker.delegate = self
//        if let topController = UIApplication.shared.windows.first?.rootViewController {
//            topController.present(documentPicker, animated: true)
//        }
//    }
//}
//
//// MARK: - UIDocumentPickerDelegate
//extension LxPhotoBackupInitialSetupView: UIDocumentPickerDelegate {
//    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
//        guard let url = urls.first else { return }
//        
//        if url.startAccessingSecurityScopedResource() {
//            defer { url.stopAccessingSecurityScopedResource() }
//            
//            do {
//                if let diskInfo = loadDiskSize(url: url) {
//                    self.diskInfo = diskInfo
//                    let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
//                    let backupDiskURL = diskInfo.findRootDirectory()
//                    let backupRootURL = LXPhonePhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
//                    let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
//                    let backupRootURLBookmarkData = try backupRootURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
//                    
//                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                    mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
//                    mmkv.set(backupRootURLBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_root_url)
//                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
//                    mmkv.set(rootBackupFolderName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
//                    
//                    selectDrive.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
//                }
//            } catch {
//                print("Error loading disk info: \(error)")
//            }
//        }
//    }
//    
//    @objc private func handleClose() {
//        closeClosure?()
//    }
//}

enum PageSource {
    case initialSetup
    case settingPage
}

protocol LxPhotoBackupInitialSetupViewDelegate: AnyObject {
    func setupDidFinishSuccessfully()
}

class LxPhotoBackupInitialSetupView: UIView {
    private var selectedAlbumsWithAssets: [Album] = []
    var pageSource: PageSource = .initialSetup
    weak var delegate: LxPhotoBackupInitialSetupViewDelegate?
    
    var closeClosure: (() -> Void)?
    
    // Data
    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
    
    // Lazy loaded views
    private lazy var stepper: LexarStepperView = {
        let stepper = LexarStepperView()
        return stepper
    }()
    
    private lazy var selectDrive: LexarSelectDriveView = {
        let selectDrive = LexarSelectDriveView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        return selectDrive
    }()
    
    private lazy var selectPhotos: LexarSelectPhotosView = {
        let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        return selectPhotos
    }()
    
    private lazy var backSetupView: LexarBackupSetupView = {
        let setup = LexarBackupSetupView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight), source: self.pageSource)
        return setup
    }()
    
    // Initialization with PageSource
    init(pageSource: PageSource) {
        self.pageSource = pageSource
        super.init(frame: .zero)
        createSubviews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Create Subviews
    private func createSubviews() {
        switch pageSource {
        case .initialSetup:
            addSubview(stepper)
            addSubview(selectDrive)
            addSubview(selectPhotos)
            addSubview(backSetupView)
            setupStepper()
            configureStepperViews()
        case .settingPage:
            addSubview(backSetupView)
            configureBackSetupView()  // The missing method is added here
        }
    }
    
    // MARK: - Stepper Setup
    private func setupStepper() {
        // Stepper setup code
//        stepper.titleChangedClosure = { [weak self] title in
//            // Update the view title based on the stepper's current title (if needed)
//        }
//        
//        stepper.backClosure = { [weak self] in
//            if self?.stepper.getCurrentPage() ?? 0 <= 0 {
//                self?.closeClosure?() // Dismiss if on the first page
//            } else {
//                self?.stepper.backAction()
//            }
//        }
    }
    
    // Configure Stepper Views
    private func configureStepperViews() {
        configureStepperActions()
        configureBackSetupViewActions()
        
        stepper.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalToSuperview().offset(32)
        }
        
        stepper.configureScrollView(with: [selectDrive, selectPhotos, backSetupView], titles: ["Backup Destination", "Select Phone Albums", "Backup Setup"])
    }
    
    // MARK: - Stepper Actions Configuration
    private func configureStepperActions() {
        selectDrive.selectDriveClosure = { [self] in
            pickDocument()
        }
        
        selectDrive.selectDriveNextClosure = { [self] in
            stepper.nextAction()
        }
        
        selectPhotos.selectPhotosNextClosure = { [self] assets in
            selectedAlbumsWithAssets = assets
            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets)
            stepper.nextAction()
        }
    }

    // Configure Back Setup View Actions
    private func configureBackSetupViewActions() {
        backSetupView.setRulesClosure = { [self] in
            presentRuleSelection()
        }
        
        backSetupView.finishClosure = { [self] in
            handleFinishSetup()
        }
    }
    
    // MARK: - Missing Method: configureBackSetupView
    private func configureBackSetupView() {
        configureBackSetupViewActions()
        backSetupView.snp.makeConstraints { make in
            make.left.right.bottom.equalToSuperview()
            make.top.equalToSuperview().offset(32)
        }
    }
    
    // Handle Finish Setup
    private func handleFinishSetup() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
        
        delegate?.setupDidFinishSuccessfully()
        
        let rootURL = diskInfo.findRootDirectory()
        if rootURL.startAccessingSecurityScopedResource() {
            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V2(
                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
                usbURL: rootURL,
                progressHandler: { assetId, overallProgress, backedUp, remaining, speed in
                    print("Backing up asset \(assetId), progress: \(overallProgress * 100)%")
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
    }
    
    // Present Rule Selection
    private func presentRuleSelection() {
        let ruleSelect = LexarActionSheetViewController()
        ruleSelect.actionSheetType = .backupRules
        ruleSelect.ruleSelectedClosure = { [self] types in
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            if let firstType = types.first {
                mmkv.set(Int32(firstType), forKey: Module_FilesManager_keys.k_photos_backup_rules)
            }
            backSetupView.tableView.reloadData()
        }
        ruleSelect.modalPresentationStyle = .overFullScreen
        if let topController = getTopMostViewController() {
            topController.present(ruleSelect, animated: false)
        }
    }
    
    // MARK: - Handle Document Picker
    private func pickDocument() {
        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        documentPicker.delegate = self
        if let topController = getTopMostViewController() {
            topController.present(documentPicker, animated: true)
        }
    }
    
    // Helper method to find the top-most view controller
    private func getTopMostViewController() -> UIViewController? {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            if let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
                var topController = window.rootViewController
                while let presentedViewController = topController?.presentedViewController {
                    topController = presentedViewController
                }
                return topController
            }
        }
        return nil
    }
}

// MARK: - UIDocumentPickerDelegate
extension LxPhotoBackupInitialSetupView: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        
        if url.startAccessingSecurityScopedResource() {
            defer { url.stopAccessingSecurityScopedResource() }
            
            do {
                if let diskInfo = loadDiskSize(url: url) {
                    self.diskInfo = diskInfo
                    let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
                    let backupDiskURL = diskInfo.findRootDirectory()
                    let backupRootURL = LXPhonePhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
                    let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    let backupRootURLBookmarkData = try backupRootURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    
                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
                    mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
                    mmkv.set(backupRootURLBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_root_url)
                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
                    mmkv.set(rootBackupFolderName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
                    
                    selectDrive.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
                }
            } catch {
                print("Error loading disk info: \(error)")
            }
        }
    }
    
    @objc private func handleClose() {
        closeClosure?()
    }
}
