//
//  LexarSelectDriveView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit
import AVKit
import UniformTypeIdentifiers


private struct LXDriveInfoCellID {
    static let LXDriveInfoCellID_disk = "LXDriveInfoCellID_disk"
}

class LexarSelectDriveView: LXBaseView, UIDocumentPickerDelegate, UITableViewDelegate, UITableViewDataSource ,UIAdaptivePresentationControllerDelegate{

    var selectDriveNextClosure: ((Bool, LexarDiskInfo?) -> Void)?
    private var diskCheckTimer: Timer?

    private var tableView: UITableView?
    private var diskInfo: LexarDiskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)

    // 添加视频播放器
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?

    private lazy var videoContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        return view
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubviews()
        setupVideoPlayer()
        addVideoEndObserver() // 添加视频循环播放的监听器
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubviews()
        setupVideoPlayer()
        addVideoEndObserver()
    }
    
    deinit{
        stopDiskMonitoring()
    }

    // 初始化子视图
    private func createSubviews() {
        self.backgroundColor = getLexarColor(type: .color_background0)

        // 添加视频视图
        videoContainerView.backgroundColor = .clear
        addSubview(videoContainerView)
        videoContainerView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(0)
            make.centerX.equalToSuperview()
            make.width.equalTo(345)
            make.height.equalTo(222)
        }

        // 初始化并添加tableView
        tableView = UITableView(frame: .zero, style: .grouped)
        tableView?.register(LXDriveInfoCell.self, forCellReuseIdentifier: LXDriveInfoCellID.LXDriveInfoCellID_disk)
        tableView?.backgroundColor = getLexarColor(type: .color_background0)
        tableView?.delegate = self
        tableView?.dataSource = self
        tableView?.separatorStyle = .none
        tableView?.estimatedRowHeight = 90
        tableView?.rowHeight = UITableView.automaticDimension
        tableView?.isScrollEnabled = false

        if let tableView = tableView {
            addSubview(tableView)
            tableView.snp.makeConstraints { make in
                make.top.equalTo(videoContainerView.snp.bottom).offset(32)
                make.left.right.equalToSuperview().inset(24)
                make.bottom.equalToSuperview()
            }
        }
    }

    // 设置视频播放器
    private func setupVideoPlayer() {
        guard let path = Bundle.main.path(forResource: "connect_drive_guide_new", ofType: "mov") else {
            print("Video file not found")
            return
        }

        let videoURL = URL(fileURLWithPath: path)
        let playerItem = AVPlayerItem(url: videoURL)
        playerItem.preferredForwardBufferDuration = TimeInterval(1.0)

        player = AVPlayer(playerItem: playerItem)
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.videoGravity = .resizeAspect
        playerLayer?.backgroundColor = UIColor.clear.cgColor
        playerLayer?.isOpaque = false

        if let playerLayer = playerLayer {
            videoContainerView.layer.addSublayer(playerLayer)
        }

        player?.play()
        player?.actionAtItemEnd = .none
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer?.frame = videoContainerView.bounds
    }

    // 添加视频结束的监听器
    private func addVideoEndObserver() {
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(restartVideo),
                                               name: .AVPlayerItemDidPlayToEndTime,
                                               object: player?.currentItem)
    }

    @objc private func restartVideo() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.player?.seek(to: .zero)
            self.player?.play()
        }
    }

    // TableView Delegate 和 DataSource
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LXDriveInfoCellID.LXDriveInfoCellID_disk, for: indexPath) as! LXDriveInfoCell
        cell.setDiskInfo(diskInfo: diskInfo)
        
        cell.layer.cornerRadius = 6
        cell.layer.masksToBounds = true

        cell.onOpenFilesClosure = { [weak self] in
            self?.showSelectDriveGuideAlertView()
        }

        return cell
    }
    
    // 回调高度的方法
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return  90 // 使用回调返回高度
    }

    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        showSelectDriveGuideAlertView()
    }

    
    /// 打开文件选择的 PickerViewController
    private func openDocumentPicker() {
        guard !isDocumentPickerAlreadyPresented() else {
            print("[LexarSelectDriveView] -- Picker is already presented.")
            return
        }

        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        documentPicker.delegate = self
        documentPicker.presentationController?.delegate = self
        documentPicker.allowsMultipleSelection = false
        documentPicker.modalPresentationStyle = .fullScreen

        if let topController = getTopMostViewController() {
            topController.present(documentPicker, animated: true) { [weak self] in
                self?.tableView?.reloadData()
                print("[UIDocumentPickerViewController] begin.........")
            }
        }
    }
    
    private func isDocumentPickerAlreadyPresented() -> Bool {
        if let topController = getTopMostViewController() {
            return topController.presentedViewController is UIDocumentPickerViewController
        }
        return false
    }
    
    /// 展示选择硬盘引导弹窗
    private func showSelectDriveGuideAlertView () {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
        let isShowed = mmkv.bool(forKey: Module_private_keys.k_selectDriveGuideALertShowed)
        if isShowed {
            openDocumentPicker()
        } else {
            let allowCallback = { [self] () -> Void in
                let sharedMmkv = LexarMMKVManager.shared.MMKV_Module_private()
                sharedMmkv.set(true, forKey: Module_private_keys.k_selectDriveGuideALertShowed)
                self.openDocumentPicker()
            }
            LXAlertView.showLXAlertView(topImageName: "select_drive_guide",
                                        title: "app_filemanager_user_manual_title_6",
                                        description: "app_album_select_drives_guide",
                                        allowBtnTitle: "ok",
                                        cancleBtnTitle: "",
                                        allowCallback: allowCallback,
                                        cancleCallBack: nil)
        }
    }
    
    // MARK: - UIDocumentPickerDelegate   TODO:COmic
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        print("[LexarSelectDriveView] -- didPickDocumentsAt -- successful")
        
        guard let url = urls.first else { return }

        // 使用新方法判断是否为根目录
