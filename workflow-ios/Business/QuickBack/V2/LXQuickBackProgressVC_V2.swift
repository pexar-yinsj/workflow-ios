//
//  LXQuickBackProgressVC_V2.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/12.
//

import UIKit

class LXQuickBackProgressVC_V2: LexarViewController {

    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    
    public var folderName: String = ""
    
    private(set) var completeFileSize: Int64 = 0
    private var totalFileSize: Int64 = 0
    private var totalFilesCount: Int64 = 0
    
    private var file_Name_cur: String = ""
    
//    private var transferredFiles : Array<String> = []
    private var transferredFilesCount: Int = 0
    
    private var transfer_cancel: Bool = false
    
    private var sourcePath: URL?
    private var destinationPath: URL?
        
    private var check_integrity = false
    private var file_integrity_count: Int64 = 0
    // 已检验文件数
    private var verifiedFilesCount: Int64 = 0
    
    var filesToTransfer: [URL] = []
    let fileManager = FileManager.default
    
    private var transferStartTime: Date?
    
    private var alert: UIAlertController?
    private var activeStreams: [Stream] = []
    
    // 初始化低优先级的校验队列
    let fileVerificationQueue = DispatchQueue(label: "com.lexar.fileVerificationQueue", qos: .userInitiated)
    
//    let bufferSize = 1024*1024
//    var buffer = [UInt8](repeating: 0, count: 1024*1024)
    
    private var transferStatusView = LexarTransferringView()
    
    let completeFileSizeQueue = DispatchQueue(label: "com.lexar.completeFileSizeQueue")
    
    let transferQueue = DispatchQueue(label: "com.lexar.transferQueue",qos: .userInitiated, attributes: .concurrent)
    
    private var isTransferFinishControllerPresented = false
    
    private var progressMonitorTimer: Timer?
    private var lastCheckedFileSize: Int64 = 0
    private var lastCheckedFileCount: Int = 0
    private var lastCheckedTransferredBytes: Int64 = 0
    
    private var noProgressTime: TimeInterval = 0
    
    private var cachedSourcePathStatus: Bool?
    private var cachedDestinationPathStatus: Bool?
    private var lastCacheUpdateTime: Date?
    // 缓存有限期（单位：秒）
    private let cacheExpiryInterval: TimeInterval = 3.0
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.cancelEdge = true
        initViews()
    }
    
