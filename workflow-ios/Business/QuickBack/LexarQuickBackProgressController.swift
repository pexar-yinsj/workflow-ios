//
//  LexarQuickBackProgressController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/30.
//

import UIKit

public enum errorType {
    case error_cancel       // 用户取消传输过程
    case error_folder_exist // 文件夹已存在
    case error_no_space     // 没有足够空间
    case error_less_space   // 剩余空间较小（目前低于10%即提醒）
    case error_invalid_char // 非法字符输入
}

class transferFinishModel : NSObject {
    var finishStatus: Bool = false
    var source: String = ""
    var des: String = ""
    var folder: String = "/"
    var finishTime: String = ""
    
    var totalSize: String = ""
    var totalFiles: String = ""
    var duration: String = ""
    
    var finish_error_reason : overViewErrorType?
    var file_integrity_count: Int64 = 0
    var file_remaining_count: Int64 = 0
}

class LexarQuickBackProgressController: LexarViewController {

    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    
    public var folderName: String = ""
    
    private var completeFileSize: Int64 = 0
    private var totalFileSize: Int64 = 0
    private var totalFilesCount: Int64 = 0
    
    private var file_Name_cur: String = ""
    
//    private var transferredFiles : Array<String> = []
    private var transferredFilesCount: Int = 0
    
    private var transfer_cancel: Bool = false
    
    private var currentFile: URL?
    
    // 计时器
    private var timer: Timer?
    private var counter: Int = 0
    private var backgroundEnterTime: Date?
    
    private var check_integrity = false
    private var file_integrity_count: Int64 = 0
    
    var filesToTransfer: [URL] = []
    let fileManager = FileManager.default
    
//    let bufferSize = 1024*1024
//    var buffer = [UInt8](repeating: 0, count: 1024*1024)
    
