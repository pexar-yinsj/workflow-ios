//
//  LXAlbumBackupSetManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/2/6.
//

class LXAlbumBackupSetManager {
    static let shared = LXAlbumBackupSetManager()
    private var selecteSsdDiskInfo: LexarDiskInfo?   // 选取的外接盘信息
    private var selectedAlbums: [Album]?         // 用户选择的备份的相册
    private var isSupportAutoBackup: Bool?    // 选择是否支持自动备份
    private var selectedBackupFileType: FilterRuleType? // 用户选择的备份的文件类型
    
    // MARK: - Public Methods
    /// 设置选择的外接盘信息
    public func setSelecteSsdDiskInfo (selecteSsdDiskInfo: LexarDiskInfo?) {
        guard let diskInfo = selecteSsdDiskInfo else { return }
        self.selecteSsdDiskInfo = diskInfo
    }
//    
//    /// 设置选择的相册
//    public func setSelectedAlbums (selectedAlbums: [Album]?) {
//        guard let albums = selectedAlbums else { return }
//        self.selectedAlbums = albums
//    }
//    
//    /// 设置是否支持自动备份
//    public func setAutoBackupStatus (isSupportAutoBackup: Bool?) {
//        guard let isSupportAutoBackup = isSupportAutoBackup else { return }
//        self.isSupportAutoBackup = isSupportAutoBackup
//    }
//    
//    /// 设置用户选择的备份的文件类型，默认同时支持视频和照片
//    public func setSelectedBackupFileType (fileType: FilterRuleType?) {
//        guard let fileType = fileType else { return }
//        self.selectedBackupFileType = fileType
//    }
//    
//    /// 获取用户选择的外接盘信息
//    public func getAlbumBackupSelecteSsdDiskInfo () -> LexarDiskInfo? {
//        guard let ssdDiskInfo = selecteSsdDiskInfo else {
//            return nil
//        }
//        return ssdDiskInfo
//    }
//    
//    /// 获取相册备份的主文件夹名称
//    func getAlbumBackupMainFolderName()-> String? {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        return kv.string(forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
//    }
//        
//    /// 获取用户选择的备份相册
//    public func getUserSelectedAlbumBackupAlbums() -> [Album]? {
//        guard let selectedBackupAlbums = selectedAlbums else {
//            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
//            let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
//            guard let data = mmkv.data(forKey: Module_FilesManager_keys.k_photos_backup_albums) else {
//                return nil
//            }
//            do {
//                let albums = try JSONDecoder().decode([Album].self, from: data)
//                return albums
//            } catch {
//                print("Failed to decode albums: \(error)")
//                return nil
//            }
//        }
//        return selectedBackupAlbums
//    }
//    
//    /// 获取自动备份开关状态
//    public func isSupportAlbumAutoBackup()-> Bool {
//        guard let isAutoBackup = isSupportAutoBackup else {
//            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
//            let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//            return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
//        }
//        return isAutoBackup
//    }
//    
//    /// 获取相册备份文件类型（视频和照片/照片/视频）
//    public func getAlbumBackupFileType () -> FilterRuleType {
//        guard let backupFileType = selectedBackupFileType else {
//            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
//            let mmkv = LexarMMKVManager().MMKV_Module_Files()
//            let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules, defaultValue: FilterRuleType.rule_photo_video.rawValue)
//            return FilterRuleType(rawValue: rule) ?? FilterRuleType.rule_photo_video
//        }
//        return backupFileType
//    }
//    
//    // MARK: - Private Methods
//    private init() {}
//    
//    /// 将选中的外接盘信息存储到本地
//    private func saveSelectedSsdDiskInfoToLocal () {
//        guard let url = self.selecteSsdDiskInfo?.path else { return }
//        if url.startAccessingSecurityScopedResource() {
//            defer { url.stopAccessingSecurityScopedResource() }
//            do {
//                if let diskInfo = loadDiskSize(url: url) {
//                    
//                    let backupDiskURL = diskInfo.findRootDirectory()
//                    let backupRootURL = LXPhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
//                    let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
//                    
//                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                    mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
//                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
//                    
//                    let rootBackupFolderName = LXPhotoBackupManager.shared.generateBackupFolderName()
//                    mmkv.set(rootBackupFolderName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
//                    selecteSsdDiskInfo = nil // 将内存中的值置空
//                }
//            } catch {
//                print("Error loading disk info: \(error)")
//            }
//        }
//    }
//    
//    /// 存储用户选择备份的相册到本地
//    private func saveSelectedAlbumsToLocal (_ albums: [Album]) {
//        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
//        do {
//            let data = try JSONEncoder().encode(albums)
//            mmkv.set(data, forKey: Module_FilesManager_keys.k_photos_backup_albums)
//            selectedAlbums = nil // 将内存中的值置空
//        } catch {
//            print("Failed to encode albums: \(error)")
//        }
//    }
//    
//    /// 将用户设置的自动备份开关状态存储到本地
//    private func saveAlbumAutoBackupStatusToLocal (_ isAutoBackup: Bool) {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        kv.set(isAutoBackup, forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup)
//        isSupportAutoBackup = nil // 将内存中的值置空
//    }
//    
//    /// 将用户设置的相册备份文件类型存储到本地
//    private func saveAlbumBackupFileTypeToLocal (_ fileType: FilterRuleType) {
//        let mmkv = LexarMMKVManager().MMKV_Module_Files()
//        let backupFileType = FilterRuleType(rawValue: fileType.rawValue) ?? FilterRuleType.rule_photo_video
//        mmkv.set(backupFileType.rawValue, forKey: Module_FilesManager_keys.k_photos_backup_rules)
//        selectedBackupFileType = nil // 将内存中的值置空
//    }
}