//    @objc private func handleEnterForeground_old() {
//        let sourcePath = item_from.path.path()
//        let decodedSourcePath = sourcePath.removingPercentEncoding ?? sourcePath
//        let destinationPath = item_to.path.path()
//        let decodedDestinationPath = sourcePath.removingPercentEncoding ?? destinationPath
//        
//        let from = item_from.isRemovable ? fileManager.fileExists(atPath: decodedSourcePath) : true
//        let to = item_to.isRemovable ? fileManager.fileExists(atPath: decodedDestinationPath) : true
//        if !from || !to {
//            print("LXQuickBackProgressVC_V2 handleEnterForeground Fail: Source:\(from) , Des: \(to)")
//            transfer_cancel = true
//            transferFinish(finishStatus: false, error: .error_file_deleted)
//        }
//    }
    
    @objc private func handleEnterForeground() {
        let decodedSourcePath = item_from.path.normalizedPath()
        let decodedDestinationPath = item_to.path.normalizedPath()
        
        let from = item_from.isRemovable ? fileManager.fileExists(atPath: decodedSourcePath) : true
        let to = item_to.isRemovable ? fileManager.fileExists(atPath: decodedDestinationPath) : true
        if !from || !to {
            print("LXQuickBackProgressVC_V2 handleEnterForeground Fail: Source:\(from) , Des: \(to)")
            transfer_cancel = true
            transferFinish(finishStatus: false, error: .error_file_deleted)
        }
    }
    
    
    deinit {
//        stopProgressMonitor()
        
        // Ensure security-scoped resources are released when the view controller is deallocated
        if let sourcePath = sourcePath {
            sourcePath.stopAccessingSecurityScopedResource()
        }
        if let destinationPath = destinationPath {
            destinationPath.stopAccessingSecurityScopedResource()
        }
        print("Stopped access to security-scoped resources in deinit.")
        
        sourcePath = nil
        destinationPath = nil
        filesToTransfer.removeAll()
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    func initValues() {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_local()
        check_integrity = mmkv.bool(forKey: Module_user_local_keys.k_file_integrity_check)
         
        completeFileSize = 0
        totalFileSize = 0
        totalFilesCount = 0
        transferredFilesCount = 0
        transfer_cancel = false
        file_integrity_count = 0
        filesToTransfer = []
        transferStartTime = Date() // Start time for transfer
        verifiedFilesCount = 0
        isTransferFinishControllerPresented = false
        resetHashingState()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // 当视图消失时恢复默认设置
        UIApplication.shared.isIdleTimerDisabled = false
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        UIApplication.shared.isIdleTimerDisabled = true
        
        // 确保路径处理符合安全逻辑
        guard let toPath = item_to.path.safeURL()?.appendingPathComponent(folderName).safeURL() else {
            print("Invalid destination folder path.")
            transfer_cancel = true
            return
        }
      
        do {
            // 获取安全路径
            let folderPath = toPath.normalizedPath()
            
            // 创建目标文件夹
//            try fileManager.createDirectory(at: item_to.path.appendingPathComponent(folderName), withIntermediateDirectories: true, attributes: nil)
            // 创建目标文件夹
            try fileManager.createDirectory(at: toPath, withIntermediateDirectories: true, attributes: nil)
            
        } catch {
            if let err = error as NSError? {
                print(message: "viewDidLoad \(err.code)- \(err.localizedDescription)")
                transfer_cancel = true
                handleError(error: err)
            }
        }
        initValues()
        initViews()
        scannFilesAndTransfer()
        // 注册前台通知
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterForeground), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    func initViews() {
        if !Thread.isMainThread {
            DispatchQueue.main.sync {
                self.initViews()
            }
            return
        }
        
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back
        titleView.title = NSLocalizedString("app_filemanager_transferring", comment: "")
        view.addSubview(titleView)
        titleView.dismissClosure = { [self] in
            alertActions(ert: .error_cancel)
        }
        
        let imgView = UIImageView(image: UIImage(named: "workflow_placeholder"))
        view.addSubview(imgView)
        imgView.snp.makeConstraints { make in
            make.top.equalTo(titleView.snp.bottom).offset(32)
            make.centerX.equalTo(view.snp.centerX)
        }
        
        let tipsConnect = UILabel()
        tipsConnect.font = getLexarFont(type: .font_body_regular4)
        tipsConnect.textColor = getLexarColor(type: .color_text3)
        tipsConnect.numberOfLines = 0
        tipsConnect.textAlignment = .center
        tipsConnect.text = NSLocalizedString("app_filemanager_avoid_loss_tip", comment: "")
        view.addSubview(tipsConnect)
        tipsConnect.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(imgView.snp.bottom).offset(8)
        }
        
        transferStatusView.from = item_from.name
        transferStatusView.to = item_to.name
        transferStatusView.folder = folderName
        transferStatusView.progress = 0
        transferStatusView.file_name = NSLocalizedString("file_manager_scanning", comment: "") // 初始化时直接设置 扫描中
        transferStatusView.time_speed = ""
        view.addSubview(transferStatusView)
        transferStatusView.layer.cornerRadius = 4
        transferStatusView.layer.masksToBounds = true
        transferStatusView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(tipsConnect.snp.bottom).offset(32)
        }
        
        let cancelTrans = getLexarSecondaryButton(title: NSLocalizedString("cancel", comment: ""), sizeType: .s_large)
        cancelTrans.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        cancelTrans.addTarget(self, action: #selector(cancelTransferFiles), for: .touchUpInside)
        view.addSubview(cancelTrans)
        cancelTrans.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-46)
            make.height.equalTo(52)
        }
    }
    
    func transferFinish(finishStatus: Bool, error: overViewErrorType?) {
        runOnMainThread { [self] in
            guard !isTransferFinishControllerPresented else {
                print("[transferFinish]已经弹出过一次，不再弹出(这里可能会触发多次弹框)")
                return
            }
            if let alerter = alert {
                alerter.dismiss(animated: true)
            }
            
            transfer_cancel = true
            let tfModel = transferFinishModel()
            tfModel.finishStatus = finishStatus
           
            tfModel.source = item_from.name
            tfModel.des = item_to.name
            tfModel.folder = "/" + folderName
            tfModel.finishTime = Date().toString(format: .custom("yyyy/MM/dd, HH:mm:ss")) ?? ""
            
            tfModel.totalSize = formatFileSize(bytes: String(completeFileSize))
            tfModel.totalFiles = formatNumberWithComma(Int64(transferredFilesCount))
            // 传输时间小于1秒时,显示1秒
            let elapsedSeconds = transferStartTime.map { Date().timeIntervalSince($0) } ?? 1
            tfModel.duration = formatSecondsToStringNew(seconds: Int64(max(elapsedSeconds, 1)))
            
            tfModel.finish_error_reason = error
            
            tfModel.file_integrity_count = self.file_integrity_count
            
            tfModel.file_remaining_count = Int64(Int(totalFilesCount) - self.transferredFilesCount)
            // 断连 且 传输为 0
            if error == .error_connection &&
                completeFileSize == 0 {
                tfModel.totalSize = "-"
                tfModel.totalFiles = "-"
                tfModel.duration = "-"
                tfModel.file_remaining_count = -1
            }
            
            print(message: "[transferFinish]-- transfer_cancel = true error:\(String(describing: error))")
            
            if error == .error_progress_stuck
            {
                // TODO:Comic 当前极有可能stream读写超时无法返回，确认这里要不要清理一下stream
                self.transferStatusView.stopAnimation()
                forceCancelAllPendingOperations()
                forceShowTransferFinishController(with: tfModel)
                return
            }
            
            if !areSourceAndDestinationPathsReadable() {
                print("[areSourceAndDestinationPathsReadable] 源路径或目标路径不可读")
            }
            else
            {
                if self.check_integrity && self.verifiedFilesCount < self.totalFilesCount && error == .error_none {
                    print("[transferFinish] 校验未完成，等待校验完成后弹出结果页")
                    return
                }
            }
            
            // 停止进度监控
            stopProgressMonitor()

            self.transferStatusView.stopAnimation()
            // 弹出结果页
            showTransferFinishController(with: tfModel)
        }
    }
        
    func forceShowTransferFinishController(with tfModel: transferFinishModel){
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // 检查当前控制器是否仍在窗口中
            if self.isViewLoaded && self.view.window != nil {
                // 当前控制器有效，展示 LexarTransferFinishViewController
                let transferfinish = LexarTransferFinishViewController()
                transferfinish.modalPresentationStyle = .fullScreen
                transferfinish.tfModel = tfModel // 假设 `tfModel` 是你的上下文中可用的数据模型
                self.isTransferFinishControllerPresented = true // 标记弹框已显示
                
                self.present(transferfinish, animated: true) {
                    print("[Transfer Finish] Presented successfully.")
                }
                
                // 处理弹框的关闭逻辑
                transferfinish.retryClosure = { [weak self] in
                    guard let self = self else { return }
                    self.isTransferFinishControllerPresented = false // 重置标志
                    UIApplication.shared.isIdleTimerDisabled = true
                    self.initValues()
                    self.initViews()
                    self.scannFilesAndTransfer()
                }
            } else if let rootVC = self.getRootViewController() {
                // 使用根视图控制器展示 LexarTransferFinishViewController
                let transferfinish = LexarTransferFinishViewController()
                transferfinish.modalPresentationStyle = .fullScreen
                transferfinish.tfModel = tfModel // 假设 `tfModel` 是你的上下文中可用的数据模型
                
                rootVC.present(transferfinish, animated: true) {
                    print("[Transfer Finish] Presented successfully from rootViewController.")
                }
                
                transferfinish.retryClosure = { [weak self] in
                    guard let self = self else { return }
                    self.isTransferFinishControllerPresented = false
                    UIApplication.shared.isIdleTimerDisabled = true
                    self.initValues()
                    self.initViews()
                    self.scannFilesAndTransfer()
                }
            } else {
                print("[Transfer Finish] Failed to find a suitable view controller to present.")
            }
        }
    }
    
    private func getRootViewController() -> UIViewController? {
        if #available(iOS 13.0, *) {
            // 获取当前活动场景的根视图控制器
            return UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }?.rootViewController
        } else {
            // iOS 12 及以下版本
            return UIApplication.shared.keyWindow?.rootViewController
        }
    }
    
    // 强制中止所有未完成的任务
    func forceCancelAllPendingOperations() {
        if let sourcePath = sourcePath {
            sourcePath.stopAccessingSecurityScopedResource()
        }
        if let destinationPath = destinationPath {
            destinationPath.stopAccessingSecurityScopedResource()
        }
    }

    
    // Helper function to present the transfer finish controller
    private func showTransferFinishController(with tfModel: transferFinishModel) {
        let transferfinish = LexarTransferFinishViewController()
        transferfinish.modalPresentationStyle = .fullScreen
        transferfinish.tfModel = tfModel
        isTransferFinishControllerPresented = true // Set flag to true
        
        self.present(transferfinish, animated: true)
        
        // Reset the flag when the controller is dismissed
        transferfinish.retryClosure = { [self] in
            isTransferFinishControllerPresented = false // Reset flag when retrying
            UIApplication.shared.isIdleTimerDisabled = true
            initValues()
            initViews()
            scannFilesAndTransfer()
        }
    }
    
    /// 取消传输过程
    @objc func cancelTransferFiles() {
        alertActions(ert: .error_cancel)
    }
    
    public func alertActions(ert: errorType) {
        let yes = NSLocalizedString("yes", comment: "Yes")
        let no = NSLocalizedString("no", comment: "No")
        switch ert {
        case .error_cancel:
            alert = LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_cancel_content", comment: ""),
                                       buttons: [no, yes]) { [self] action, idx in
                if idx == 1 {
                    self.transfer_cancel = true
                    // 取消备份任务，此时也要把所有Md5校验任务取消
                    cancelVerificationTasks()
                    transferFinish(finishStatus: false, error: .error_cancel)
                }
            }
            break
        case .error_folder_exist:
            let msg = String(format: NSLocalizedString("file_manager_backup_destinational_already_exist", comment: ""), folderName)
            alert = LexarAlertController.alert("", message: msg,
                                       buttons: [no, yes]) { action, idx in
                if idx == 1 {
                    
                }
            }
            break
        case .error_no_space:
            alert = LexarAlertController.alert("", message: NSLocalizedString("app_filemanager_destination_no_enough_space", comment: ""),
                                       buttons: [yes]) { action, idx in
            }
            break
        case .error_less_space:
            let msg = NSLocalizedString("app_filemanager_ten_percent_more_space_tip", comment: "")
            alert = LexarAlertController.alert("", message: msg,
                                       buttons: [no, yes]) { action, idx in
            }
            break
        
        case .error_invalid_char:
            
            break
        }
    }
    
    private func updateProgress() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // 启动ProgressMonitor
