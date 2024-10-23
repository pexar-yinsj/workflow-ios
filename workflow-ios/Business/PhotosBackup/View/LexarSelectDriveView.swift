//
//  LexarSelectDriveView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit
import AVKit

//class LexarSelectDriveView: UIView {
//    
//    var selectDriveClosure: (() -> Void)?
//    var selectDriveNextClosure: (() -> Void)?
//
//    private lazy var imageDrive: UIImageView = {
//        let img = UIImageView(image: UIImage(named: "disk_placeholder"))
//        img.layer.cornerRadius = 8
//        return img
//    }()
//    
//    private lazy var deslabel: UILabel = {
//        let label = UILabel()
//        label.textAlignment = .center
//        label.text = "Please plug-in and select the external drive you for you photos backup"
//        label.textColor = getLexarColor(type: .color_text3)
//        label.numberOfLines = 0
//        return label
//    }()
//    
//    private lazy var selectDrive: UIButton = {
//        let select = UIButton()
//        select.setTitle("Tap to select a drive", for: .normal)
//        select.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
//        select.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
//        select.contentHorizontalAlignment = .left
//        select.addTarget(self, action: #selector(selectDriveAction), for: .touchUpInside)
//        return select
//    }()
//    
//    private lazy var nextButton: UIButton = {
//        let btn = getLexarPriaryButton(title: "Next", sizeType: .s_large)
//        btn.isEnabled = false
//        btn.addTarget(self, action: #selector(nextAction), for: .touchUpInside)
//        return btn
//    }()
//    
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        
//        createSubViews()
//    }
//    
//    private func createSubViews() {
//        addSubview(imageDrive)
//        addSubview(deslabel)
//        
//        let bgView = UIView()
//        bgView.backgroundColor = .darkGray // 7F7F7F
//        bgView.layer.cornerRadius = 8
//        addSubview(bgView)
//        
//        bgView.addSubview(selectDrive)
//        
//        let img = UIImageView(image: UIImage(named: "chevron_right_white"))
//        img.contentMode = .scaleAspectFit
//        bgView.addSubview(img)
//        
//        addSubview(nextButton)
//        
//        imageDrive.snp.makeConstraints { make in
//            make.top.equalTo(32)
//            make.centerX.equalTo(self.snp.centerX)
//            make.size.equalTo(CGSizeMake(180, 180))
//        }
//        
//        deslabel.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.top.equalTo(imageDrive.snp.bottom).offset(24)
//        }
//        
//        bgView.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.top.equalTo(deslabel.snp.bottom).offset(24)
//            make.height.equalTo(69)
//        }
//        
//        img.snp.makeConstraints { make in
//            make.right.equalTo(-24)
//            make.size.equalTo(CGSize(width: 20, height: 20))
//            make.centerY.equalTo(bgView.snp.centerY)
//        }
//        
//        selectDrive.snp.makeConstraints { make in
//            make.left.equalTo(20)
//            make.top.right.bottom.equalTo(0)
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
//    @objc func selectDriveAction() {
//        if let select = selectDriveClosure {
//            select()
//        }
//        
//    }
//    
//    @objc private func nextAction() {
//        if let next = selectDriveNextClosure {
//            next()
//        }
//    }
//    
//    public func configNextButtonStatus(enable: Bool) {
//        nextButton.isEnabled = enable
//    }
//    
//    // Method to update the title of the selectDrive button and optionally enable or disable it
//    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
//        selectDrive.setTitle(title, for: .normal)
//        nextButton.isEnabled = enabled
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//    }
//}

// MARK:-- [Refactor-----------------------------------------------]

