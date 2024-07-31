//
//  LexarHomeViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit


class LexarHomeViewController: LexarViewController , UIDocumentPickerDelegate {
    
    var sourceURL: URL?
    var destinationURL: URL?
    var progress: Progress?
    var tableView : UITableView!
    let fileManager = FileManager.default
    let sandboxDirectoryURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    var toFilesClick = false
    var lexarFileManager = LexarOSFileManager.default()
    
    var progress_label = UILabel()
    var log_label = UILabel()
    var time_label = UILabel()
    var ttttime: Double = 0.0
    
    var setDesUrl : URL?
    var totalSize : Int64 = 0
    var finishSize : Int64 = 0
    
    var lastTimeInterval : TimeInterval = Date().timeIntervalSince1970
    
    var completeBufferSize = 0
    
    var xxxxxxxxxxxxxx : URL?
    
    
    
    private struct Misc {
        static let cellIdentifier = "filesInfoCell"
    }
    
    private var items: [LexarDiskInfo] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let quickBackBtn = UIButton(type: .system)
        quickBackBtn.frame = CGRectMake(50, 200, 100, 40)
        quickBackBtn.addTarget(self, action: #selector(quickBackAction), for: .touchUpInside)
        quickBackBtn.setTitle("Quick Back", for: .normal)
        quickBackBtn.layer.borderColor = UIColor.red.cgColor
        view.addSubview(quickBackBtn)
        
        let showContent = UIButton(type: .system)
        showContent.frame = CGRectMake(250, 200, 100, 40)
        showContent.addTarget(self, action: #selector(showContentAction), for: .touchUpInside)
        showContent.setTitle("Show Content", for: .normal)
        showContent.layer.borderColor = UIColor.red.cgColor
        view.addSubview(showContent)
        
        
        
        let copyBtn = UIButton(type: .system)
        copyBtn.frame = CGRectMake(50, 100, 100, 40)
        copyBtn.addTarget(self, action: #selector(copyFilePath), for: .touchUpInside)
        copyBtn.setTitle("Copy Files", for: .normal)
        copyBtn.layer.borderColor = UIColor.red.cgColor
        view.addSubview(copyBtn)
        
        let toBtn = UIButton(type: .system)
        toBtn.frame = CGRectMake(180, 100, 100, 40)
        toBtn.addTarget(self, action: #selector(toFile), for: .touchUpInside)
        toBtn.setTitle("To Files", for: .normal)
        toBtn.layer.borderColor = UIColor.red.cgColor
        view.addSubview(toBtn)
        
        tableView = UITableView(frame: CGRectMake(0, 260, kScreenWidth, 500))
        tableView.register(LexarDiskListCell.self, forCellReuseIdentifier: Misc.cellIdentifier)
        tableView.backgroundColor = .white
        tableView.delegate = self
        tableView.dataSource = self
        tableView.rowHeight = 52
        tableView.separatorInset = .zero
        view.addSubview(tableView)
        
        progress_label = UILabel(frame: CGRectMake(0, 480, 400, 30))
        progress_label.numberOfLines  = 2
        progress_label.text = "waiting to start"
        progress_label.textColor = .black
        progress_label.textAlignment = .left
        view.addSubview(progress_label)
        log_label = UILabel(frame: CGRectMake(0, 520, 400, 80))
        log_label.numberOfLines = 0
        log_label.text = ""
        log_label.textColor = .black
        log_label.textAlignment = .left
        view.addSubview(log_label)
        
        time_label = UILabel(frame: CGRectMake(0, 660, 400, 80))
        time_label.numberOfLines = 0
        time_label.text = ""
        time_label.textColor = .black
        time_label.textAlignment = .left
        view.addSubview(time_label)
//        updateTime()
//        Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { _ in
//            self.updateTime()
//        }
//        view.backgroundColor = getLexarColor(type: .color_background0)
//        let viewtest = UIImageView(frame: CGRectMake(100, 400, 200, 150))
//        viewtest.contentMode = .center
//        viewtest.backgroundColor = .green
//        viewtest.image = UIImage(named: "Group 427322388")
//        view.addSubview(viewtest)
//        viewtest.Lexar_shadow0()
        
        let btn = getLexarSecondaryButton(title: "ssSss", sizeType: .s_large)
//        btn.isEnabled = false
        view.addSubview(btn)
        btn.snp.makeConstraints { make in
            make.left.equalTo(100)
            make.size.equalTo(CGSize(width: 100, height: 52))
            make.bottom.equalTo(-200)
        }
    }
    
    func updateTime() {
        let date = Date()
        let calendar = Calendar.current
        let minute = calendar.component(.minute, from: date)
        let second = calendar.component(.second, from: date)
        let millisecond = calendar.component(.nanosecond, from: date) / 1000000
        time_label.text = "\(Date().timeIntervalSince1970)"
    }
    
    @objc func quickBackAction() {
        let quickBack = LexarQuickBackController()
        quickBack.modalPresentationStyle = .fullScreen
        self.present(quickBack, animated: true)
        self.navigationController?.pushViewController(quickBack, animated: true)
        
//        let xxxx = LexarTransferOverView()
//        xxxx.setContent(finish_status: true, totalSize: "100G", files: "2,346", duration: "8 min 4 sec")
//        xxxx.setContent(finish_status: false, reason: "Integrity issues detected in 100 files, please verify the files and try again.")
//        view.addSubview(xxxx)
//        xxxx.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.center.equalTo(view.snp.center)
//        }
    }
    
    @objc func showContentAction() {
        
//        let pick = LexarActionSheetViewController()
//        pick.actionSheetType = .calendarPicker
//        pick.modalPresentationStyle = .overFullScreen
//        self.present(pick, animated: true)
        
//        let item_f = items[1]
//        if item_f.path.startAccessingSecurityScopedResource() {
//            let files = FileBrowser.init(initialPath: item_f.path, allowEditing: false, showCancelButton: true)
//            files.modalPresentationStyle = .fullScreen
//            present(files, animated: true, completion: nil)
//        }
//        print(message: "")
        let vieww = UIView(frame: CGRectMake(24, 300, kScreenWidth-48, 10))
        vieww.backgroundColor = .yellow
        let progress_view = LexarProgressView(frame: CGRectMake(0, 1, kScreenWidth-48, 8))
        progress_view.progressColors = [.colorWith(hexString: "#8CF18C"), .colorWith(hexString: "#087D10")]
        vieww.addSubview(progress_view)
        progress_view.progress = 0.4
        view.addSubview(vieww)
        
        
    }
    
    @objc func copyFilePath() {
        toFilesClick = false
        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        documentPicker.delegate = self
        self.present(documentPicker, animated: true, completion: nil)
    }
    
    @objc func toFile() {
        toFilesClick = true
        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        documentPicker.delegate = self
        self.present(documentPicker, animated: true, completion: nil)
    }
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
//        guard let url = urls.first else { return }
//        let info = LexarDiskInfo()
//        info.path = url as URL
////        info.type = .directory
//        do {
//            let resourceValues = try url.resourceValues(forKeys: [.keysOfUnsetValuesKey,
//                                                                  .nameKey,
//                                                                  .localizedNameKey,
//                                                                  .isRegularFileKey,
//                                                                  .isDirectoryKey,
//                                                                  .isSymbolicLinkKey,
//                                                                  .isVolumeKey,
//                                                                  .isPackageKey,
//                                                                  .isApplicationKey,
//                                                                  .isSystemImmutableKey,
//                                                                  .isUserImmutableKey,
//                                                                  .isHiddenKey,
//                                                                  .hasHiddenExtensionKey,
//                                                                  .creationDateKey,
//                                                                  .contentAccessDateKey,
//                                                                  .contentModificationDateKey,
//                                                                  .attributeModificationDateKey,
//                                                                  .linkCountKey,
//                                                                  .parentDirectoryURLKey,
//                                                                  .volumeURLKey,
//                                                                  .typeIdentifierKey,
//                                                                  .contentTypeKey,
//                                                                  .localizedTypeDescriptionKey,
//                                                                  .labelNumberKey,
//                                                                  .labelColorKey,
//                                                                  .localizedLabelKey,
//                                                                  .effectiveIconKey,
//                                                                  .customIconKey,
//                                                                  .fileResourceIdentifierKey,
//                                                                  .volumeIdentifierKey,
//                                                                  .preferredIOBlockSizeKey,
//                                                                  .isReadableKey,
//                                                                  .isWritableKey,
//                                                                  .isExecutableKey,
//                                                                  .fileSecurityKey,
//                                                                  .isExcludedFromBackupKey,
//                                                                  .pathKey,
//                                                                  .canonicalPathKey,
//                                                                  .isMountTriggerKey,
//                                                                  .generationIdentifierKey,
//                                                                  .documentIdentifierKey,
//                                                                  .addedToDirectoryDateKey,
//                                                                  .fileResourceTypeKey,
//                                                                  .fileIdentifierKey,
//                                                                  .fileContentIdentifierKey,
//                                                                  .mayShareFileContentKey,
//                                                                  .mayHaveExtendedAttributesKey,.isPurgeableKey,.isSparseKey,
//                                                                  .fileSizeKey,
//                                                                  .fileAllocatedSizeKey,
//                                                                  .totalFileSizeKey,
//                                                                  .totalFileAllocatedSizeKey,
//                                                                  .isAliasFileKey,
//                                                                  .fileProtectionKey,
//                                                                  .directoryEntryCountKey,
//                                                                  .volumeLocalizedFormatDescriptionKey,
//                                                                  .volumeTotalCapacityKey,
//                                                                  .volumeAvailableCapacityKey,
//                                                                  .volumeResourceCountKey,
//                                                                  .volumeSupportsPersistentIDsKey,
//                                                                  .volumeSupportsSymbolicLinksKey,
//                                                                  .volumeSupportsHardLinksKey,
//                                                                  .volumeSupportsJournalingKey,
//                                                                  .volumeIsJournalingKey,
//                                                                  .volumeSupportsSparseFilesKey,
//                                                                  .volumeSupportsZeroRunsKey,
//                                                                  .volumeSupportsCaseSensitiveNamesKey,
//                                                                  .volumeSupportsCasePreservedNamesKey,
//                                                                  .volumeSupportsRootDirectoryDatesKey,
//                                                                  .volumeSupportsVolumeSizesKey,
//                                                                  .volumeSupportsRenamingKey,
//                                                                  .volumeSupportsAdvisoryFileLockingKey,
//                                                                  .volumeSupportsExtendedSecurityKey,
//                                                                  .volumeIsBrowsableKey,
//                                                                  .volumeMaximumFileSizeKey,
//                                                                  .volumeIsEjectableKey,
//                                                                  .volumeIsRemovableKey,
//                                                                  .volumeIsInternalKey,
//                                                                  .volumeIsAutomountedKey,
//                                                                  .volumeIsLocalKey,
//                                                                  .volumeIsReadOnlyKey,
//                                                                  .volumeCreationDateKey,
//                                                                  .volumeURLForRemountingKey,
//                                                                  .volumeUUIDStringKey,
//                                                                  .volumeNameKey,
//                                                                  .volumeLocalizedNameKey,
//                                                                  .volumeIsEncryptedKey,
//                                                                  .volumeIsRootFileSystemKey,
//                                                                  .volumeSupportsCompressionKey,
//                                                                  .volumeSupportsFileCloningKey,
//                                                                  .volumeSupportsSwapRenamingKey,
//                                                                  .volumeSupportsExclusiveRenamingKey,
//                                                                  .volumeSupportsImmutableFilesKey,
//                                                                  .volumeSupportsAccessPermissionsKey,
//                                                                  .volumeSupportsFileProtectionKey,
//                                                                  .volumeAvailableCapacityForImportantUsageKey,
//                                                                  .volumeAvailableCapacityForOpportunisticUsageKey,
//                                                                  .volumeTypeNameKey,
//                                                                  .volumeSubtypeKey,
//                                                                  .volumeMountFromLocationKey,
//                                                                  .isUbiquitousItemKey,
//                                                                  .ubiquitousItemHasUnresolvedConflictsKey,
//                                                                  .ubiquitousItemIsDownloadingKey,
//                                                                  .ubiquitousItemIsUploadedKey,
//                                                                  .ubiquitousItemIsUploadingKey,
//                                                                  .ubiquitousItemDownloadingStatusKey,
//                                                                  .ubiquitousItemDownloadingErrorKey,
//                                                                  .ubiquitousItemUploadingErrorKey,
//                                                                  .ubiquitousItemDownloadRequestedKey,.ubiquitousItemContainerDisplayNameKey,
//                                                                  .ubiquitousItemIsExcludedFromSyncKey,
//                                                                  .ubiquitousItemIsSharedKey,
//                                                                  .ubiquitousSharedItemCurrentUserRoleKey,
//                                                                  .ubiquitousSharedItemCurrentUserPermissionsKey,
//                                                                  .ubiquitousSharedItemOwnerNameComponentsKey,
//                                                                  .ubiquitousSharedItemMostRecentEditorNameComponentsKey]
//)
//            if let volumeName = resourceValues.localizedName {
//                info.name = volumeName
//            }
//            if let volumeTypeName = resourceValues.volumeTypeName {
//                info.format = volumeTypeName
//            }
//            if let totalCapacity = resourceValues.volumeTotalCapacity {
//                info.totalCapacity = String(totalCapacity)
//            }
//            if let availableCapacity = resourceValues.volumeAvailableCapacity {
//                info.availableCapacity = String(availableCapacity)
//            }
            
            
//        } catch {
//            print("获取资源值出错: \(error)")
//            
//        }
        
//        items.append(info)
        
        tableView.reloadData()
    }
    
}

extension LexarHomeViewController: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell = tableView.dequeueReusableCell(withIdentifier: Misc.cellIdentifier) as! LexarDiskListCell
        if cell == nil {
            cell = LexarDiskListCell(style: .default, reuseIdentifier: Misc.cellIdentifier)
        }
        
        let item = items[indexPath.row]
        cell.setFilesInfo(info: item)
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard indexPath.row < items.count else { return }
        tableView.deselectRow(at: indexPath, animated: true)
//        let item = items[indexPath.row]
        let item_f = items[0]
        let item_t = items[1]
        
        
        
        let des = /*sandboxDirectoryURL.absoluteString*/item_t.path.absoluteString + "backFiles" // 注意/
        let desUrl = URL(string: des)
        
        setDesUrl = desUrl
        
        print("permision ===== ", item_f.path.startAccessingSecurityScopedResource(), item_t.path.startAccessingSecurityScopedResource())
        
        ttttime = Date().timeIntervalSince1970
        
        if item_f.path.startAccessingSecurityScopedResource() && item_t.path.startAccessingSecurityScopedResource() {
            totalSize = folderSize(at: item_f.path)
            
            ttttime = Date().timeIntervalSince1970
            self.log_label.text = String(format: "%lf", ttttime)
            print("---time--- start time : ", Date().timeIntervalSince1970)
            time_label.text = "\(Date().timeIntervalSince1970)"
            let customQueue = DispatchQueue(label: "com.lexar.copyQueue")
            customQueue.async { [self] in
//                copyDirectoryIOStream(at: item_f.path, to: desUrl!)
            }
            
            
            
            
            
            
//            copyDictionaryOSFileManager(at: item_f.path, to: desUrl!)
            
            
            
//            self.log_label.text = String(format: "%lf", Date().timeIntervalSince1970 - ttttime)
        }
        
        
    }
    