//            self.startProgressMonitor()
            self.transferStatusView.startAnimation()
            
            // 分母检查
            guard self.totalFileSize > 0 else {
                print("[updateProgress] totalFileSize is zero.")
                self.transferStatusView.progress = 0
                self.transferStatusView.time_speed = "Error: File size is zero"
                return
            }
            
            // Calculate transfer progress
            let transferProgress = Double(self.completeFileSize) / Double(self.totalFileSize)
            // Calculate overall progress
            var overallProgress: Double
            if self.check_integrity {
                // 检查 totalFilesCount 是否有效
                if self.totalFilesCount > 0 {
                    // 使用 verificationProgress 计算
                    let verificationProgress = Double(self.verifiedFilesCount) / Double(self.totalFilesCount)
                    overallProgress = (transferProgress * 0.8) + (verificationProgress * 0.2)
                } else {
                    // 当 totalFilesCount <= 0，直接使用 transferProgress
                    print("[updateProgress] totalFilesCount is zero or invalid, falling back to transferProgress.")
                    overallProgress = transferProgress
                }
            } else {
                // When integrity check is disabled, overall progress equals transfer progress
                overallProgress = transferProgress
            }
            
            // Safely update UI elements
            self.transferStatusView.progress = overallProgress
            // 展示速度或者校验文件数变化
            if self.check_integrity {
                if self.completeFileSize < self.totalFileSize {
                    self.transferStatusView.time_speed = self.getSpeedWithComplete(complete: self.completeFileSize)
                    self.transferStatusView.percentageOfAll = "\(self.formatFileSizeNew(bytes: self.completeFileSize)) / \(self.formatFileSizeNew(bytes: self.totalFileSize))"
                } else if self.check_integrity {
                    // x / xs files verified
                    self.transferStatusView.time_speed = "\(self.verifiedFilesCount) / \(self.totalFilesCount)"
                }
            } else {
                self.transferStatusView.time_speed = self.getSpeedWithComplete(complete: self.completeFileSize)
                self.transferStatusView.percentageOfAll = "\(self.formatFileSizeNew(bytes: self.completeFileSize)) / \(self.formatFileSizeNew(bytes: self.totalFileSize))"
            }
        
        }
    }
    
    // MARK:-- 时间计算公式
    // Move localization outside the function for reusability
    private let hourString = NSLocalizedString("hour", comment: "hour")
    private let minuteString = NSLocalizedString("minute", comment: "min")
    private let secondString = NSLocalizedString("second", comment: "sec")

    private var lastSpeedUpdate = Date()
    private var cachedSpeedString = ""

    func getSpeedWithComplete(complete: Int64) -> String {
        let currentTime = Date()
        // Only update every 1 second
        guard currentTime.timeIntervalSince(lastSpeedUpdate) >= 1 else {
            return cachedSpeedString
        }

        lastSpeedUpdate = currentTime
        guard let startTime = transferStartTime else { return "" }

        let elapsedSeconds = currentTime.timeIntervalSince(startTime)
        guard elapsedSeconds > 0 else { return "" }

        let speed = Double(complete) / elapsedSeconds
        let remainingBytes = totalFileSize - complete
        let estimatedRemainingTime = remainingBytes > 0 && speed > 0 ? Double(remainingBytes) / speed : Double.infinity
        
        // Ensure the value is finite and not NaN
        let remainingTimeInt64 = estimatedRemainingTime.isFinite ? Int64(estimatedRemainingTime) : Int64.max

        cachedSpeedString = formatSecondsToStringNew(seconds: remainingTimeInt64) + " (" + formatFileSizeNew(bytes: Int64(speed)) + "/s)"
        return cachedSpeedString
    }
    
    // Initialize the formatter once
    private lazy var byteCountFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
        return formatter
    }()

    public func formatFileSizeNew(bytes: Int64) -> String {
        return byteCountFormatter.string(fromByteCount: bytes)
    }
    

    public func formatSecondsToStringNew(seconds: Int64) -> String {
        switch seconds {
        case ..<60:
            return "\(seconds) \(secondString)"
            
        case ..<3600:
            let minutes = seconds / 60
            let remainingSeconds = seconds % 60
            return remainingSeconds == 0
                ? "\(minutes) \(minuteString)"
                : "\(minutes) \(minuteString) \(remainingSeconds) \(secondString)"
            
        default:
            let hours = seconds / 3600
            let remainingMinutes = (seconds % 3600) / 60
            let remainingSeconds = seconds % 60
            return remainingMinutes == 0
                ? "\(hours) \(hourString)"
                : "\(hours) \(hourString) \(remainingMinutes) \(minuteString) \(remainingSeconds > 0 ? "\(remainingSeconds) \(secondString)" : "")"
        }
    }
    
}

extension LXQuickBackProgressVC_V2 {
    // Initialize file transfer scanning and processing
    func scannFilesAndTransfer() {
        // Store strong references for security scoped URLs
        sourcePath = item_from.path.safeURL() // 【修改点1】对原始路径进行安全处理
        destinationPath = item_to.path.safeURL() // 【修改点2】对目标路径进行安全处理
        
        // Print memory addresses (for debugging)
        print("sourcePath address: \(Unmanaged.passUnretained(sourcePath! as AnyObject).toOpaque())")
        print("destinationPath address: \(Unmanaged.passUnretained(destinationPath! as AnyObject).toOpaque())")
        // Initialize transfer values and reset progress view
        DispatchQueue.main.async {
            self.transferStatusView.progress = 0
            self.transferStatusView.folder = self.folderName
            self.transferStatusView.percentageOfAll = ""
            self.transferStatusView.file_name = NSLocalizedString("file_manager_scanning", comment: "")
        }
        transferQueue.async { [weak self] in
            guard let strongSelf = self else { return }
            guard let sourcePath = strongSelf.sourcePath,
                  let destPath = strongSelf.destinationPath,
                  sourcePath.startAccessingSecurityScopedResource(),
                  destPath.startAccessingSecurityScopedResource() else {
                return
            }
                defer {
                print("Stopping access to security scoped resources.")
            }
            
            // Scan files to transfer and update view if no files are found
            strongSelf.scanFilesToTransfer(from: sourcePath, to: destPath.appendingPathComponent(strongSelf.folderName))
            if strongSelf.filesToTransfer.isEmpty {
                strongSelf.transfer_cancel = true
                print("[scannFilesAndTransfer--transfer_cancel]-- transfer_cancel = true")
                strongSelf.transferFinish(finishStatus: true, error: .error_nofile)
                return
            }
            // Start transferring files after scanning
            strongSelf.transferFiles()
        }
    }
    
