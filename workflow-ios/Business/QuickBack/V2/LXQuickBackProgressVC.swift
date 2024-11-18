//
//  LXQuickBackProgressVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/12.
//

import UIKit

class LXQuickBackProgressVC: LexarViewController {
    
    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    public var folderName: String = ""
    
    private(set) var completeFileSize: Int64 = 0
    private var totalFileSize: Int64 = 0
    
    private var file_Name_cur: String = ""
    
    //    private var transferredFiles : Array<String> = []
    private var transferredFilesCount: Int = 0
    
    private var transfer_cancel: Bool = false
    
    private var sourcePath: URL?
    private var destinationPath: URL?

    
    // 计时器
    private var timer: Timer?
//    private var counter: Int = 0
    
    private var check_integrity = false
    private var file_integrity_count: Int64 = 0
    
    private var transferStartTime: Date?
    
    var filesToTransfer: [URL] = []
    let fileManager = FileManager.default
    
    //    let bufferSize = 1024*1024
    //    var buffer = [UInt8](repeating: 0, count: 1024*1024)
    
    private var transferStatusView = LexarTransferringView()
    
    let completeFileSizeQueue = DispatchQueue(label: "com.lexar.completeFileSizeQueue")
    
    let transferQueue = DispatchQueue(label: "com.lexar.transferQueue",qos: .userInitiated, attributes: .concurrent)
    
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.cancelEdge = true
        initViews()
    }
    
    func initValues() {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_local()
        check_integrity = mmkv.bool(forKey: Module_user_local_keys.k_file_integrity_check)
        
        completeFileSize = 0
        totalFileSize = 0
        transferredFilesCount = 0
        transfer_cancel = false
//        counter = 0
        file_integrity_count = 0
        filesToTransfer = []
        transferStartTime = Date() // Start time for transfer
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
//        stopTimer()
        // 当视图消失时恢复默认设置
        UIApplication.shared.isIdleTimerDisabled = false
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        UIApplication.shared.isIdleTimerDisabled = true
        
        try? fileManager.createDirectory(at: item_to.path.appendingPathComponent(folderName), withIntermediateDirectories: true, attributes: nil)
        
        initViews()
        scannFilesAndTransfer()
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
        
        sourcePath = nil
        destinationPath = nil
        filesToTransfer.removeAll()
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
            transfer_cancel = true
//            stopTimer()
            let tfModel = transferFinishModel()
            tfModel.finishStatus = finishStatus
            
            tfModel.source = item_from.name
            tfModel.des = item_to.name
            tfModel.folder = "/" + folderName
            tfModel.finishTime = Date().toString(format: .custom("yyyy/MM/dd, HH:mm:ss")) ?? ""
            
            tfModel.totalSize = formatFileSize(bytes: String(completeFileSize))
            tfModel.totalFiles = formatNumberWithComma(Int64(transferredFilesCount))
            // 传输时间小于1秒时,显示1秒
//            var time_counter = counter
//            if time_counter <= 1 {
//                time_counter = 1
//            }
//            tfModel.duration = formatSecondsToString(seconds: Int64(time_counter))
            // Calculate duration
            let elapsedSeconds = transferStartTime.map { Date().timeIntervalSince($0) } ?? 1
            tfModel.duration = formatSecondsToStringNew(seconds: Int64(max(elapsedSeconds, 1)))
            
            tfModel.finish_error_reason = error
            
            tfModel.file_integrity_count = self.file_integrity_count
            
            let transferfinish = LexarTransferFinishViewController()
            transferfinish.modalPresentationStyle = .fullScreen
            transferfinish.tfModel = tfModel
            self.present(transferfinish, animated: true)
            transferfinish.retryClosure = { [self] in
                UIApplication.shared.isIdleTimerDisabled = true
                initValues()
                scannFilesAndTransfer()
            }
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
                    transferFinish(finishStatus: true, error: .error_cancel)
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
    
//    func getSpeedWithComplete(complete: Int64) ->String {
//        var speed : Int = 1
//        if counter > 0 && complete > 0{
//            speed = Int(complete) / Int(counter)
//            let leftsize = totalFileSize - complete
//            let leftTime = leftsize / Int64(speed)
//            return formatSecondsToString(seconds: leftTime) + " (" + formatFileSize(bytes: String(Int64(speed))) + "/s)"
//        }
//        return ""
//    }
    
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



extension LXQuickBackProgressVC {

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
//                sourcePath.stopAccessingSecurityScopedResource()
//                destPath.stopAccessingSecurityScopedResource()
            }
            
            // Initialize transfer values and reset progress view
            strongSelf.initValues()
            DispatchQueue.main.async {
                strongSelf.transferStatusView.progress = 0
                strongSelf.transferStatusView.folder = strongSelf.folderName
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
    
    // File transfer processing with concurrency control and memory optimization
    func transferFiles() {
        let transferGroup = DispatchGroup() // Tracks file transfer completion
        let semaphore = DispatchSemaphore(value: 20) // Limits concurrent file transfers

        for file in filesToTransfer {
            if transfer_cancel { return }
            autoreleasepool { [self] in
                let fromString = item_from.path.absoluteString
                let toString = item_to.path.appendingPathComponent(folderName).absoluteString
                var destinationPath = file.absoluteString.replacingOccurrences(of: fromString, with: toString)
                
                do {
                    var isDirectory: ObjCBool = false
                    if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
                        if isDirectory.boolValue {
                            try fileManager.createDirectory(at: URL(string: destinationPath)!, withIntermediateDirectories: true, attributes: nil)
                        } else {
                            // Ensure valid URL format
                            if let range = destinationPath.range(of: "//", options: .backwards) {
                                destinationPath = destinationPath.replacingCharacters(in: range, with: "/")
                            }
                            if destinationPath.hasPrefix("file://") && !destinationPath.hasPrefix("file:///") {
                                destinationPath = destinationPath.replacingOccurrences(of: "file://", with: "file:///")
                            }
                            
                            // Track each file transfer in the group and use semaphore to manage concurrency
                            transferGroup.enter()
                            transferQueue.async {
                                semaphore.wait()
                                defer {
                                      semaphore.signal() // Release the semaphore
                                      transferGroup.leave() // Leave the group
                                  }
                                // Perform the file copy with a completion callback
                                self.copyFile(at: file, to: URL(string: destinationPath)!) { fileName in
                                    DispatchQueue.main.async {
                                        self.transferStatusView.file_name = fileName
                                        self.updateProgress()
                                    }
                                }
//                                transferGroup.leave()
                            }
                        }
                    }
                } catch {
                    print("Error: \(error.localizedDescription)")
                }
            }
        }

        // Completion handler once all file transfers are done
        transferGroup.notify(queue: DispatchQueue.main) {
            self.completeFileSizeQueue.sync {
                print("[transferGroup] totalFileSize: \(self.totalFileSize), completeFileSize: \(self.completeFileSize)")
            }
            if self.completeFileSize >= self.totalFileSize {
                self.transferFinish(finishStatus: true, error: nil)
            }
        }
    }
    
   func transferFiles_limited() {
        // Create an OperationQueue with a concurrency limit
        let transferQueue = OperationQueue()
        transferQueue.maxConcurrentOperationCount = 4 // Limits concurrent file transfers
        
        let transferGroup = DispatchGroup() // Tracks file transfer completion
        
        for file in filesToTransfer {
            if transfer_cancel { return } // Stop if transfer is cancelled
            
            autoreleasepool {
                let fromString = item_from.path.absoluteString
                let toString = item_to.path.appendingPathComponent(folderName).absoluteString
                var destinationPath = file.absoluteString.replacingOccurrences(of: fromString, with: toString)
                
                do {
                    var isDirectory: ObjCBool = false
                    if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
                        if isDirectory.boolValue {
                            try fileManager.createDirectory(at: URL(string: destinationPath)!, withIntermediateDirectories: true, attributes: nil)
                        } else {
                            // Ensure valid URL format
                            if let range = destinationPath.range(of: "//", options: .backwards) {
                                destinationPath = destinationPath.replacingCharacters(in: range, with: "/")
                            }
                            if destinationPath.hasPrefix("file://") && !destinationPath.hasPrefix("file:///") {
                                destinationPath = destinationPath.replacingOccurrences(of: "file://", with: "file:///")
                            }
                            
                            // Track each file transfer in the group
                            transferGroup.enter()
                            
                            // Create a transfer operation to handle this file copy
                            let transferOperation = BlockOperation {
                                defer { transferGroup.leave() } // Leave the group after task completes
                            
                                // Perform the file copy with a completion callback
                                self.copyFile(at: file, to: URL(string: destinationPath)!) { fileName in
                                    DispatchQueue.main.async {
                                        self.transferStatusView.file_name = fileName
                                        self.updateProgress()
                                    }
                                }
                               
                            }
                            
                            // Add the operation to the queue
                            transferQueue.addOperation(transferOperation)
                        }
                    }
                } catch {
                    print("Error: \(error.localizedDescription)")
                }
            }
        }
        
        // Completion handler once all file transfers are done
        transferGroup.notify(queue: DispatchQueue.main) {
            self.completeFileSizeQueue.sync {
                print("[transferGroup] totalFileSize: \(self.totalFileSize), completeFileSize: \(self.completeFileSize)")
            }
            if self.completeFileSize >= self.totalFileSize {
                self.transferFinish(finishStatus: true, error: nil)
            }
        }
    }
    
    // Optimized file copy function with progress updates
    func copyFile(at sourceURL: URL, to destinationURL: URL, completion: @escaping (String) -> Void) {
//        file_Name_cur = sourceURL.lastPathComponent
        let fileName = sourceURL.lastPathComponent
        let bufferSize = 256 * 1024 // Buffer size for read/write optimization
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
        
        while inputStream.hasBytesAvailable {
            if transfer_cancel {
                print("Transfer canceled.")
                try? fileManager.removeItem(at: destinationURL)
                return
            }
            autoreleasepool {
                let bytesRead = inputStream.read(&buffer, maxLength: bufferSize)
                if bytesRead > 0 {
                    let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
                    if bytesWritten < 0, let error = outputStream.streamError as NSError? {
                        handleError(error: error)
                        return
                    }
                    
                    // Update file transfer progress
                    completeFileSizeQueue.async(flags: .barrier) {
                        self.completeFileSize += Int64(bytesRead)
                    }
                    updateProgress()
                } else if bytesRead < 0, let error = inputStream.streamError as NSError? {
                    handleError(error: error)
                    return
                }
            }
        }
        
        // Completion callback after file transfer completes
        completion(fileName)
        
        transferredFilesCount += 1
        if check_integrity {
            transferQueue.async {
                self.verifyFileIntegrity(sourceURL: sourceURL, destinationURL: destinationURL)
            }
        }
    }
    
    // Update transfer progress on the main thread
    private func updateProgress() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // Safely update UI elements
            self.transferStatusView.progress = Double(self.completeFileSize) / Double(self.totalFileSize)