//class LexarSelectDriveView: UIView, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
//    
////    var selectDriveClosure: (() -> Void)?
//    var selectDriveNextClosure: (() -> Void)?
//    
//    private lazy var imageDrive: UIImageView = {
//        let img = UIImageView(image: UIImage(named: "disk_placeholder"))
//        img.layer.cornerRadius = 8
//        return img
//    }()
//    
//    private lazy var deslabel: UILabel = {
//        let label = UILabel()
//        label.textAlignment = .center
//        label.text = "Please plug-in and select the external drive for your photos backup"
//        label.textColor = UIColor.gray
//        label.numberOfLines = 0
//        return label
//    }()
//    
//    private lazy var selectDrive: UIButton = {
//        let select = UIButton()
//        select.setTitle("Tap to select a drive", for: .normal)
//        select.setTitleColor(UIColor.black, for: .normal)
//        select.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
//        select.contentHorizontalAlignment = .left
//        select.addTarget(self, action: #selector(selectDriveAction), for: .touchUpInside)
//        return select
//    }()
//    
//    private lazy var nextButton: UIButton = {
//        let btn = UIButton()
//        btn.setTitle("Next", for: .normal)
//        btn.setTitleColor(.white, for: .normal)
//        btn.backgroundColor = .gray
//        btn.isEnabled = false
//        btn.addTarget(self, action: #selector(nextAction), for: .touchUpInside)
//        return btn
//    }()
//    
//    private var isDocumentPickerPresented = false
//    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        createSubViews()
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//    }
//    
//    private func createSubViews() {
//        addSubview(imageDrive)
//        addSubview(deslabel)
//        
//        let bgView = UIView()
//        bgView.backgroundColor = UIColor.darkGray
//        bgView.layer.cornerRadius = 8
//        addSubview(bgView)
//        
//        bgView.addSubview(selectDrive)
//        
//        let img = UIImageView(image: UIImage(named: "chevron_right_white"))
//        img.contentMode = .scaleAspectFit
//        bgView.addSubview(img)
//        
//        addSubview(nextButton)
//        
//        // 布局代码
//        imageDrive.snp.makeConstraints { make in
//            make.top.equalTo(32)
//            make.centerX.equalTo(self.snp.centerX)
//            make.size.equalTo(CGSize(width: 180, height: 180))
//        }
//        
//        deslabel.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.top.equalTo(imageDrive.snp.bottom).offset(24)
//        }
//        
//        bgView.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.top.equalTo(deslabel.snp.bottom).offset(24)
//            make.height.equalTo(69)
//        }
//        
//        img.snp.makeConstraints { make in
//            make.right.equalTo(-24)
//            make.size.equalTo(CGSize(width: 20, height: 20))
//            make.centerY.equalTo(bgView.snp.centerY)
//        }
//        
//        selectDrive.snp.makeConstraints { make in
//            make.left.equalTo(20)
//            make.top.right.bottom.equalTo(0)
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
//    @objc private func selectDriveAction() {
//        presentDocumentPicker()
//    }
//    
////    @objc private func nextAction() {
////        // 处理下一步逻辑，可以根据需要进行调整
////        print("Next button tapped. Selected disk info: \(diskInfo.diskName)")
////    }
//    
//    public func configNextButtonStatus(enable: Bool) {
////        nextButton.isEnabled = enable
////        nextButton.backgroundColor = enable ? .black : .gray
//        if let next = selectDriveNextClosure {
//            next()
//        }
//    }
//    
//    // 更新选择硬盘按钮的标题并可选地启用/禁用它
//    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
//        selectDrive.setTitle(title, for: .normal)
//        configNextButtonStatus(enable: enabled)
//    }
//
//    // 文件选择器逻辑已集成到这个类内
//    private func presentDocumentPicker() {
//        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
//        documentPicker.isModalInPresentation = true
//        documentPicker.delegate = self
//        if let topController = getTopMostViewController() {
//            topController.present(documentPicker, animated: true)
//        }
//    }
//
//    // MARK: - UIDocumentPickerDelegate
//    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
//        guard !isDocumentPickerPresented else {
//            print("[LexarSelectDriveView] -- didPickDocumentsAt -- already presented")
//            return
//        }
//        
//        isDocumentPickerPresented = true
//        print("[LexarSelectDriveView] -- didPickDocumentsAt -- successful")
//        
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
//                    // 更新选择硬盘按钮的标题
//                    updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
//                }
//            } catch {
//                print("Error loading disk info: \(error)")
//            }
//        }
//    }
//    
//    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
//        print("[LexarSelectDriveView] -- documentPickerWasCancelled")
//        isDocumentPickerPresented = false
//    }
//
//    // Helper to get the topmost view controller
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
//
//    // 模拟从URL加载磁盘大小的逻辑
//    private func loadDiskSize(url: URL) -> LexarDiskInfo? {
//        // 模拟加载磁盘信息的逻辑，你可以根据实际情况实现该方法
//        return LexarDiskInfo(diskId: NSObject(), diskName: "DIAMOND CFe 4.0", name: "", path: url, format: "", total: 128, available: 711, isSourceUrl: true)
//    }
//}