    // 恢复文件夹结构并传输文件
    func transferFiles() {
        let transferGroup = DispatchGroup() // Tracks file transfer completion
        let semaphore = DispatchSemaphore(value: 10) // Limits concurrent file transfers
        
        var filesCount = 0 // 文件计数
        for file in filesToTransfer {
            if self.transfer_cancel {return}
            autoreleasepool { [self] in
                guard let fromPath = item_from.path.safeURL(),
                      let toPath = item_to.path.safeURL()?.appendingPathComponent(folderName).safeURL() else {
                    print("Invalid source or destination path.")
                    return
                }
                
                
                //                let fileString = file.absoluteString, fromstring = item_from.path.absoluteString, tostring = item_to.path.absoluteString + "/" + folderName + "/"
                //                var destinationPath = fileString.replacingOccurrences(of: fromstring, with: tostring)
                
                let destinationPath = file.absoluteString
                    .replacingOccurrences(of: fromPath.absoluteString, with: toPath.absoluteString)
//                let sanitizedDestinationPath = file.absoluteString
//                    .replacingOccurrences(of: fromPath.absoluteString, with: toPath.absoluteString)
//                    .addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) // 确保路径中包含的特殊字符被正确编码
                
                if let sanitizedDestinationPath = destinationPath
                        .addingPercentEncoding(withAllowedCharacters: .urlPathAllowed), // 确保 sanitizedDestinationPath 是非空字符串
                   let safeDestinationPath = URL(string: sanitizedDestinationPath)?.normalizedSafeURL()  {
                    do {
                        var isDirectory: ObjCBool = false
                        if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
                            if isDirectory.boolValue {
                                try fileManager.createDirectory(at:safeDestinationPath, withIntermediateDirectories: true, attributes: nil)
                            } else {
                                //                            if let range = destinationPath.range(of: "//", options: .backwards) {
                                //                                destinationPath = destinationPath.replacingCharacters(in: range, with: "/")
                                //                            }
                                //                            // TODO:Comic iOS 18 url 异常
                                ////                            print("Original path: \(destinationPath)")
                                //                            if destinationPath.hasPrefix("file://") && !destinationPath.hasPrefix("file:///") {
                                //                                destinationPath = destinationPath.replacingOccurrences(of: "file://", with: "file:///")
                                //                            }
                                
                                // [系统文件监听Crash] 创建临时文件路径
                                let tempDestinationPath = safeDestinationPath.appendingPathExtension("tmp")
                                
                                transferGroup.enter()
                                semaphore.wait()
                                
                                filesCount += 1
                                transferQueue.async {
                                    defer {
                                        semaphore.signal() // Release the semaphore
                                        transferGroup.leave() // Leave the group
                                    }
                                    // Perform the file copy with a completion callback
  
                                    
                                    self.copyFile_V4(at: file, to: tempDestinationPath) { sourceURL, completedTempPath in
                                        // 在临时路径完成文件拷贝后，修改名称
                                        do {
                                            // 基于 completedTempPath 去掉 .tmp 后缀生成目标路径
                                            let desPath = (completedTempPath.path as NSString).deletingPathExtension
                                            
                                            // 执行重命名操作
                                            try self.fileManager.moveItem(atPath: completedTempPath.path, toPath: desPath)
                                            
                                            // 在改名后进行完整性校验
                                            if self.check_integrity {
                                                self.verifyFileIntegrity(sourceURL: sourceURL, destinationURL: URL(fileURLWithPath: desPath))
                                            }
                                        } catch {
                                            print("Failed to rename file: \(error.localizedDescription)")
                                            // handleErrorDuringTransfer(error: error as NSError)
                                            DispatchQueue.main.async {
                                                if self.check_integrity {
                                                    self.verifiedFilesCount += 1
                                                    self.file_integrity_count += 1
                                                    print("[verifyFileIntegrity] Rename failed, skipping file: \(completedTempPath.path)")
                                                    self.updateProgress()
                                                    
                                                    // 如果总校验数已达成，触发结束逻辑
                                                    if self.verifiedFilesCount >= self.totalFilesCount {
                                                        if self.file_integrity_count > 0 {
                                                            self.transferFinish(finishStatus: false, error: .error_file_integrity)
                                                        } else {
                                                            self.transferFinish(finishStatus: true, error: .error_none)
                                                        }
                                                    }
                                                }
                                            }
                                            
                                        }
                                    }
                                    
                                }
                                
                            }
                        }
                    } catch {
                        if let err = error as NSError? {
                            print(message: "transferFiles - \(err.code)-\(err.localizedDescription)")
                            handleError(error: err)
                            return
                        }
                        
                    }
                    
                }else{
                    // 无效路径，记录日志并跳过
                    print("Failed to normalize destination path: \(destinationPath)")
                }
                
                
            }
        
            // Completion handler once all file transfers are done
            transferGroup.notify(queue: DispatchQueue.main) {
                // TODO:Comic 这里还有部分拷贝的情况
                self.completeFileSizeQueue.sync {
                    print("[transferGroup] totalFileSize: \(self.totalFileSize), completeFileSize: \(self.completeFileSize)")
                }
                
                if self.totalFilesCount == 0 && self.totalFileSize == 0 { // 需要创建空文件夹
                    print(message: "空文件夹创建 成功")
                    self.transfer_cancel = true
                    print("[空文件夹创建 --transfer_cancel]-- transfer_cancel = true")
                    self.transferFinish(finishStatus: true, error: .error_nofile)
                    return
                }
                
                if self.completeFileSize >= self.totalFileSize && self.completeFileSize > 0 {
                    if self.file_integrity_count > 0 {
                        print(message: "存在不同的文件 成功")
                        self.transferFinish(finishStatus: false, error: .error_file_integrity)
                        return
                    } else {
                        print(message: "传输 成功")
                        self.transferFinish(finishStatus: true, error: .error_none)
                        return
                    }
                }
            }
            
        }
    }
    
    
    // 扫描 item_from 的文件，并检查 item_to 是否已有同名文件或文件大小不同
    func scanFilesToTransfer(from sourcePathUrl: URL, to destinationPathUrl: URL) {
        do {
            let sourceFiles = try fileManager.contentsOfDirectory(at: sourcePathUrl, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            
            for file in sourceFiles {
                let sourceFilePath = sourcePathUrl.appendingPathComponent(file.lastPathComponent)
                let destinationFilePath = destinationPathUrl.appendingPathComponent(file.lastPathComponent)
                
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: sourceFilePath.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        filesToTransfer.append(sourceFilePath)
                        // 如果是目录，递归扫描
                        scanFilesToTransfer(from: sourceFilePath, to: destinationFilePath)
                    } else {
                        // 检查目标路径是否有对应的临时文件
                        let tempDestinationPath = destinationFilePath.path + ".tmp"
                        if fileManager.fileExists(atPath: tempDestinationPath) {
                            do {
                                // 删除临时文件
                                try fileManager.removeItem(atPath: tempDestinationPath)
                                print("[scanFilesToTransfer] Removed temporary file: \(tempDestinationPath)")
                            } catch {
                                print("[scanFilesToTransfer] Failed to remove temporary file: \(tempDestinationPath), error: \(error.localizedDescription)")
                            }
                        }
                        
                        // 检查文件是否在 item_to 中，并且大小相同
                        if !fileManager.fileExists(atPath: destinationFilePath.path) {
                            // 文件不存在于 item_to
                            filesToTransfer.append(sourceFilePath)
                            let sourceAttributes = try fileManager.attributesOfItem(atPath: sourceFilePath.path)
                            let size = sourceAttributes[.size] as? Int64 ?? 0
                            totalFileSize += size
                            totalFilesCount += 1
                        } else {
                            // 文件存在，比较大小
                            let sourceAttributes = try fileManager.attributesOfItem(atPath: sourceFilePath.path)
                            let destinationAttributes = try fileManager.attributesOfItem(atPath: destinationFilePath.path)
                            
                            if let sourceSize = sourceAttributes[.size] as? Int64,
                               let destinationSize = destinationAttributes[.size] as? Int64 {
                                if sourceSize != destinationSize {
                                    filesToTransfer.append(sourceFilePath)
                                    totalFileSize += sourceSize
                                    totalFilesCount += 1
                                }
                            }
                        }
                    }
                }
            }
        } catch {
            if let err = error as NSError? {
                print(message: "scanFilesToTransfer \(err.code)- \(err.localizedDescription)")
                if err.code == 256 {
                }
                else if err.code == 260 {
                    transfer_cancel = true
                    handleError(error: err)
                    return
                } else {
                    transfer_cancel = true
                    handleError(error: err)
                    return
                }
            }
        }
    }
    
    func copyFile(at sourceURL: URL, to destinationURL: URL) {
        let fileName = sourceURL.lastPathComponent
        let bufferSize = 256 * 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        guard let inputStream = InputStream(url: sourceURL),
              let outputStream = OutputStream(url: destinationURL, append: false) else {
            print("Unable to create input or output stream")
            return
        }
        inputStream.open()
        outputStream.open()
        
        defer {
            inputStream.close()
            outputStream.close()
        }
        
        DispatchQueue.main.async {
            self.transferStatusView.file_name = fileName
            self.updateProgress()
        }
        
        var lastUpdate = Date() // Initialize outside the loop to avoid frequent Date() creation

        while inputStream.hasBytesAvailable {
            if transfer_cancel == true {
                print("Transfer canceled.")
                return
            }
            
            let bytesRead = inputStream.read(&buffer, maxLength: bufferSize)
            if bytesRead > 0 {
                let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
                if bytesWritten <= 0 {
                    if let error = outputStream.streamError as NSError? {
                        print(message: "outputStream.streamError : \(error.code)-\(error.localizedDescription)")
                        if error.code == 28 { // 28 : 设备上无剩余空间
                            print(message: "NSFileWriteOutOfSpaceError -- \(error.localizedDescription)")
                            handleErrorDuringTransfer(error: error)
                            return
                        } else if error.code == 2 || error.code == 5 || error.code == 6 { // 2 - 文件夹/文件 无法访问  ; 5 输出错误 ; 6 未能完成该操作。设备未配置
                            print(message: "NSFileWriteNoPermissionError -- \(error.localizedDescription)")
                            
                            handleErrorDuringTransfer(error: error)
                            return
                        }else {
                            handleErrorDuringTransfer(error: error)
                            return
                        }
                    }
                    return
                }
            } else if bytesRead < 0 {
                // TODO:Comic 这里可能出现拔掉电源crash,待验证
                
                print("[Crash Checking---------]-- streamError: \(String(describing: inputStream.streamError))")
                if let error = inputStream.streamError as NSError? {
                    print(message: "inputStream.streamError : \(error.code)-\(error.localizedDescription)")
                    handleErrorDuringTransfer(error: error)
                    return
                }
            } else if bytesRead == 0 {
                if let error = inputStream.streamError as NSError? {
                    print(message: "inputStream.streamError : \(error.code)-\(error.localizedDescription)")
                    handleErrorDuringTransfer(error: error)
                    print("[bytesRead == 0]--error")
                    return
                }
                // 文件读取完成，跳出循环 debug日志
                print(message: "[bytesRead == 0]--break")
                      break
            }
    
            // Update file transfer progress
            completeFileSizeQueue.async(flags: .barrier) {
                self.completeFileSize += Int64(bytesRead)
            }
            
            updateProgress()
            
            // 刷新名字，如果文件比较大的话，名字更新不及时 TODO:Comic 先设一下2秒，待验证取一个合理的值
            let now = Date()
            if now.timeIntervalSince(lastUpdate) >= 2.0 {
                lastUpdate = now // Update the last update time
                DispatchQueue.main.async {
                    self.transferStatusView.file_name = fileName
                }
            }
            
        }
        
        transferredFilesCount += 1
        
        // 校验文件前后一致性
        if check_integrity
        {
            self.verifyFileIntegrity(sourceURL: sourceURL, destinationURL: destinationURL)
        }
    }
    
    func copyFile_V2(at sourceURL: URL, to destinationURL: URL) {
        let fileName = sourceURL.lastPathComponent
        let bufferSize = 256 * 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        guard let inputStream = InputStream(url: sourceURL),
              let outputStream = OutputStream(url: destinationURL, append: false) else {
            print(message: "Unable to create input or output stream")
            return
        }
        
        inputStream.open()
        outputStream.open()
        
        defer {
            inputStream.close()
            outputStream.close()
        }
        
        DispatchQueue.main.async {
            self.transferStatusView.file_name = fileName
            self.updateProgress()
        }
        
        var lastUpdate = Date() // To control the frequency of UI updates

        while inputStream.hasBytesAvailable {
            if transfer_cancel {
                print(message: "Transfer canceled.")
                return
            }
            
            let bytesRead = inputStream.read(&buffer, maxLength: bufferSize)
            if bytesRead > 0 {
                // Start the write operation and measure time
                let writeStartTime = Date()
                let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)

                // Handle write errors
                if bytesWritten <= 0 {
                    if let error = outputStream.streamError as NSError? {
                        print(message: "outputStream.streamError : \(error.code) - \(error.localizedDescription)")
                        handleErrorDuringTransfer(error: error)
                        return
                    }
                    return
                }
            } else if bytesRead < 0 {
                // Handle read errors
                if let error = inputStream.streamError as NSError? {
                    print(message:"inputStream.streamError : \(error.code) - \(error.localizedDescription)")
                    handleErrorDuringTransfer(error: error)
                    return
                }
            } else {
                // End of file reached
                if let error = inputStream.streamError as NSError? {
                    print(message:"inputStream.streamError : \(error.code) - \(error.localizedDescription)")
                    handleErrorDuringTransfer(error: error)
                    return
                }
                print(message: "[bytesRead == 0]--End of file reached")
                break
            }
            
            // Update file transfer progress
            completeFileSizeQueue.async(flags: .barrier) {
                self.completeFileSize += Int64(bytesRead)
            }
            updateProgress()
            
            // Update UI file name every 2 seconds if file is large
            let now = Date()
            if now.timeIntervalSince(lastUpdate) >= 2.0 {
                lastUpdate = now
                DispatchQueue.main.async {
                    self.transferStatusView.file_name = fileName
                }
            }
        }
        
        transferredFilesCount += 1
        
        // Verify file integrity if enabled
        if check_integrity {
            self.verifyFileIntegrity(sourceURL: sourceURL, destinationURL: destinationURL)
        }
    }
    
    func copyFile_V4(at sourceURL: URL, to destinationURL: URL, completion: @escaping (URL, URL) -> Void)  {
        let fileName = sourceURL.lastPathComponent
        let bufferSize = 256 * 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        
        guard isFileAccessible(sourceURL) else {
             print("[copyFile_V4] Source file is no longer accessible: \(sourceURL.path)")
             return
         }

        guard let inputStream = InputStream(url: sourceURL),
              let outputStream = OutputStream(url: destinationURL, append: false) else {
            print("[Unable to create input or output stream]-- Source URL: \(sourceURL.absoluteString)")
            print("[Unable to create input or output stream]-- Destination URL: \(destinationURL.absoluteString)")
            print("Unable to create input or output stream")
            return
        }

        inputStream.open()
        outputStream.open()
//        
//        registerStream(inputStream)
//        registerStream(outputStream)

        defer {
            inputStream.close()
            outputStream.close()
            
//            unregisterStream(inputStream)
//            unregisterStream(outputStream)
            
            // 同步文件时间元数据
            synchronizeFileAttributes(sourceURL: sourceURL, destinationURL: destinationURL)
            
            completion(sourceURL, destinationURL)
        }

        DispatchQueue.main.async {
            self.transferStatusView.file_name = fileName
            self.updateProgress()
        }

        var lastUpdate = Date() // To control the frequency of UI updates

        while inputStream.hasBytesAvailable {
            if transfer_cancel {
                print(message: "Transfer canceled.")
                return
            }

            let bytesRead = inputStream.read(&buffer, maxLength: bufferSize)
            if bytesRead > 0 {
                // Start the write operation and measure time
                let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)

                // Handle write errors
                if bytesWritten <= 0 {
                    if let error = outputStream.streamError as NSError? {
                        print(message: "outputStream.streamError : \(error.code) - \(error.localizedDescription)")
                        handleErrorDuringTransfer(error: error)
                        handleWriteDiskError()
                        return
                    }
                    return
                }
                                
            } else if bytesRead < 0 {
                // Handle read errors
                print(message: " [bytesRead < 0] -- inputStream.streamError")
                if let error = inputStream.streamError as NSError? {
                    print(message: "inputStream.streamError : \(error.code) - \(error.localizedDescription)")
                    handleErrorDuringTransfer(error: error)
                    return
                }
            } else {
                // End of file reached
                if let error = inputStream.streamError as NSError? {
                    print(message: "inputStream.streamError : \(error.code) - \(error.localizedDescription)")
                    handleErrorDuringTransfer(error: error)
                    return
                }
                break
            }

            // Update file transfer progress
            completeFileSizeQueue.async(flags: .barrier) {
                self.completeFileSize += Int64(bytesRead)
            }
            updateProgress()

            // Update UI file name every 2 seconds if file is large
            let now = Date()
            if now.timeIntervalSince(lastUpdate) >= 2.0 {
                lastUpdate = now
                DispatchQueue.main.async {
                    self.transferStatusView.file_name = fileName
                }
            }
        }

        transferredFilesCount += 1

        // Verify file integrity if enabled