    func copyDictionaryOSFileManager(at sourceURL: URL, to destinationURL: URL) {
        do {
            // 创建目标文件夹
            try FileManager.default.createDirectory(at: destinationURL, withIntermediateDirectories: true, attributes: nil)
            
            // 获取源文件夹中的所有内容
            let contents = try FileManager.default.contentsOfDirectory(at: sourceURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            print("contents count : \(contents.count)")
            for item in contents {
                print("contents item: \(item.absoluteString)")
                
//                if let sha256 = LexarFileHash().FileHashValue(fileUrl: item) {
//                    print("fileName:\(item.lastPathComponent) SHA256 hash: \(sha256)")
//                } else {
//                    print("Failed to calculate SHA256 hash")
//                }
                
                
                let destinationItemURL = destinationURL.appendingPathComponent(item.lastPathComponent)
                
                // 检查项目是文件还是文件夹
                var isDirectory: ObjCBool = false
                FileManager.default.fileExists(atPath: item.path, isDirectory: &isDirectory)
                print(message: "--time---start --- \(Date().timeIntervalSince1970)")
                if isDirectory.boolValue {
                    // 如果是文件夹，递归复制
                    copyDictionaryOSFileManager(at: item, to: destinationItemURL)
                } else {
                    // 如果是文件，复制
                    LexarOSFileManager.default().copyItem(at: item, to: destinationItemURL) { [self] progress in
                        DispatchQueue.main.async { [self] in
                            print("file: \(item.lastPathComponent) progress:\(progress.fractionCompleted)")
                            log_label.text = "file: \(item.lastPathComponent) progress:\(progress.fractionCompleted)"
                            progress_label.text = "total : \(LexarOSFileManager.default().totalProgressValue)"
                            var string = ""
                            let uf = progress.userInfo
                            if let tm = uf[ProgressUserInfoKey(rawValue: "secondsRemaining")] {
                                print(message: "tm = \(tm)")
                                string += "\n\(tm)"
                            }
                            if let averageTransferRate = uf[ProgressUserInfoKey(rawValue: "averageTransferRate")] {
                                print(message: "averageTransferRate = \(averageTransferRate)")
                                string += "\n averageTransferRate :\(averageTransferRate)"
                            }
                            if let  overallTransferRate = uf[ProgressUserInfoKey(rawValue: "overallTransferRate")] {
                                print(message: "overallTransferRate = \(overallTransferRate)")
                                string += "\n overallTransferRate :\(overallTransferRate)"
                            }
                            if let  previousTransferRate = uf[ProgressUserInfoKey(rawValue: "previousTransferRate")] {
                                print(message: "previousTransferRate = \(previousTransferRate)")
                                string += "\n previousTransferRate :\(previousTransferRate)"
                            }
                            time_label.text = string
                        }
                    } completionHandler: { [self] operation, err in
                        DispatchQueue.main.async { [self] in
                            print(message: "--time---end --- \(Date().timeIntervalSince1970)")
                            log_label.text = String(format: "%d", operation.writeState.rawValue)
                        }
                    }
                }
                
            }
        } catch {
            print("Error occurred while copying directory: \(error.localizedDescription)")
        }
        LexarOSFileManager.default().currentOperationsFinishedBlock = {
            self.log_label.text = "All files copied success";
        }

    }
    
    //
    
    //
    
    func copyDirectoryIOStream(at sourceURL: URL, to destinationURL: URL) {
        do {
            // 创建目标文件夹
            try FileManager.default.createDirectory(at: destinationURL, withIntermediateDirectories: true, attributes: nil)
            
            // 获取源文件夹中的所有内容
            let contents = try FileManager.default.contentsOfDirectory(at: sourceURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            print("contents count : \(contents.count)")
            for item in contents {
                print("contents item: \(item.absoluteString)")
                let destinationItemURL = destinationURL.appendingPathComponent(item.lastPathComponent)
                
                // 检查项目是文件还是文件夹
                var isDirectory: ObjCBool = false
                FileManager.default.fileExists(atPath: item.path, isDirectory: &isDirectory)
                
                if isDirectory.boolValue {
                    // 如果是文件夹，递归复制
                    copyDirectoryIOStream(at: item, to: destinationItemURL)
                } else {
                    // 如果是文件，使用流进行复制
                    copyFile(at: item, to: destinationItemURL)
                }
            }
        } catch {
            print("Error occurred while copying directory: \(error.localizedDescription)")
        }
    }

    func copyFile(at sourceURL: URL, to destinationURL: URL) {
        let bufferSize = 1024 * 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        guard let inputStream = InputStream(url: sourceURL),
              let outputStream = OutputStream(url: destinationURL, append: false) else {
            print("Unable to create input or output stream")
            return
        }

        inputStream.open()
        outputStream.open()

        while inputStream.hasBytesAvailable {
            let bytesRead = inputStream.read(&buffer, maxLength: bufferSize)
            if bytesRead > 0 {
                outputStream.write(buffer, maxLength: bytesRead)
//                print("bytesRead = \(bytesRead)")
            } else if bytesRead <= 0 {
                print("Error occurred while reading: \(inputStream.streamError?.localizedDescription ?? "Unknown error")")
            }
            
            completeBufferSize += bytesRead
            
            let percent = Double(completeBufferSize) / Double(totalSize)
            
            print(message: "----percent--\(percent)--\(completeBufferSize) \(totalSize)  \(sourceURL.lastPathComponent)")
            let tm = Date().timeIntervalSince1970 - lastTimeInterval
            lastTimeInterval = Date().timeIntervalSince1970
            
            DispatchQueue.main.async {[self] in
                log_label.text = " percent \(percent) \n time \(tm) \n speed = \(Double(bytesRead)/Double(tm)) \n curTime \(Date().timeIntervalSince1970)"
           }
        }

        inputStream.close()
        outputStream.close()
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
    
    func getProgress() {
        do {
//            let attributes = try fileManager.attributesOfItem(atPath: setDesUrl!.absoluteString)
//            finishSize = attributes[.size] as! Int
//            progress_label.text = "Progress : \(finishSize)/\(totalSize)"
//            print("File size: \(finishSize)")
        } catch {
            print("Error getting attributes of file: \(error)")
        }
        
            
        DispatchQueue.global().asyncAfter(deadline: .now() + 1) { [self] in
            getProgress()
        }
    }
    
}