    private var transferStatusView = LexarTransferringView()
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.cancelEdge = true
//        initViews()
    }
    
    deinit {
        // 确保在控制器销毁时停止计时器
        timer?.invalidate()
        // 移除通知观察者
        NotificationCenter.default.removeObserver(self)
    }
    
    func updateTime(with timeDifference: TimeInterval) {
        // 更新计时器时间差
        counter += Int(timeDifference)
    }
    
    func initValues() {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_local()
        check_integrity = mmkv.bool(forKey: Module_user_local_keys.k_file_integrity_check)
        
        completeFileSize = 0
        totalFileSize = 0
        totalFilesCount = 0
        transferredFilesCount = 0
        transfer_cancel = false
        counter = 0
        file_integrity_count = 0
        filesToTransfer = []
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopTimer()
        // 当视图消失时恢复默认设置
        UIApplication.shared.isIdleTimerDisabled = false
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        UIApplication.shared.isIdleTimerDisabled = true
        // 注册后台和前台通知
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterForeground), name: UIApplication.willEnterForegroundNotification, object: nil)
        do {
            try fileManager.createDirectory(at: item_to.path.appendingPathComponent(folderName), withIntermediateDirectories: true, attributes: nil)
        } catch {
            if let err = error as NSError? {
                print(message: "viewDidLoad \(err.code)- \(err.localizedDescription)")
                transfer_cancel = true
                transferFinish(finishStatus: false, error: .error_connection)
            }
        }
        
        initViews()
        scannFilesAndTransfer()
    }
    
    func scannFilesAndTransfer() {
        let customQueue = DispatchQueue(label: "com.lexar.copyQueue")
        customQueue.async { [self] in
            guard item_from.path.startAccessingSecurityScopedResource() &&
                    item_to.path.startAccessingSecurityScopedResource() else {
                // Handle access error
                return
            }
            defer {
                item_from.path.stopAccessingSecurityScopedResource()
                item_to.path.stopAccessingSecurityScopedResource()
            }
            initValues()
            runOnMainThread { [self] in
                transferStatusView.progress = 0
                transferStatusView.percentageOfAll = ""
                transferStatusView.folder = folderName
                transferStatusView.file_name = NSLocalizedString("file_manager_scanning", comment: "")
            }
            scanFilesToTransfer(from: item_from.path, to: item_to.path.appendingPathComponent(folderName))
            if filesToTransfer.isEmpty {
                self.transfer_cancel = true
                transferFinish(finishStatus: true, error: .error_nofile)
                return
            }
            runOnMainThread { [self] in
                startTimer()
            }
            transferFiles()
        }
    }
    
    // 恢复文件夹结构并传输文件
    func transferFiles() {
        autoreleasepool {
            var filesCount = 0 // 文件计数
            for file in filesToTransfer {
                if self.transfer_cancel {return}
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
                            print(message: destinationPath)
                            filesCount += 1
                            copyFile(at: file, to: URL(string: destinationPath)!)
                        }
                    }
                } catch {
                    if let err = error as NSError? {
                        print(message: "transferFiles - \(err.code)-\(err.localizedDescription)")
                        if err.code == 512  { // 512
                            transferFinish(finishStatus: false, error: .error_connection)
                            return
                        }
                        if err.code == 513 { // 513 - 没有将文件“XXX”存储到文件夹“2024-11-30”中的权限。
                            transferFinish(finishStatus: false, error: .error_read)
                            return
                        }
                        if err.code == 642 { // 642- 不能存储文件“XXX”，因为该宗卷是只读宗卷。
                            transferFinish(finishStatus: false, error: .error_write)
                            return
                        }
                        transferFinish(finishStatus: false, error: .error_connection)
                        return
                    }
                    
                }
            }
            if totalFileSize == 0 && filesCount == 0 {
                transferFinish(finishStatus: true, error: .error_nofile)
                return
            }
            if totalFileSize == 0 && filesToTransfer.count > 0 {
                transferFinish(finishStatus: true, error: .error_none)
                return
            }
        }
    }
    
    func copyFile(at sourceURL: URL, to destinationURL: URL) {
        file_Name_cur = sourceURL.lastPathComponent
        currentFile = destinationURL
        let bufferSize = 8 * 1024
        
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        guard let inputStream = InputStream(url: sourceURL),
              let outputStream = OutputStream(url: destinationURL, append: false) else {
            print("Unable to create input or output stream")
            return
        }
        inputStream.open()
        outputStream.open()

        while inputStream.hasBytesAvailable {
            if transfer_cancel == true { return }
            let bytesRead = inputStream.read(&buffer, maxLength: bufferSize)
            if bytesRead > 0 {
                let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
                if bytesWritten <= 0 {
                    if let error = outputStream.streamError as NSError? {
                        print(message: "outputStream.streamError : \(error.code)-\(error.localizedDescription)")
                        if error.code == 28 { // 28 : 设备上无剩余空间
                            removeLastFile()
                            print(message: "NSFileWriteOutOfSpaceError -- \(error.localizedDescription)")
                            transferFinish(finishStatus: false, error: .error_no_space)
                            return
                        } else if error.code == 2 || error.code == 5 || error.code == 6 { // 2 - 文件夹/文件 无法访问  ; 5 输出错误 ; 6 未能完成该操作。设备未配置
                            print(message: "NSFileWriteNoPermissionError -- \(error.localizedDescription)")
                            transferFinish(finishStatus: false, error: .error_connection)
                            return
                        }else {
                            transferFinish(finishStatus: false, error: .error_write)
                            return
                        }
                    }
                    return
                }
            } else if bytesRead < 0 {
                if let error = inputStream.streamError as NSError? {
                    removeLastFile()
                    print(message: "inputStream.streamError : \(error.code)-\(error.localizedDescription)")
                    transferFinish(finishStatus: false, error: .error_read)
                    return
                }
            } else if bytesRead == 0 && inputStream.hasBytesAvailable == true {
                if let error = inputStream.streamError as NSError? {
                    removeLastFile()
                    print(message: "inputStream.streamError : \(error.code)-\(error.localizedDescription)")
                    transferFinish(finishStatus: false, error: .error_read)
                    return
                }
            }
            completeFileSize += Int64(bytesRead)
            
            if inputStream.hasBytesAvailable == false {
                transferredFilesCount += 1
                DispatchQueue.main.async {[self] in
                    // 校验文件前后一致性
                    if check_integrity == true {
                        if self.item_from.path.startAccessingSecurityScopedResource() &&
                            self.item_to.path.startAccessingSecurityScopedResource() {
                            runOnMainThread { [self] in
                                transferStatusView.file_name = NSLocalizedString("file_manager_backup_integrity_checking", comment: "")
                            }
                            DispatchQueue.global(qos: .background).async { [self] in
                                let same = LexarFileHash().areFilesEqual(fileURL1: sourceURL, fileURL2: destinationURL)
                                if same == false {
                                    print(message: "[LexarQuickBackProgressController] Find \(destinationURL)")
                                    self.file_integrity_count += 1
                                }
                                let progresss = Double(completeFileSize) / Double(totalFileSize)
                                if progresss >= 1 {
                                    if self.file_integrity_count == 0 {
                                        transferFinish(finishStatus: true, error: .error_none)
                                        return
                                    } else {
                                        transferFinish(finishStatus: false, error: .error_file_integrity)
                                        return
                                    }
                                }
                            }
                        }
                    } else {
                        let progresss = Double(completeFileSize) / Double(totalFileSize)
                        if progresss >= 1 {
                            if self.file_integrity_count == 0 {
                                transferFinish(finishStatus: true, error: .error_none)
                                return
                            } else {
                                transferFinish(finishStatus: false, error: .error_file_integrity)
                                return
                            }
                        }
                    }
                }
            }
        }

        inputStream.close()
        outputStream.close()
    }
    
    // 未传输完毕的文件,在 Cancel 以及 掉盘 的情况下 移除
    func removeLastFile() {
        guard item_from.path.startAccessingSecurityScopedResource() &&
                item_to.path.startAccessingSecurityScopedResource() else {
            // Handle access error
            return
        }
        do {
            if currentFile != nil {
                try fileManager.removeItem(at: currentFile!)
            }
        } catch {
            if let err = error as NSError? {
                print(message: err)
            }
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
            transfer_cancel = true
            stopTimer()
            let tfModel = transferFinishModel()
            tfModel.finishStatus = finishStatus
            
            tfModel.source = item_from.name
            tfModel.des = item_to.name
            tfModel.folder = "/" + folderName
            tfModel.finishTime = Date().toString(format: .custom("yyyy/MM/dd, HH:mm:ss")) ?? ""
            
            tfModel.totalSize = formatFileSize(bytes: String(completeFileSize))
            tfModel.totalFiles = formatNumberWithComma(Int64(transferredFilesCount))
            // 传输时间小于1秒时,显示1秒
            var time_counter = counter
            if time_counter <= 1 {
                time_counter = 1
            }
            tfModel.duration = formatSecondsToString(seconds: Int64(time_counter))
            
            tfModel.finish_error_reason = error
            
            tfModel.file_integrity_count = self.file_integrity_count
            
            tfModel.file_remaining_count = Int64(Int(totalFilesCount) - self.transferredFilesCount)
            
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
    
    @objc private func handleEnterBackground() {
        // 记录进入后台的时间
        backgroundEnterTime = Date()
        print(message: "EnterBackground counter \(counter)")
        // 暂停计时器
        timer?.invalidate()
    }

    @objc private func handleEnterForeground() {
        if let backgroundEnterTime = backgroundEnterTime {
            // 计算后台停留时间并更新 counter
            let backgroundDuration = Date().timeIntervalSince(backgroundEnterTime)
            counter += Int(backgroundDuration)
            print(message: "EnterForeground counter  \(counter)")
        }
        // 重新启动计时器
        startTimer()
    }
    
}

extension LexarQuickBackProgressController {
    // 启动计时器
    func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(updateTimer), userInfo: nil, repeats: true)
    }

    // 更新计时器
    @objc func updateTimer() {
        counter += 1
        runOnMainThread { [self] in
            transferStatusView.time_speed = getSpeedWithComplete(complete: completeFileSize)
            if totalFileSize > 0 {
                transferStatusView.progress = Double(completeFileSize) / Double(totalFileSize)
            }
            transferStatusView.file_name = file_Name_cur
            transferStatusView.percentageOfAll = formatFileSize(bytes: String(completeFileSize)) + " of " + formatFileSize(bytes: String(totalFileSize))
        }
    }

    // 停止计时器
    func stopTimer() {
        timer?.invalidate()
        timer = nil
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
                    removeLastFile()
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
    
    func getSpeedWithComplete(complete: Int64) ->String {
        var speed : Int = 1
        if counter > 0 && complete > 0{
            speed = Int(complete) / Int(counter)
            let leftsize = totalFileSize - complete
            let leftTime = leftsize / Int64(speed)
            return formatSecondsToString(seconds: leftTime) + " (" + formatFileSize(bytes: String(Int64(speed))) + "/s)"
        }
        return ""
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
                } else {
                    transfer_cancel = true
                    transferFinish(finishStatus: false, error: .error_read)
                    return
                }
            }
        }
    }
}