//            self.transferStatusView.file_name = self.file_Name_cur
            self.transferStatusView.time_speed = self.getSpeedWithComplete(complete: self.completeFileSize)
            self.transferStatusView.percentageOfAll = "\(self.formatFileSizeNew(bytes: self.completeFileSize)) of \(self.formatFileSizeNew(bytes: self.totalFileSize))"
        }
    }
    
    // Handle errors during file streaming
    private func handleError(error: NSError) {
        DispatchQueue.main.async { [self] in
            switch error.code {
            case 5:
                transferFinish(finishStatus: false, error: .error_connection)
            case NSFileWriteOutOfSpaceError:
                transferFinish(finishStatus: false, error: .error_no_space)
            default:
                transferFinish(finishStatus: false, error: .error_write)
            }
        }
    }
    
    // Verify file integrity asynchronously if required
    private func verifyFileIntegrity(sourceURL: URL, destinationURL: URL) {
        if item_from.path.startAccessingSecurityScopedResource() && item_to.path.startAccessingSecurityScopedResource() {
            defer {
                item_from.path.stopAccessingSecurityScopedResource()
                item_to.path.stopAccessingSecurityScopedResource()
            }
            let integrityMatch = LexarFileHash.shared.areFilesEqual(fileURL1: sourceURL, fileURL2: destinationURL)
            if !integrityMatch {
                DispatchQueue.main.async { [self] in
                    file_integrity_count += 1
                }
            }
        } else {
            print("Failed to access security-scoped resources for file integrity check.")
        }
    }
    
    // Scan files to transfer, handling directories and file sizes
    func scanFilesToTransfer(from sourcePathUrl: URL, to destinationPathUrl: URL) {
        do {
            let sourceFiles = try fileManager.contentsOfDirectory(at: sourcePathUrl, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            
            for file in sourceFiles {
                let destinationFilePath = destinationPathUrl.appendingPathComponent(file.lastPathComponent)
                var isDirectory: ObjCBool = false
                
                if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        filesToTransfer.append(file)
                        // Recursively scan directories
                        scanFilesToTransfer(from: file, to: destinationFilePath)
                    } else {
                        // Check if file exists in destination and if sizes match
                        if !fileManager.fileExists(atPath: destinationFilePath.path) {
                            filesToTransfer.append(file)
                            let sourceAttributes = try fileManager.attributesOfItem(atPath: file.path)
                            if let size = sourceAttributes[.size] as? Int64 {
                                totalFileSize += size
                            }
                        } else {
                            // Compare sizes if the file exists in both locations
                            let sourceSize = try fileManager.attributesOfItem(atPath: file.path)[.size] as? Int64
                            let destinationSize = try fileManager.attributesOfItem(atPath: destinationFilePath.path)[.size] as? Int64
                            
                            if sourceSize != destinationSize {
                                filesToTransfer.append(file)
                                totalFileSize += sourceSize ?? 0
                            }
                        }
                    }
                }
            }
        } catch {
            print("Error scanning files: \(error.localizedDescription)")
            transfer_cancel = true
            transferFinish(finishStatus: false, error: .error_connection)
        }
    }
}