//class LexarSelectDriveView: UIView, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
//
//    var selectDriveNextClosure: ((Bool, LexarDiskInfo?) -> Void)?
//
//    private lazy var selectDrive: UIButton = {
//        let select = UIButton()
//        select.setTitle("Tap to select a drive", for: .normal)
//        select.setTitleColor(UIColor.black, for: .normal)
//        select.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
//        select.contentHorizontalAlignment = .left
//        select.addTarget(self, action: #selector(selectDriveAction), for: .touchUpInside)
//        return select
//    }()
//
//    private var isDocumentPickerPresented = false
//    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        createSubViews()
//    }
//
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//    }
//
//    private func createSubViews() {
//        let bgView = UIView()
//        bgView.backgroundColor = UIColor.darkGray
//        bgView.layer.cornerRadius = 8
//        addSubview(bgView)
//
//        bgView.addSubview(selectDrive)
//
//        let img = UIImageView(image: UIImage(named: "chevron_right_white"))
//        img.contentMode = .scaleAspectFit
//        bgView.addSubview(img)
//
//        // 布局代码
//        bgView.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.height.equalTo(69)
//        }
//
//        selectDrive.snp.makeConstraints { make in
//            make.left.equalTo(20)
//            make.top.right.bottom.equalTo(0)
//        }
//    }
//
//    @objc private func selectDriveAction() {
//        presentDocumentPicker()
//    }
//
//    public func configNextButtonStatus(enable: Bool) {
//        if let next = selectDriveNextClosure {
//            next(enable, diskInfo)
//        }
//    }
//
//    // 更新选择硬盘按钮的标题并可选地启用/禁用它
//    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
//        selectDrive.setTitle(title, for: .normal)
//        configNextButtonStatus(enable: enabled)
//    }
//
//    // 文件选择器逻辑已集成到这个类内
//    private func presentDocumentPicker() {
//        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
//        documentPicker.isModalInPresentation = true
//        documentPicker.delegate = self
//        if let topController = getTopMostViewController() {
//            topController.present(documentPicker, animated: true)
//        }
//    }
//
//    // MARK: - UIDocumentPickerDelegate
//    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
//        guard !isDocumentPickerPresented else {
//            print("[LexarSelectDriveView] -- didPickDocumentsAt -- already presented")
//            return
//        }
//
//        isDocumentPickerPresented = true
//        print("[LexarSelectDriveView] -- didPickDocumentsAt -- successful")
//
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
//                    // 更新选择硬盘按钮的标题
//                    updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
//                }
//            } catch {
//                print("Error loading disk info: \(error)")
//            }
//        }
//    }
//
//    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
//        print("[LexarSelectDriveView] -- documentPickerWasCancelled")
//        isDocumentPickerPresented = false
//    }
//
//    // Helper to get the topmost view controller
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
//
//    // 模拟从URL加载磁盘大小的逻辑
//    private func loadDiskSize(url: URL) -> LexarDiskInfo? {
//        // 模拟加载磁盘信息的逻辑，你可以根据实际情况实现该方法
//        return LexarDiskInfo(diskId: NSObject(), diskName: "DIAMOND CFe 4.0", name: "", path: url, format: "", total: 128, available: 711, isSourceUrl: true)
//    }
//}



