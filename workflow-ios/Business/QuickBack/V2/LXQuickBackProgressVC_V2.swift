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
    
    var filesToTransfer: [URL] = []
    let fileManager = FileManager.default
    
    private var transferStartTime: Date?
    
    // 初始化低优先级的校验队列
    let fileVerificationQueue = DispatchQueue(label: "com.lexar.fileVerificationQueue", qos: .background)
    
//    let bufferSize = 1024*1024
//    var buffer = [UInt8](repeating: 0, count: 1024*1024)
    
    private var transferStatusView = LexarTransferringView()
    
    let completeFileSizeQueue = DispatchQueue(label: "com.lexar.completeFileSizeQueue")
    
    let transferQueue = DispatchQueue(label: "com.lexar.transferQueue",qos: .userInitiated, attributes: .concurrent)
    
    private var isTransferFinishControllerPresented = false
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.cancelEdge = true
        initViews()
    }
    
    deinit {
        // Ensure security-scoped resources are released when the view controller is deallocated
        if let sourcePath = sourcePath {
            sourcePath.stopAccessingSecurityScopedResource()
        }
        if let destinationPath = destinationPath {
            destinationPath.stopAccessingSecurityScopedResource()
        }
        print("Stopped access to security-scoped resources in deinit.")
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        
        sourcePath = nil
        destinationPath = nil
        filesToTransfer.removeAll()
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
        
        do {
            try fileManager.createDirectory(at: item_to.path.appendingPathComponent(folderName), withIntermediateDirectories: true, attributes: nil)
        } catch {
            if let err = error as NSError? {
                print(message: "viewDidLoad \(err.code)- \(err.localizedDescription)")
                transfer_cancel = true
                handleError(error: err)
            }
        }
        
        initViews()
        scannFilesAndTransfer()
        
        // 注册前台通知
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterForeground), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    
    @objc private func handleEnterForeground() {
        if item_from.path.startAccessingSecurityScopedResource() {
            print("[handleEnterForeground----]--[item_from] diskInfo_s.path:\(item_from.path) succeeded.")
        } else {
            print("[handleEnterForeground----]--[item_from] diskInfo_s.path:\(item_from.path) Failed to access security-scoped resource for source disk.")
        }
        
        if item_to.path.startAccessingSecurityScopedResource() {
            print("[handleEnterForeground----]--[item_to] diskInfo_d.path:\(item_to.path) succeeded.")
        } else {
            print("[handleEnterForeground----]--[item_to] diskInfo_d.path:\(item_to.path) Failed to access security-scoped resource for destination disk.")
        }
        
        // Schedule an operation to execute 3 seconds later
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            guard let self = self else { return }
            print("[handleEnterForeground] Executing 3 seconds later operation.")
            
            // Add the desired operation here
            self.performAdditionalOperation()
        }
        
        
        // Schedule an operation to execute 3 seconds later
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) { [weak self] in
            guard let self = self else { return }
            print("[handleEnterForeground] Executing 5 seconds later operation.")
            
            // Add the desired operation here
            self.performAdditionalOperation()
        }
    }

    private func performAdditionalOperation() {
        // Implement the specific task you want to perform after 3 seconds
        print("Performing additional operation after delay.")
        
        if item_from.path.startAccessingSecurityScopedResource() {
            print("[handleEnterForeground----Performing]--[item_from] diskInfo_s.path:\(item_from.path) succeeded.")
        } else {
            print("[handleEnterForeground----Performing]--[item_from] diskInfo_s.path:\(item_from.path) Failed to access security-scoped resource for source disk.")
        }
        
        if item_to.path.startAccessingSecurityScopedResource() {
            print("[handleEnterForeground----Performing]--[item_to] diskInfo_d.path:\(item_to.path) succeeded.")
        } else {
            print("[handleEnterForeground----Performing]--[item_to] diskInfo_d.path:\(item_to.path) Failed to access security-scoped resource for destination disk.")
        }
    }
    
    
    func initViews() {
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
        transferStatusView.file_name = ""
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
            
            transfer_cancel = true
            let tfModel = transferFinishModel()
            tfModel.finishStatus = finishStatus
            if(!finishStatus){
                cancelVerificationTasks()
            }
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
            
            // Check if an instance of LexarTransferFinishViewController is already presented
            showTransferFinishController(with: tfModel)
        }
    }
    
    // Helper function to present the transfer finish controller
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
            LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_cancel_content", comment: ""),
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
            LexarAlertController.alert("", message: msg,
                                       buttons: [no, yes]) { action, idx in
                if idx == 1 {
                    
                }
            }
            break
        case .error_no_space:
            LexarAlertController.alert("", message: NSLocalizedString("app_filemanager_destination_no_enough_space", comment: ""),
                                       buttons: [yes]) { action, idx in
            }
            break
        case .error_less_space:
            let msg = NSLocalizedString("app_filemanager_ten_percent_more_space_tip", comment: "")
            LexarAlertController.alert("", message: msg,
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
            
            // Safely update UI elements
            self.transferStatusView.progress = Double(self.completeFileSize) / Double(self.totalFileSize)
            self.transferStatusView.time_speed = self.getSpeedWithComplete(complete: self.completeFileSize)
            self.transferStatusView.percentageOfAll = "\(self.formatFileSizeNew(bytes: self.completeFileSize)) of \(self.formatFileSizeNew(bytes: self.totalFileSize))"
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
        sourcePath = item_from.path
        destinationPath = item_to.path
        
        // Print memory addresses (for debugging)
        print("sourcePath address: \(Unmanaged.passUnretained(sourcePath! as AnyObject).toOpaque())")
        print("destinationPath address: \(Unmanaged.passUnretained(destinationPath! as AnyObject).toOpaque())")
        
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
            
            // Initialize transfer values and reset progress view
            strongSelf.initValues()
            DispatchQueue.main.async {
                strongSelf.transferStatusView.progress = 0
                strongSelf.transferStatusView.folder = strongSelf.folderName
                strongSelf.transferStatusView.percentageOfAll = ""
                strongSelf.transferStatusView.file_name = NSLocalizedString("file_manager_scanning", comment: "")
            }
            
            // Scan files to transfer and update view if no files are found
            strongSelf.scanFilesToTransfer(from: sourcePath, to: destPath.appendingPathComponent(strongSelf.folderName))
            if strongSelf.filesToTransfer.isEmpty {
                strongSelf.transfer_cancel = true
                strongSelf.transferFinish(finishStatus: true, error: .error_nofile)
                return
            }
            // Start transferring files after scanning
            //            strongSelf.transferFiles()
            strongSelf.transferFiles()
        }
    }
    
    // 恢复文件夹结构并传输文件
    func transferFiles() {
        let transferGroup = DispatchGroup() // Tracks file transfer completion
        let semaphore = DispatchSemaphore(value: 20) // Limits concurrent file transfers
        
        var filesCount = 0 // 文件计数
        for file in filesToTransfer {
            if self.transfer_cancel {return}
            autoreleasepool { [self] in
                let fileString = file.absoluteString, fromstring = item_from.path.absoluteString, tostring = item_to.path.absoluteString + "/" + folderName + "/"
                var destinationPath = fileString.replacingOccurrences(of: fromstring, with: tostring)
                do {
                    print(message: destinationPath)
                    var isDirectory: ObjCBool = false
                    if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
                        if isDirectory.boolValue {
                            try fileManager.createDirectory(at: URL(string: destinationPath)!, withIntermediateDirectories: true, attributes: nil)
                        } else {
                            if let range = destinationPath.range(of: "//", options: .backwards) {
                                destinationPath = destinationPath.replacingCharacters(in: range, with: "/")
                            }
                            if destinationPath.hasPrefix("file://") && !destinationPath.hasPrefix("file:///") {
                                destinationPath = destinationPath.replacingOccurrences(of: "file://", with: "file:///")
                            }
                            
                            
                            transferGroup.enter()
                            semaphore.wait()
                            
                            filesCount += 1
//                            print(message: destinationPath)
                            transferQueue.async {
                                defer {
                                    semaphore.signal() // Release the semaphore
                                    transferGroup.leave() // Leave the group
                                }
                                // Perform the file copy with a completion callback
                                self.copyFile(at: file, to: URL(string: destinationPath)!)
                            }
                           
                        }
                    }
                } catch {
                    if let err = error as NSError? {
                        print(message: "transferFiles - \(err.code)-\(err.localizedDescription)")
                        // TODO:Comic
                        handleError(error: err)
//                        transferFinish(finishStatus: false, error: .error_connection)
                        return
                    }
                    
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
                    // TODO:Comic
                    handleError(error: err)
//                    transferFinish(finishStatus: false, error: .error_read)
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
//                            handleError(error: error)
                            handleErrorDuringTransfer(error: error)
                            return
                        } else if error.code == 2 || error.code == 5 || error.code == 6 { // 2 - 文件夹/文件 无法访问  ; 5 输出错误 ; 6 未能完成该操作。设备未配置
                            print(message: "NSFileWriteNoPermissionError -- \(error.localizedDescription)")
                            
//                            handleError(error: error)
                            handleErrorDuringTransfer(error: error)
//                            transferFinish(finishStatus: false, error: .error_connection)
                            return
                        }else {
//                            handleError(error: error)
                            handleErrorDuringTransfer(error: error)
//                            transferFinish(finishStatus: false, error: .error_write)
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
//                    handleError(error: error)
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
                // 没有break 可能出现无限循环卡死
                // 文件读取完成，跳出循环
                print("[bytesRead == 0]--break")
                      break
            }
    
            // Update file transfer progress
            completeFileSizeQueue.async(flags: .barrier) {
                self.completeFileSize += Int64(bytesRead)
            }
            updateProgress()
            
        }
        
        transferredFilesCount += 1
        
        // 校验文件前后一致性
        if check_integrity
        {
            self.verifyFileIntegrity(sourceURL: sourceURL, destinationURL: destinationURL)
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
            guard let self = self, !self.transfer_cancel else { return }
            
            // 确保在文件校验期间访问文件的权限
            if self.item_from.path.startAccessingSecurityScopedResource() &&
                self.item_to.path.startAccessingSecurityScopedResource() {
                
                defer {
                    // 校验完成后，停止访问文件资源
                    self.item_from.path.stopAccessingSecurityScopedResource()
                    self.item_to.path.stopAccessingSecurityScopedResource()
                }
                // 更新校验状态文案
                DispatchQueue.main.async {
                    self.transferStatusView.file_name = NSLocalizedString("file_manager_backup_integrity_checking", comment: "")
                }
                
                let areFilesSame = LexarFileHash.shared.areFilesEqual(fileURL1: sourceURL, fileURL2: destinationURL)
                if !areFilesSame {
                    print("[verifyFileIntegrity] File mismatch at \(destinationURL)")
                    DispatchQueue.main.async {
                        self.file_integrity_count += 1
                    }
                }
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
            print("Handling error with code: \(error.code), description: \(error.localizedDescription)")
            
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
}