//         创建 LexarDiskInfo 对象并传入用户选择的 url
        let diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: url, format: "", total: 0, available: 0, isSourceUrl: true)
        
        // 调用 findRootDirectory 获取根目录并与 url 比较
        let rootURL = diskInfo.findRootDirectory_V2()
        
        print(message: "[LexarSelectDriveView]+++ url:\(url) rootURL:\(rootURL) LastPath:\(url.deletingLastPathComponent())")
        
        if rootURL != url {
            LexarAlertController.alert("", message: "Please select the root directory of the drive.")
            self.tableView?.reloadData()
            return
        }

        
        if url.startAccessingSecurityScopedResource() {
            defer { url.stopAccessingSecurityScopedResource() }
            
            do {
                if let diskInfo = loadDiskSize(url: url) {
                    self.diskInfo = diskInfo
                    let rootBackupFolderName = LXPhotoBackupManager.shared.generateBackupFolderName()
                    let backupDiskURL = diskInfo.findRootDirectory()
                    let backupRootURL = LXPhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
                    let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    let backupRootURLBookmarkData = try backupRootURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    
                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
                    mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
                    mmkv.set(backupRootURLBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_root_url)
                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
                    mmkv.set(rootBackupFolderName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
                    
                    // 更新硬盘信息视图
                    self.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
                    self.startDiskMonitoring()
                }
            } catch {
                print("Error loading disk info: \(error)")
            }
        }
        else
        {
            print(message: "[LexarSelectDriveView]+++ url:\(url) startAccessingSecurityScopedResource is false")
            // 无法获取安全访问权限，提示用户重新选择
            LexarAlertController.alert("", message: "Unable to access the selected drive. Please choose an external drive and try again.")
        }
        
        self.tableView?.reloadData()
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        print("[LexarSelectDriveView] -- documentPickerWasCancelled")
        self.tableView?.reloadData()
    }

    // 清除硬盘信息
    private func clearDiskInfo() {
        let diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
        self.diskInfo = diskInfo
        tableView?.reloadData()
        configNextButtonStatus(enable: false)
    }

    // 更新按钮状态
    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
        self.configNextButtonStatus(enable: enabled)
    }

    public func configNextButtonStatus(enable: Bool) {
        if let next = selectDriveNextClosure {
            next(enable, diskInfo)
        }
    }
    
    // MARK: --
    // 开启定时检测磁盘
     private func startDiskMonitoring() {
         diskCheckTimer = Timer.scheduledTimer(timeInterval: 0.5, target: self, selector: #selector(checkDiskStatus), userInfo: nil, repeats: true)
     }

     // 停止定时检测磁盘
     private func stopDiskMonitoring() {
         diskCheckTimer?.invalidate()
         diskCheckTimer = nil
     }

    @objc private func checkDiskStatus() {
        // 检查是否已选择磁盘
        let defaultURL = URL(string: "-")!
        if diskInfo.path == defaultURL || diskInfo.path.absoluteString.isEmpty {
            print("[LexarSelectDriveView] 未选择磁盘，跳过检测")
            return  // 未选择磁盘，跳过检测
        }

        // 检查磁盘是否可访问
        if !LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
            print("[LexarSelectDriveView] 磁盘已拔出，发送通知")
            stopDiskMonitoring()
            clearDiskInfo()
        }
    }
}