//class LexarSelectDriveView: UIView, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
//
//    var selectDriveNextClosure: ((Bool, LexarDiskInfo?) -> Void)?
//
//    // LexarDiskInfoView 替换按钮
//    private lazy var diskInfoView: LexarDiskInfoView = {
//        let diskInfoView = LexarDiskInfoView()
//        diskInfoView.onSelectDiskClosure = { [weak self] in
//            self?.presentDocumentPicker()
//        }
//        diskInfoView.onClearClosure = { [weak self] in
//            self?.clearDiskInfo()
//        }
//        return diskInfoView
//    }()
//
//    // 添加 videoView
//    private lazy var videoView: AVPlayerLayer = {
//        let playerLayer = AVPlayerLayer(player: AVPlayer(url: URL(fileURLWithPath: Bundle.main.path(forResource: "connect_drive_guide", ofType: "mp4")!)))
//        playerLayer.videoGravity = .resizeAspect
//        return playerLayer
//    }()
//
//    private var isDocumentPickerPresented = false
//    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        createSubViews()
//        setupVideoView()
//    }
//
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//        setupVideoView()
//    }
//
//    // 设置 videoView 并添加到视图
//    private func setupVideoView() {
//        layer.addSublayer(videoView)
//        videoView.frame = CGRect(x: 0, y: 0, width: self.bounds.width, height: 200) // 自定义视频视图尺寸
//        videoView.player?.play()
//    }
//
//    private func createSubViews() {
//        addSubview(diskInfoView)
//
//        // 布局代码
//        diskInfoView.snp.makeConstraints { make in
//            make.top.equalTo(220) // 下面的视图距离 videoView 的高度
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.height.equalTo(100)
//        }
//    }
//
//    // 文件选择器逻辑已集成到这个类内
//    private func presentDocumentPicker() {
//        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
//        documentPicker.isModalInPresentation = true
//        documentPicker.delegate = self
//        if let topController = getTopMostViewController() {
//            topController.present(documentPicker, animated: true)
//        }
//    }
//
//    // 清除硬盘信息
//    private func clearDiskInfo() {
//        self.diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//        self.diskInfoView.setDiskInfo(info: self.diskInfo)
//        self.configNextButtonStatus(enable: false)
//    }
//
//    // 更新选择硬盘按钮的标题并可选地启用/禁用它
//    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
//        self.configNextButtonStatus(enable: enabled)
//    }
//
//    public func configNextButtonStatus(enable: Bool) {
//        if let next = selectDriveNextClosure {
//            next(enable, diskInfo)
//        }
//    }
//
//    // MARK: - UIDocumentPickerDelegate
//    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
//        guard !isDocumentPickerPresented else {
//            print("[LexarSelectDriveView] -- didPickDocumentsAt -- already presented")
//            return
//        }
//
//        isDocumentPickerPresented = true
//        print("[LexarSelectDriveView] -- didPickDocumentsAt -- successful")
//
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
//                    // 更新硬盘信息视图
//                    self.diskInfoView.setDiskInfo(info: diskInfo)
//                    self.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
//                }
//            } catch {
//                print("Error loading disk info: \(error)")
//            }
//        }
//    }
//
//    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
//        print("[LexarSelectDriveView] -- documentPickerWasCancelled")
//        isDocumentPickerPresented = false
//    }
//
//    // Helper to get the topmost view controller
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
//
//    // 模拟从URL加载磁盘大小的逻辑
//    private func loadDiskSize(url: URL) -> LexarDiskInfo? {
//        // 模拟加载磁盘信息的逻辑，你可以根据实际情况实现该方法
//        return LexarDiskInfo(diskId: NSObject(), diskName: "DIAMOND CFe 4.0", name: "", path: url, format: "", total: 128, available: 711, isSourceUrl: true)
//    }
//}