//        if check_integrity {
//            self.verifyFileIntegrity(sourceURL: sourceURL, destinationURL: destinationURL)
//        }
        
//        completion()
    }
    
    
    func isFileAccessible(_ url: URL) -> Bool {
        return FileManager.default.fileExists(atPath: url.path)
    }
    
    // 拷贝文件的文件创建时间和修改时间同步
    private func synchronizeFileAttributes(sourceURL: URL, destinationURL: URL) {
        guard fileManager.fileExists(atPath: sourceURL.path) else {
            print("[synchronizeFileAttributes] -- Source file does not exist: \(sourceURL.path)")
            return
        }
        
        guard fileManager.fileExists(atPath: destinationURL.path) else {
            print("[synchronizeFileAttributes] -- Destination file does not exist: \(destinationURL.path)")
            return
        }
        
        do {
            let sourceAttributes = try fileManager.attributesOfItem(atPath: sourceURL.path)
            
            if let modificationDate = sourceAttributes[.modificationDate] as? Date,
               let creationDate = sourceAttributes[.creationDate] as? Date {
                let attributes: [FileAttributeKey: Any] = [
                    .modificationDate: modificationDate,
                    .creationDate: creationDate
                ]
                try fileManager.setAttributes(attributes, ofItemAtPath: destinationURL.path)
                print("[synchronizeFileAttributes] -- Synchronized modification and creation dates.")
            }
        } catch {
            print("[synchronizeFileAttributes] -- Error synchronizing file attributes: \(error.localizedDescription)")
        }
    }
    
    private func handleStreamError(stream: Stream, context: String) {
        if let error = stream.streamError as NSError? {
            print("[handleStreamError] \(context) error: \(error.code) - \(error.localizedDescription)")
            switch error.code {
            case 28: // No space left on device
                print("[handleStreamError] Device out of space.")
                handleErrorDuringTransfer(error: error)
            case 2, 5, 6: // File not found, IO error, or device not configured
                print("[handleStreamError] Device or file access error.")
                handleErrorDuringTransfer(error: error)
            default:
                print("[handleStreamError] General error.")
                handleErrorDuringTransfer(error: error)
            }
        }
    }
    
    private func handleErrorDuringTransfer(error: NSError) {
        if error.code == NSFileNoSuchFileError || error.code == NSFileReadNoSuchFileError {
            print("Device or file was removed: \(error.localizedDescription)")
            transfer_cancel = true
            handleError(error: error)
        } else if error.code == 28 { // 28: No space left on device
            handleError(error: error)
        } else {
            handleError(error: error)
        }
    }
    
    // Verify file integrity asynchronously if required
    private func verifyFileIntegrity(sourceURL: URL, destinationURL: URL) {
        // 使用 fileVerificationQueue 进行异步文件完整性校验
        fileVerificationQueue.async { [weak self, sourceURL, destinationURL] in
            guard let self = self else { return }
           
            print(message:"[verifyFileIntegrity] Thread: \(Thread.current) Verifying source: \(sourceURL.path), destination: \(destinationURL.path)")

            
            // 检查源路径和目标路径是否可读
            if !self.areSourceAndDestinationPathsReadable() {
                print("[areSourceAndDestinationPathsReadable] 源路径或目标路径不可读，停止任务")
                self.cancelVerificationTasks()
                DispatchQueue.main.async {
                    self.transferFinish(finishStatus: false, error: .error_connection)
                }
                return
            }
            
            // 确保在文件校验期间访问文件的权限
            if self.item_from.path.startAccessingSecurityScopedResource() &&
                self.item_to.path.startAccessingSecurityScopedResource() {
                
                defer {
                    // 校验完成后，停止访问文件资源
//                    self.item_from.path.stopAccessingSecurityScopedResource()
//                    self.item_to.path.stopAccessingSecurityScopedResource()
                    print("[verifyFileIntegrity]--defer 已校验文件数: \(self.verifiedFilesCount)")
                }
                
                print("[verifyFileIntegrity] 已校验文件数: \(self.verifiedFilesCount)")
                
                // 更新校验状态文案
                DispatchQueue.main.async {
                    self.transferStatusView.file_name = NSLocalizedString("file_manager_backup_integrity_checking", comment: "")
                }
                
                let areFilesSame = LexarFileHash.shared.areFilesEqual(fileURL1: sourceURL, fileURL2: destinationURL)
                
                DispatchQueue.main.async {
                    self.verifiedFilesCount += 1
                    
                    if !areFilesSame {
                        self.file_integrity_count += 1
                        print("[verifyFileIntegrity] 文件不一致: \(destinationURL)")
                    } else {
                        print("[verifyFileIntegrity] 文件一致: \(destinationURL)")
                    }
                    
                    // 更新进度
                    self.updateProgress()
                    
                    // 如果此时已经全部校验完，则弹出结果页
                    if self.verifiedFilesCount >= self.totalFilesCount {
                        print("[verifyFileIntegrity] 所有文件校验结束: 已校验文件数: \(self.verifiedFilesCount), 总文件数: \(self.totalFilesCount)")
                        
                        if self.file_integrity_count > 0 {
                            self.transferFinish(finishStatus: false, error: .error_file_integrity)
                        } else {
                            self.transferFinish(finishStatus: true, error: .error_none)
                        }
                    }
                }
            } else {
                print("[verifyFileIntegrity] 无法访问文件资源: \(sourceURL)")
            }
        }
    }
    
    private func cancelVerificationTasks() {
        print("[verifyFileIntegrity]--cancelVerificationTasks")
        LexarFileHash.shared.cancelCurrentTask() // Signal the hashing class to stop current tasks
    }
    
    private func resetHashingState() {
        print("[verifyFileIntegrity]--resetHashingState")
        LexarFileHash.shared.resetCancellation() // Reset cancellation for next task
    }
    
    // Handle errors during file streaming
    private func handleError(error: NSError) {
        DispatchQueue.main.async { [self] in
            print(message: "Handling error with code: \(error.code), description: \(error.localizedDescription)")
            
            switch error.code {
            case 2, 5, 6, 512, 513, 260:
                transferFinish(finishStatus: false, error: .error_connection)
            case 28:
                transferFinish(finishStatus: false, error: .error_no_space)
            case 642:
                transferFinish(finishStatus: false, error: .error_write)
            default:
                transferFinish(finishStatus: false, error: .error_write)
            }
        }
    }
    
