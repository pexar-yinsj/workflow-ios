//
//  LXSelectDriveView.swift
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

class LXSelectDriveView: LXBaseView, UIDocumentPickerDelegate, UITableViewDelegate, UITableViewDataSource ,UIAdaptivePresentationControllerDelegate{

    // MARK: - Properties
//    var selectDriveNextClosure: ((Bool) -> Void)?
    var selectDriveNextClosure: ((Bool, LXDiskInfo?) -> Void)?
    private var tableView: UITableView?
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    private var diskCheckTimer: Timer?
    private var diskInfo: LXDiskInfo = LXDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)

    // MARK: - Life Cycle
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

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer?.frame = videoContainerView.bounds
    }
    
    // MARK: - Creat UI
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
        tableView?.backgroundColor = .clear//getLexarColor(type: .color_background0)
        tableView?.delegate = self
        tableView?.dataSource = self
        tableView?.separatorStyle = .none
        tableView?.estimatedRowHeight = 90
        tableView?.rowHeight = UITableView.automaticDimension
        tableView?.isScrollEnabled = false
        
        let isZoomMode = UIScreen.main.nativeScale > UIScreen.main.scale
        if let tableView = tableView {
            addSubview(tableView)
            tableView.snp.makeConstraints { make in
                if isZoomMode {
                    make.top.equalTo(videoContainerView.snp.bottom).offset(-30)
                } else {
                    make.top.equalTo(videoContainerView.snp.bottom).offset(32)
                }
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

    // MARK: - Private Methods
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

    /// 打开文件选择的 PickerViewController
    private func openDocumentPicker() {
        guard !isDocumentPickerAlreadyPresented() else {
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
                // 拉起TipView
                self?.showTipViewOnDocumentPicker()
            }
        }
    }
    
    private func isDocumentPickerAlreadyPresented() -> Bool {
        if let topController = getTopMostViewController() {
            return topController.presentedViewController is UIDocumentPickerViewController
        }
        return false
    }
    
    public func configNextButtonStatus(enable: Bool) {
        if let next = selectDriveNextClosure {
//            next(enable)
            next(enable, diskInfo)
        }
    }
    
    /// 展示选择硬盘引导弹窗
    private func showSelectDriveGuideAlertView () {
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
        let isShowed = mmkv.bool(forKey: Module_private_keys.k_selectDriveGuideALertShowed)
        if isShowed {
            openDocumentPicker()
        } else {
            let allowCallback = { [self] () -> Void in
                let sharedMmkv = LXMMKVManager.shared.MMKV_Module_private()
                sharedMmkv.set(true, forKey: Module_private_keys.k_selectDriveGuideALertShowed)
                self.openDocumentPicker()
            }
            LXAlertView.showLXAlertView(topImageName: "select_drive_guide",
                                        title: "app_filemanager_user_manual_title_6".lx_localized(),
                                        description: "app_album_select_drives_guide".lx_localized(),
                                        attributedDescription: nil,
                                        allowBtnTitle: "ok".lx_localized(),
                                        cancleBtnTitle: "",
                                        allowCallback: allowCallback,
                                        cancleCallBack: nil,
                                        descriptionAlignment: .left)
        }
    }
    
    // 开启定时检测磁盘
     private func startDiskMonitoring() {
         diskCheckTimer = Timer.scheduledTimer(timeInterval: 0.5, target: self, selector: #selector(checkDiskStatus), userInfo: nil, repeats: true)
     }

     // 停止定时检测磁盘
     func stopDiskMonitoring() {
         diskCheckTimer?.invalidate()
         diskCheckTimer = nil
     }
    
    @objc private func checkDiskStatus() {
        // 检查是否已选择磁盘
        let defaultURL = URL(string: "-")!
        if diskInfo.path == defaultURL || diskInfo.path.absoluteString.isEmpty {
            return  // 未选择磁盘，跳过检测
        }

        // 检查磁盘是否可访问
        if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false)  {
            stopDiskMonitoring()
            clearDiskInfo()
        }
    }
    
    // 清除硬盘信息
    private func clearDiskInfo() {
        let diskInfo = LXDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
        self.diskInfo = diskInfo
        tableView?.reloadData()
        configNextButtonStatus(enable: false)
    }
    
    // MARK: -  TableViewDelegate && DataSource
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
    
//    // 回调高度的方法
//    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
//        return  90 // 使用回调返回高度
//    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        showSelectDriveGuideAlertView()
    }
    
    // MARK: - UIDocumentPickerDelegate
    /// 选择了某个 SSD 的回调
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        // 使用用户选择的 url 创建 LXDiskInfo 对象
        let diskInfo = LXDiskInfo(diskId: NSObject(), diskName: "", name: "", path: url, format: "", total: 0, available: 0, isSourceUrl: true)
        // 调用 findRootDirectory 获取根目录并与 url 比较
        let rootURL = diskInfo.findRootDirectory_V2()
        if rootURL != url {
            LexarAlertController.alert("", message: "app_album_select_root_directory".lx_localized())
            self.tableView?.reloadData()
            return
        }

        if url.startAccessingSecurityScopedResource() {
            defer { url.stopAccessingSecurityScopedResource() }
            if let diskInfo = loadDiskSize(url: url) {
                self.diskInfo = diskInfo
                LXAlbumBackupSetManager.shared.setSelecteSsdDiskInfo(selecteSsdDiskInfo: diskInfo)
                let backupDiskURL = diskInfo.findRootDirectory()
                LXPhotoBackupManager.shared?.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
                self.configNextButtonStatus(enable: true)
                self.startDiskMonitoring()
            }
        } else {
            // 无法获取安全访问权限，提示用户重新选择
            LexarAlertController.alert("", message: "app_album_no_drive_access".lx_localized())
        }
        self.tableView?.reloadData()
        
        self.removeTipViewOnDocumentPicker()
    }

    /// 取消选择 SSD 的回调
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        self.tableView?.reloadData()
        
        // 移除提示视图
        self.removeTipViewOnDocumentPicker()
    }
    
    // MARK: - DocumentPickerTipView
    // 显示 TipView
    private func showTipViewOnDocumentPicker() {
        guard let window = UIWindow.getTopMostWindow() else { return }

        // 避免重复添加
        if window.viewWithTag(kDocumentPickerTipTag) != nil {
            return
        }

        let tipView = LXDocumentPickerTipView()
        tipView.tag = kDocumentPickerTipTag
        window.addSubview(tipView)

        // 屏幕宽度，左右间距 17
        let maxWidth = UIScreen.main.bounds.width - 34

        // 获取底部安全区域
        let bottomSafeInset = window.safeAreaInsets.bottom
        let barHeight: CGFloat = 42 // Document Picker 工具栏估算高度
        let bottomOffset: CGFloat = 24 + bottomSafeInset + barHeight

        tipView.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(17)
            make.left.greaterThanOrEqualToSuperview().inset(17)
            make.bottom.equalToSuperview().inset(bottomOffset)
            make.width.lessThanOrEqualTo(maxWidth)
        }
    }

    // 移除 TipView
    private func removeTipViewOnDocumentPicker() {
        if let window = UIWindow.getTopMostWindow(),
           let tipView = window.viewWithTag(kDocumentPickerTipTag) {
            tipView.removeFromSuperview()
        }
    }
}