//class LexarSelectDriveView: UIView, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
//
//    var selectDriveNextClosure: ((Bool, LexarDiskInfo?) -> Void)?
//
//    // LexarDiskInfoView 替换按钮
//    private lazy var diskInfoView: LexarDiskInfoView = {
//        let diskInfoView = LexarDiskInfoView()
//        diskInfoView.onSelectDiskClosure = { [weak self] in
//            self?.presentDocumentPicker()
//        }
//        diskInfoView.onClearClosure = { [weak self] in
//            self?.clearDiskInfo()
//        }
//        return diskInfoView
//    }()
//
//    // 添加 videoView
//    private lazy var videoView: AVPlayerLayer = {
//        let player = AVPlayer(url: URL(fileURLWithPath: Bundle.main.path(forResource: "connect_drive_guide", ofType: "mp4")!))
//        let playerLayer = AVPlayerLayer(player: player)
//        playerLayer.videoGravity = .resizeAspect
//        return playerLayer
//    }()
//
//    private var isDocumentPickerPresented = false
//    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        createSubViews()
//        setupVideoView()
//        addVideoEndObserver() // 循环播放逻辑
//    }
//
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//        setupVideoView()
//        addVideoEndObserver() // 循环播放逻辑
//    }
//
//    // 设置 videoView 并添加到视图
//    private func setupVideoView() {
//        layer.addSublayer(videoView)
//        videoView.frame = CGRect(x: 0, y: 0, width: self.bounds.width, height: 200) // 自定义视频视图尺寸
//        videoView.player?.play()
//    }
//    
//    // 在布局更新后设置 videoView 的 frame，并确保 diskInfoView 正确布局
//    override func layoutSubviews() {
//        super.layoutSubviews()
//        
//        // 设置 videoView 的 frame
//        videoView.frame = CGRect(x: 0, y: 0, width: self.bounds.width, height: 200) // 自定义视频视图尺寸
//        
//        // 确保 diskInfoView 的布局
//        diskInfoView.frame = CGRect(x: 24, y: 220, width: self.bounds.width - 48, height: 100) // 手动设置 diskInfoView 的 frame
//    }
//
//    // 添加循环播放逻辑
//    private func addVideoEndObserver() {
//        NotificationCenter.default.addObserver(self, selector: #selector(restartVideo), name: .AVPlayerItemDidPlayToEndTime, object: videoView.player?.currentItem)
//    }
//
//    // 重新播放视频
//    @objc private func restartVideo() {
//        videoView.player?.seek(to: .zero)
//        videoView.player?.play()
//    }
//
//    private func createSubViews() {
//        addSubview(diskInfoView)
//
//        // 布局代码
//        diskInfoView.snp.makeConstraints { make in
//            make.top.equalTo(220) // 下面的视图距离 videoView 的高度
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.height.equalTo(100)
//        }
//    }
//
//    // 文件选择器逻辑已集成到这个类内
//    private func presentDocumentPicker() {
//        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
//        documentPicker.isModalInPresentation = true
//        documentPicker.delegate = self
//        if let topController = getTopMostViewController() {
//            topController.present(documentPicker, animated: true)
//        }
//    }
//
//    // 清除硬盘信息
//    private func clearDiskInfo() {
//        self.diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
//        self.diskInfoView.setDiskInfo(info: self.diskInfo)
//        self.configNextButtonStatus(enable: false)
//    }
//
//    // 更新选择硬盘按钮的标题并可选地启用/禁用它
//    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
//        self.configNextButtonStatus(enable: enabled)
//    }
//
//    public func configNextButtonStatus(enable: Bool) {
//        if let next = selectDriveNextClosure {
//            next(enable, diskInfo)
//        }
//    }
//
//    // MARK: - UIDocumentPickerDelegate
//    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
//        guard !isDocumentPickerPresented else {
//            print("[LexarSelectDriveView] -- didPickDocumentsAt -- already presented")
//            return
//        }
//
//        isDocumentPickerPresented = true
//        print("[LexarSelectDriveView] -- didPickDocumentsAt -- successful")
//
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
//                    // 更新硬盘信息视图
//                    self.diskInfoView.setDiskInfo(info: diskInfo)
//                    self.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
//                }
//            } catch {
//                print("Error loading disk info: \(error)")
//            }
//        }
//    }
//
//    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
//        print("[LexarSelectDriveView] -- documentPickerWasCancelled")
//        isDocumentPickerPresented = false
//    }
//
//    // Helper to get the topmost view controller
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
//
//    // 模拟从URL加载磁盘大小的逻辑
//    private func loadDiskSize(url: URL) -> LexarDiskInfo? {
//        // 模拟加载磁盘信息的逻辑，你可以根据实际情况实现该方法
//        return LexarDiskInfo(diskId: NSObject(), diskName: "DIAMOND CFe 4.0", name: "", path: url, format: "", total: 128, available: 711, isSourceUrl: true)
//    }
//}

class LexarSelectDriveView: LXBaseView, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {

    var selectDriveNextClosure: ((Bool, LexarDiskInfo?) -> Void)?

    // LexarDiskInfoView 替换按钮
    private lazy var diskInfoView: LexarDiskInfoView = {
        let diskInfoView = LexarDiskInfoView()
        diskInfoView.setDiskInfo(info: diskInfo)//设置一个默认值，不然页面不能正常显示
        diskInfoView.onSelectDiskClosure = { [weak self] in
            self?.presentDocumentPicker()
        }
        diskInfoView.onClearClosure = { [weak self] in
            self?.clearDiskInfo()
        }
        return diskInfoView
    }()