//    func areSourceAndDestinationPathsReadable_old() -> Bool {
//        let currentTime = Date()
//        
//        // 如果缓存存在且未过期，直接返回缓存结果
//        if let cachedSource = cachedSourcePathStatus,
//           let cachedDestination = cachedDestinationPathStatus,
//           let lastUpdate = lastCacheUpdateTime,
//           currentTime.timeIntervalSince(lastUpdate) < cacheExpiryInterval {
//            print(message: "[areSourceAndDestinationPathsReadable] Returning cached status.")
//            return cachedSource && cachedDestination
//        }
//
//        // 开始检测
//        let startTime = Date()
//        let sourcePath = item_from.path.path()
//        let decodedSourcePath = sourcePath.removingPercentEncoding ?? sourcePath
//        let destinationPath = item_to.path.path()
//        let decodedDestinationPath = sourcePath.removingPercentEncoding ?? destinationPath
//        
//        // 如果 isRemovable == false，直接认为路径有效
//        let sourceExists = item_from.isRemovable ? fileManager.fileExists(atPath: decodedSourcePath) : true
//        let destinationExists = item_to.isRemovable ? fileManager.fileExists(atPath: decodedDestinationPath) : true
//        
//        // 更新缓存
//        cachedSourcePathStatus = sourceExists
//        cachedDestinationPathStatus = destinationExists
//        lastCacheUpdateTime = currentTime
//        
//        if !sourceExists {
//            print(message: "[areSourceAndDestinationPathsReadable] Source path is not accessible: \(decodedSourcePath)")
//        }
//        if !destinationExists {
//            print(message: "[areSourceAndDestinationPathsReadable] Destination path is not accessible: \(decodedDestinationPath)")
//        }
//        
//        let duration = Date().timeIntervalSince(startTime)
//        print(message: "[areSourceAndDestinationPathsReadable] Method execution time: \(duration) seconds.")
//        
//        return sourceExists && destinationExists
//    }
    
    func areSourceAndDestinationPathsReadable() -> Bool {
        let currentTime = Date()

        // 如果缓存存在且未过期，直接返回缓存结果
        if let cachedSource = cachedSourcePathStatus,
           let cachedDestination = cachedDestinationPathStatus,
           let lastUpdate = lastCacheUpdateTime,
           currentTime.timeIntervalSince(lastUpdate) < cacheExpiryInterval {
            print(message: "[areSourceAndDestinationPathsReadable] Returning cached status.")
            return cachedSource && cachedDestination
        }

        // 开始检测
        let startTime = Date()

        // 使用安全路径方法
        guard let sourcePath = item_from.path.safeURL()?.normalizedPath(),
              let destinationPath = item_to.path.safeURL()?.normalizedPath() else {
            print(message: "[areSourceAndDestinationPathsReadable] Invalid source or destination path.")
            return false
        }

        // 如果 isRemovable == false，直接认为路径有效
        let sourceExists = item_from.isRemovable ? fileManager.fileExists(atPath: sourcePath) : true
        let destinationExists = item_to.isRemovable ? fileManager.fileExists(atPath: destinationPath) : true

        // 更新缓存
        cachedSourcePathStatus = sourceExists
        cachedDestinationPathStatus = destinationExists
        lastCacheUpdateTime = currentTime

        // 打印路径状态
        if !sourceExists {
            print(message: "[areSourceAndDestinationPathsReadable] Source path is not accessible: \(sourcePath)")
        }
        if !destinationExists {
            print(message: "[areSourceAndDestinationPathsReadable] Destination path is not accessible: \(destinationPath)")
        }

        // 打印方法执行时间
        let duration = Date().timeIntervalSince(startTime)
        print(message: "[areSourceAndDestinationPathsReadable] Method execution time: \(duration) seconds.")

        return sourceExists && destinationExists
    }
    

    func startProgressMonitor(interval: TimeInterval = 3.0) {
        if transfer_cancel {
            progressMonitorTimer?.invalidate()
            print(message: "[ProgressMonitor] transfer_cancel == ture.")
            return
        }
        
        // 如果计时器已经存在或者传输已取消，则直接返回
        if progressMonitorTimer != nil{
            return
        }
        
        progressMonitorTimer?.invalidate() // Ensure no duplicate timers
        lastCheckedFileSize = -1
        lastCheckedFileCount = -1 // 初始化文件数检查
        noProgressTime = 0
        var consecutiveNoProgressCount = 0 // 新增计数器，记录连续无进展次数
        
        progressMonitorTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self else { return }
           
            // 确保 `completeFileSize` 有效数据之后再开始检测
            let currentCompleteFileSize = self.completeFileSizeQueue.sync { self.completeFileSize }
            let currentTransferredFilesCount = self.transferQueue.sync { self.transferredFilesCount }
            
            // 如果当前传输完成，跳过处理
            if currentCompleteFileSize >= self.totalFileSize || currentTransferredFilesCount >= self.totalFilesCount {
                print(message: "[ProgressMonitor] Transfer complete, skipping no-progress detection.")
                return
            }
            
            // 初始化状态，记录第一个有效文件大小和文件数，跳过首次检测
            if self.lastCheckedFileSize == -1 || self.lastCheckedFileCount == -1{
                self.lastCheckedFileSize = currentCompleteFileSize
                self.lastCheckedFileCount = currentTransferredFilesCount
                print(message: "[ProgressMonitor] Initialized monitoring with file size: \(currentCompleteFileSize), file count: \(currentTransferredFilesCount)")
                return
            }
            
            if currentCompleteFileSize > self.lastCheckedFileSize || currentTransferredFilesCount > self.lastCheckedFileCount{
                // 文件进度或文件数有变化，重置无进展时间
                self.lastCheckedFileSize = currentCompleteFileSize
                self.lastCheckedFileCount = currentTransferredFilesCount
                self.noProgressTime = 0
                consecutiveNoProgressCount = 0
                print(message: "[ProgressMonitor] Progress detected. Current size: \(currentCompleteFileSize) lastCheckedFileSize:\(lastCheckedFileSize), file count: \(currentTransferredFilesCount) lastCheckedFileCount:\(self.lastCheckedFileCount)")
            } else {
                // 文件进度和文件数均无变化，累计无进展时间
                self.noProgressTime += interval
                print(message: "[ProgressMonitor] No progress detected. No-progress time: \(self.noProgressTime)s")
                
                if self.noProgressTime >= 2 {
                    consecutiveNoProgressCount += 1 // 增加连续无进展计数
                    // 超过无进展阈值，触发处理逻辑
                    print(message: "[ProgressMonitor] No progress detected for \(self.noProgressTime)s. Consecutive count: \(consecutiveNoProgressCount)")
                    if consecutiveNoProgressCount >= 100 {
                        // 连续三次满足无进展条件，触发处理逻辑
                        print(message: "[ProgressMonitor] Triggering handler after \(consecutiveNoProgressCount) consecutive detections.")
                        self.handleNoProgressDetected()
                        consecutiveNoProgressCount = 0 // 重置计数器
                    }
                }
            }
        }
        RunLoop.main.add(progressMonitorTimer!, forMode: .common)
        print(message: "[ProgressMonitor] Started monitoring progress.")
    }
    
    // Stops the progress monitoring timer
    func stopProgressMonitor() {
        guard progressMonitorTimer != nil else { return }
        progressMonitorTimer?.invalidate()
        progressMonitorTimer = nil
        print(message: "[ProgressMonitor] Stopped monitoring progress.")
    }

    // Handle no progress detected
    func handleNoProgressDetected() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            print(message: "[ProgressMonitor] handleNoProgressDetected.")
            self.transfer_cancel = true
            self.transferFinish(finishStatus: false, error: .error_progress_stuck)
            self.stopProgressMonitor()
        }
    }
    
    // 处理磁盘写入错误，此时要关闭所有流，然后强制unmount磁盘
    private func handleWriteDiskError() {
        // 取消所有hash校验
//        cancelVerificationTasks()
//        // 取消所有拷贝操作
//        cancelAllCopyOperations()
        // 在卸载卷之前等待所有拷贝操作完全停止
//        transferQueue.sync(flags: .barrier) {
//            print("[handleWriteDiskError] All copy operations cancelled, proceeding to unmount volume.")
//        }
        // 无法尝试卸载目标磁盘卷
    }
    
    // 取消所有拷贝操作，关闭所有流
    private func cancelAllCopyOperations() {
        closeAllStreams()
    }
    
    // InputStream 和 OutputStream 读写流的处理逻辑
    /// 注册流
    func registerStream(_ stream: Stream) {
        transferQueue.async(flags: .barrier) { // 使用 barrier 确保线程安全
            self.activeStreams.append(stream)
        }
    }
    
    /// 安全关闭流
    private func safelyCloseStream(_ stream: Stream) {
        guard stream.streamStatus != .closed else {
            print("Stream already closed.")
            return
        }
        if stream.streamStatus == .error {
            print("Stream is in error state. Cleaning up.")
            // 如果流处于错误状态，可以在这里进行更多清理逻辑，例如记录日志或上报错误。
        }
        stream.close()
        print("Stream closed successfully.")
    }
    
    /// 关闭所有流
    func closeAllStreams() {
        transferQueue.async(flags: .barrier) { // 确保所有流操作是线程安全的
            for stream in self.activeStreams {
                self.safelyCloseStream(stream)
            }
            self.activeStreams.removeAll()
        }
    }
    
    /// 移除特定流（确保在 transferQueue 中执行）
    func removeStream(_ stream: Stream) {
        transferQueue.async(flags: .barrier) { // 使用 barrier 确保移除操作的安全性
            if let index = self.activeStreams.firstIndex(of: stream) {
                self.safelyCloseStream(self.activeStreams[index]) // 安全关闭流
                self.activeStreams.remove(at: index) // 移除流
                print("Stream removed successfully.")
            } else {
                print("Stream not found.")
            }
        }
    }
    
    /// 注销已关闭的流
    func unregisterStream(_ stream: Stream) {
        transferQueue.async(flags: .barrier) { // 使用 barrier 确保线程安全
            if let index = self.activeStreams.firstIndex(of: stream) {
                self.activeStreams.remove(at: index)
                print("[unregisterStream] Stream unregistered: \(stream)")
            } else {
                print("[unregisterStream] Stream not found: \(stream)")
            }
        }
    }
    
    /// 获取所有活动流（只读操作）
    func getActiveStreams(completion: @escaping ([Stream]) -> Void) {
        transferQueue.async {
            completion(self.activeStreams)
        }
    }
}

