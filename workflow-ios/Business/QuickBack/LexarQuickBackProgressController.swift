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
}

class LexarQuickBackProgressController: LexarViewController {

    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    
    public var folderName: String = ""
    
    private var completeFileSize: Int64 = 0
    private var totalFileSize: Int64 = 0
    
    private var file_Name_cur: String = ""
    
//    private var transferredFiles : Array<String> = []
    private var transferredFilesCount: Int = 0
    
    private var transfer_cancel: Bool = false
    
    // 计时器
    private var timer: Timer?
    private var counter: Int = 0
    
    private var check_integrity = false
    private var file_integrity_count: Int64 = 0
    
    var filesToTransfer: [URL] = []
    let fileManager = FileManager.default
    
//    let bufferSize = 1024*1024
//    var buffer = [UInt8](repeating: 0, count: 1024*1024)
    
    private var transferStatusView = LexarTransferringView()
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        initViews()
    }
    
    func initValues() {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_local()
        check_integrity = mmkv.bool(forKey: Module_user_local_keys.k_file_integrity_check)
        
        completeFileSize = 0
        totalFileSize = 0
        transferredFilesCount = 0
        transfer_cancel = false
        counter = 0
        file_integrity_count = 0
    }
    
    override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            // 当视图消失时恢复默认设置
            UIApplication.shared.isIdleTimerDisabled = false
        }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        UIApplication.shared.isIdleTimerDisabled = true
        
        initViews()
        scannFilesAndTransfer()
    }
    
    func scannFilesAndTransfer() {
        let customQueue = DispatchQueue(label: "com.lexar.copyQueue")
        customQueue.async { [self] in
            if item_from.path.startAccessingSecurityScopedResource() &&
                item_to.path.startAccessingSecurityScopedResource() {
                
                initValues()
                runOnMainThread { [self] in
                    transferStatusView.progress = 0
                    transferStatusView.folder = folderName
                    transferStatusView.file_name = "扫描中"
                }
                scanFilesToTransfer(from: item_from.path, to: item_to.path.appendingPathComponent(folderName))
                if filesToTransfer.count == 0 {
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
    }
    
    // 恢复文件夹结构并传输文件
    func transferFiles() {
        for file in filesToTransfer {
            var destinationPath = file.absoluteString.replacingOccurrences(of: item_from.path.absoluteString, with: item_to.path.appendingPathComponent(folderName).absoluteString)
            
            do {
                var destinationDir = destinationPath.deletingLastPathComponent
                if destinationDir.hasPrefix("file:/") && !destinationDir.hasPrefix("file:///") {
                    destinationDir = destinationDir.replacingOccurrences(of: "file:/", with: "file:///")
                }
                if destinationDir.contains(folderName) && !destinationDir.contains(folderName+"/") {
                    destinationDir = destinationDir.replacingOccurrences(of: folderName, with: "\(folderName)/")
                }
                if destinationPath.contains(folderName) && !destinationPath.contains(folderName+"/") {
                    destinationPath = destinationPath.replacingOccurrences(of: folderName, with: "\(folderName)/")
                }
                if !fileManager.fileExists(atPath: destinationDir) {
                    try fileManager.createDirectory(at: URL(string: destinationDir)!, withIntermediateDirectories: true, attributes: nil)
                }
                
//                DispatchQueue.global(qos: .background).async { [self] in
                    autoreleasepool {
                        copyFile(at: file, to: URL(string: destinationPath)!)
                    }
//                }
            } catch {
                print("传输文件时出错: \(error.localizedDescription)")
            }
        }
    }

    
    func initViews() {
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back
        titleView.title = "Transferring"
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
        tipsConnect.text = "To avoid data loss, please stay in the app and keep the storage devices connected."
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
        
        let cancelTrans = getLexarSecondaryButton(title: "Cancel", sizeType: .s_large)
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
    
//    func transferFiles() {
//        var des = item_to.path.absoluteString + "/" + folderName
//        if des.hasSuffix("/") {
//            des = item_to.path.absoluteString + folderName
//        } else {
//            des = item_to.path.absoluteString + "/" + folderName
//        }
//        let desUrl = URL(string: des)
//        if item_from.path.startAccessingSecurityScopedResource() &&
//            item_to.path.startAccessingSecurityScopedResource() {
//            // all files size
//            totalFileSize = folderSize(at: item_from.path)
//            let customQueue = DispatchQueue(label: "com.lexar.copyQueue")
//            customQueue.async { [self] in
//                copyDirectoryIOStream(at: item_from.path, to: desUrl!)
//            }
//        }
//    }
    
    func transferFinish(finishStatus: Bool, error: overViewErrorType?) {
        runOnMainThread { [self] in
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
    
    
}

extension LexarQuickBackProgressController {
    // 启动计时器
    func startTimer() {
        timer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(updateTimer), userInfo: nil, repeats: true)
    }

    // 更新计时器
    @objc func updateTimer() {
        counter += 1
        runOnMainThread { [self] in
            transferStatusView.time_speed = getSpeedWithComplete(complete: completeFileSize)
            transferStatusView.progress = Double(completeFileSize) / Double(totalFileSize)
            transferStatusView.file_name = file_Name_cur
            transferStatusView.percentageOfAll = formatFileSize(bytes: String(completeFileSize)) + " of " + formatFileSize(bytes: String(totalFileSize))
        }
    }

    // 停止计时器
    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    
    func copyDirectoryIOStream(at sourceURL: URL, to destinationURL: URL) {
        do {
            
            if transfer_cancel == true {return}
            
            // 创建目标文件夹
            if !fileManager.fileExists(atPath: destinationURL.path) {
                do {
                    try fileManager.createDirectory(at: destinationURL, withIntermediateDirectories: true, attributes: nil)
                } catch {
                    print("创建目录时出错: \(error)")
                }
            } else {
                print("目录已存在: \(destinationURL.path)")
            }
            
            // 获取源文件夹中的所有内容
            let contents = try fileManager.contentsOfDirectory(at: sourceURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            if contents.count == 0 {
                transferFinish(finishStatus: true, error: .error_none)
                return
            }
            for item in contents {
                let destinationItemURL = destinationURL.appendingPathComponent(item.lastPathComponent)
                // 检查项目是文件还是文件夹
                var isDirectory: ObjCBool = false
                FileManager.default.fileExists(atPath: item.path, isDirectory: &isDirectory)
                
                if isDirectory.boolValue {
                    // 如果是文件夹，递归复制
                    copyDirectoryIOStream(at: item, to: destinationItemURL)
                } else {
                    // 如果是文件，使用流进行复制
                    // 添加缓存池
                    autoreleasepool {
                        if filesToTransfer.contains(item) {
                            copyFile(at: item, to: destinationItemURL)
                        }
                    }
                }
            }
        } catch {
            print("Error occurred while copying directory: \(error.localizedDescription)")
        }
    }
    
    func copyFile(at sourceURL: URL, to destinationURL: URL) {
        file_Name_cur = sourceURL.lastPathComponent
        let bufferSize = 8 * 1024
//        if let fs = try? sourceURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
//            bufferSize = determineBufferSize(forFileSize: Int64(fs))
//        }
        
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        guard let inputStream = InputStream(url: sourceURL),
              let outputStream = OutputStream(url: destinationURL, append: false) else {
            print("Unable to create input or output stream")
            return
        }
        inputStream.open()
        outputStream.open()

        while inputStream.hasBytesAvailable {
            
            if transfer_cancel == true {return}
            let bytesRead = inputStream.read(&buffer, maxLength: bufferSize)
            if bytesRead > 0 {
                let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
                print(message: "Thread.current = \(Thread.current)")
                if bytesWritten < 0 {
                    // 写入失败
                    transferFinish(finishStatus: false, error: .error_connection)
                    return
                }
            } else if bytesRead < 0 {
                if let error = inputStream.streamError as NSError? {
                    if error.code == 6 {// disk 断开连接
                        transferFinish(finishStatus: false, error: .error_connection)
                    } else {
                        transferFinish(finishStatus: false, error: .error_read)
                    }
                }
                return
            }
            completeFileSize += Int64(bytesRead)
            
            DispatchQueue.main.async {[self] in
                let progresss = Double(completeFileSize) / Double(totalFileSize)
                if progresss >= 1 {
                    if self.file_integrity_count == 0 {
                        transferFinish(finishStatus: true, error: .error_none)
                    } else {
                        transferFinish(finishStatus: false, error: .error_file_integrity)
                    }
                    
                }
            }
            if inputStream.hasBytesAvailable == false {
                transferredFilesCount += 1
                // 校验文件前后一致性
                if check_integrity == true {
                    if self.item_from.path.startAccessingSecurityScopedResource() &&
                        self.item_to.path.startAccessingSecurityScopedResource() {
                            DispatchQueue.global(qos: .background).async {
                            let same = LexarFileHash().filesCheck(source: sourceURL, des: destinationURL)
                            if same == false {
                                self.file_integrity_count += 1
                            }
                        }
                    }
                }
            }
        }

        inputStream.close()
        outputStream.close()
    }
    
    
    
    /// 取消传输过程
    @objc func cancelTransferFiles() {
        alertActions(ert: .error_cancel)
    }
    
    public func alertActions(ert: errorType) {
        switch ert {
        case .error_cancel:
            LexarAlertController.alert("", message: "Data is transferring,are you sure you want to cancel?",
                                       buttons: ["No", "Yes"]) { [self] action, idx in
                if idx == 1 {
                    self.transfer_cancel = true
                    stopTimer()
                    transferFinish(finishStatus: false, error: .error_cancel)
                }
            }
            break
        case .error_folder_exist:
            let msg = String(format: "Folder %@ already exists. Do you want to continue the backup?", folderName)
            LexarAlertController.alert("", message: msg,
                                       buttons: ["No", "Yes"]) { action, idx in
                if idx == 1 {
                    
                }
            }
            break
        case .error_no_space:
            LexarAlertController.alert("", message: "The backup destination does not have enough space to fit the backup.",
                                       buttons: ["Yes"]) { action, idx in
            }
            break
        case .error_less_space:
            let msg = "The backup destination has only 10% more space than the source data, which may result in a backup failure. Do you want to continue?"
            LexarAlertController.alert("", message: msg,
                                       buttons: ["No", "Yes"]) { action, idx in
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
    
    func determineBufferSize(forFileSize fileSize: Int64) -> Int {
        switch fileSize {
        case 0..<1024:
            return 512 // 小于1KB
        case 1024..<1024 * 1024:
            return 1024 * 8 // 小于1MB
        case 1048576..<1024 * 1024 * 1024:
            return 1024 * 1024 // 小于1GB
        default:
            return 1024 * 1024 // 大于等于1GB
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
                        } else {
                            // 文件存在，比较大小
                            let sourceAttributes = try fileManager.attributesOfItem(atPath: sourceFilePath.path)
                            let destinationAttributes = try fileManager.attributesOfItem(atPath: destinationFilePath.path)
                            
                            if let sourceSize = sourceAttributes[.size] as? Int64,
                               let destinationSize = destinationAttributes[.size] as? Int64 {
                                if sourceSize != destinationSize {
                                    filesToTransfer.append(sourceFilePath)
                                    totalFileSize += sourceSize
                                }
                            }
                        }
                    }
                }
            }
        } catch {
            print("扫描文件时出错: \(error.localizedDescription)")
        }
    }
}