    // 添加 videoView
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    
    private lazy var videoContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        return view
    }()
    
    private var isDocumentPickerPresented = false
    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
        setupVideoPlayer()
        addVideoEndObserver() // 添加监听器，实现视频循环播放
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
        setupVideoPlayer()
        addVideoEndObserver() // 添加监听器，实现视频循环播放
    }

    // 设置 videoView 并添加到视图
    private func setupVideoPlayer() {
        guard let path = Bundle.main.path(forResource: "connect_drive_guide", ofType: "mp4") else {
            print("Video file not found")
            return
        }
        
        let videoURL = URL(fileURLWithPath: path)
        let playerItem = AVPlayerItem(url: videoURL)
        playerItem.preferredForwardBufferDuration = TimeInterval(1.0)
        
        player = AVPlayer(playerItem: playerItem)
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.videoGravity = .resizeAspect

        // 将 playerLayer 添加到 videoContainerView 的 layer 中
        if let playerLayer = playerLayer {
            videoContainerView.layer.addSublayer(playerLayer)
        }
        
        player?.play()
        player?.actionAtItemEnd = .none
    }

    // 在视图布局更新时，重新设置 playerLayer 和 diskInfoView 的 frame
    override func layoutSubviews() {
        super.layoutSubviews()
        
        // TODO:Comic 适配比例
        // 设置 videoView 的 frame
        videoContainerView.frame = CGRect(x: 0, y: 32, width: self.bounds.width, height: 222) // 自定义视频视图尺寸
        playerLayer?.frame = videoContainerView.bounds // 确保视频播放器的 frame 和容器匹配
        
        // 确保 diskInfoView 的布局
        diskInfoView.frame = CGRect(x: 24, y: videoContainerView.frame.maxY + 20, width: self.bounds.width - 48, height: 100) // 手动设置 diskInfoView 的 frame
    }
    
    // 添加视频循环播放逻辑
    @objc private func restartVideo() {
        // 延迟 0.5 秒播放视频
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.player?.seek(to: .zero)
            self.player?.play()
        }
    }

    // 添加视频结束的监听器
    private func addVideoEndObserver() {
        // 当视频播放结束时调用 restartVideo 方法
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(restartVideo),
                                               name: .AVPlayerItemDidPlayToEndTime,
                                               object: player?.currentItem)
    }

    // 创建子视图
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        videoContainerView.backgroundColor = getLexarColor(type: .color_background0)
        
        // 先添加 videoView 和 diskInfoView 到当前视图中，确保它们属于同一个父视图
        addSubview(videoContainerView)
        addSubview(diskInfoView)

        // 布局代码
        videoContainerView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(64) // 视频容器的顶部距离
            make.centerX.equalToSuperview()
            make.width.equalTo(345)
            make.height.equalTo(222) // 视频比例保持不变
        }

        diskInfoView.snp.makeConstraints { make in
            make.top.equalTo(videoContainerView.snp.bottom).offset(20) // diskInfoView 位于 videoView 下面
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.height.equalTo(100)
        }
    }

    // 文件选择器逻辑已集成到这个类内
    private func presentDocumentPicker() {
        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        documentPicker.isModalInPresentation = true
        documentPicker.delegate = self
        if let topController = getTopMostViewController() {
            topController.present(documentPicker, animated: true)
        }
    }

    // 清除硬盘信息
    private func clearDiskInfo() {
        self.diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
        self.diskInfoView.setDiskInfo(info: self.diskInfo)
        self.configNextButtonStatus(enable: false)
    }

    // 更新选择硬盘按钮的标题并可选地启用/禁用它
    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
        self.configNextButtonStatus(enable: enabled)
    }

    public func configNextButtonStatus(enable: Bool) {
        if let next = selectDriveNextClosure {
            next(enable, diskInfo)
        }
    }

    // MARK: - UIDocumentPickerDelegate
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard !isDocumentPickerPresented else {
            print("[LexarSelectDriveView] -- didPickDocumentsAt -- already presented")
            return
        }

        isDocumentPickerPresented = true
        print("[LexarSelectDriveView] -- didPickDocumentsAt -- successful")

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

                    // 更新硬盘信息视图
                    self.diskInfoView.setDiskInfo(info: diskInfo)
                    self.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
                }
            } catch {
                print("Error loading disk info: \(error)")
            }
        }
        
        isDocumentPickerPresented = false
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        print("[LexarSelectDriveView] -- documentPickerWasCancelled")
        isDocumentPickerPresented = false
    }
}
