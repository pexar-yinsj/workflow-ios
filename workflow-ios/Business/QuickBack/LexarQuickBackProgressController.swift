//
//  LexarQuickBackProgressController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/30.
//

import UIKit

class LexarQuickBackProgressController: LexarViewController {

    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    
    public var folderName: String = ""
    
    
    
    
    private var completeFileSize: Int64 = 0
    private var totalFileSize: Int64 = 0
    
    var timer: Timer?
    var counter: Int = 0
    
    // transferred files
    var transferredFiles: Array<URL> = []
    
    private var transferStatusView = LexarTransferringView()
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        initViews()
        
        startTimer()
        transferFiles()
    }
    
    func initViews() {
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back
        titleView.title = "Transferring"
        view.addSubview(titleView)
        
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
    }
    
    func transferFiles() {
        let des = item_to.path.absoluteString + folderName // 注意/
        let desUrl = URL(string: des)
        if item_from.path.startAccessingSecurityScopedResource() &&
            item_to.path.startAccessingSecurityScopedResource() {
            // all files size
            totalFileSize = folderSize(at: item_from.path)
            let customQueue = DispatchQueue(label: "com.lexar.copyQueue")
            customQueue.async { [self] in
                copyDirectoryIOStream(at: item_from.path, to: desUrl!)
            }
        }
    }
    
    deinit {
        stopTimer()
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
        transferStatusView.time_speed = getSpeedWithComplete(complete: completeFileSize)
    }

    // 停止计时器
    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    
    func copyDirectoryIOStream(at sourceURL: URL, to destinationURL: URL) {
        do {
            // 创建目标文件夹
            try FileManager.default.createDirectory(at: destinationURL, withIntermediateDirectories: true, attributes: nil)
            
            // 获取源文件夹中的所有内容
            let contents = try FileManager.default.contentsOfDirectory(at: sourceURL, includingPropertiesForKeys: nil, options: []/*[.skipsHiddenFiles]*/)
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
                    copyFile(fromPath: item, toPath: destinationItemURL)
                }
            }
        } catch {
            print("Error occurred while copying directory: \(error.localizedDescription)")
        }
    }
    
    func copyFile(fromPath srcPath: URL, toPath destPath: URL) {
        guard let fileSize = getFileSize(atPath: srcPath) else {
            print("无法获取源文件大小")
            return
        }

        let bufferSize = determineBufferSize(forFileSize: fileSize)

        guard let inputStream = InputStream(fileAtPath: srcPath.absoluteString),
              let outputStream = OutputStream(toFileAtPath: destPath.absoluteString, append: false) else {
            print("无法打开文件流")
            return
        }

        inputStream.open()
        outputStream.open()

        defer {
            inputStream.close()
            outputStream.close()
        }

        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer {
            buffer.deallocate()
        }

        var totalBytesRead: Int64 = 0

        while inputStream.hasBytesAvailable {
            let bytesRead = inputStream.read(buffer, maxLength: bufferSize)
            if bytesRead < 0 {
                if let error = inputStream.streamError {
                    print("Error occurred while reading: \(error.localizedDescription)")
                }
                break
            }
            if bytesRead == 0 {
                break
            }

            totalBytesRead += Int64(bytesRead)
            completeFileSize += Int64(bytesRead)

            let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
            if bytesWritten < 0 {
                if let error = outputStream.streamError {
                    print("Error occurred while writing: \(error.localizedDescription)")
                }
                break
            }

            let progress_single_file = Double(totalBytesRead) / Double(fileSize) * 100
            
            let progresss = Double(completeFileSize) / Double(totalFileSize)
            
            DispatchQueue.main.async {[self] in
                transferStatusView.progress = progresss
                transferStatusView.file_name = srcPath.lastPathComponent
                transferStatusView.percentageOfAll = formatFileSize(bytes: String(completeFileSize)) + " of " + formatFileSize(bytes: String(totalFileSize))
                if progresss >= 1 {
                    transferredFinish()
                }
           }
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
    
    func folderSize(at url: URL) -> Int64 {
        var totalSize: Int64 = 0
        
        do {
            let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil)
            while let fileURL = fileEnumerator?.nextObject() as? URL {
                let size = try fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                totalSize += Int64(size)
            }
        } catch {
            print("Error while trying to get folder size: \(error)")
        }
        
        return totalSize
    }
    
    func getFileSize(atPath path: URL) -> Int64? {
        let fileManager = FileManager.default
        do {
            guard let decodedSrcPath = path.path().removingPercentEncoding else {
                print("无法解码文件路径")
                return nil
            }
            let attributes = try fileManager.attributesOfItem(atPath: decodedSrcPath)
            if let fileSize = attributes[.size] as? Int64 {
                return fileSize
            } else {
                print("无法获取文件大小")
                return nil
            }
        } catch {
            print("获取文件属性时出错: \(error.localizedDescription)")
            return nil
        }
    }
    
    func determineBufferSize(forFileSize fileSize: Int64) -> Int {
        // 根据文件大小确定缓冲区大小
        switch fileSize {
        case 0..<1024:
            return 512 // 小于1KB，使用512字节的缓冲区
        case 1024..<1048576:
            return 4096 // 小于1MB，使用4KB的缓冲区
        case 1048576..<1073741824:
            return 65536 // 小于1GB，使用64KB的缓冲区
        default:
            return 262144 // 大于等于1GB，使用256KB的缓冲区
        }
    }
    
    
    
    func transferredFinish() {
        
    }
}
