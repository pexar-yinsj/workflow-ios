//
//  LXAlbumBackupSetManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/2/6.
//

class LXAlbumBackupSetManager {
    static let shared = LXAlbumBackupSetManager()
    private var selecteSsdDiskInfo: LXDiskInfo?   // 选取的外接盘信息
    private var selectedAlbums: [Album]?         // 用户选择的备份的相册
    private var isSupportAutoBackup: Bool?    // 选择是否支持自动备份
    private var selectedBackupFileType: FilterRuleType? // 用户选择的备份的文件类型
    private var isSupportFormatConversion: Bool?    // 选择打开格式转化开关
    
    // MARK: - Public Methods
    /// 设置选择的外接盘信息
    public func setSelecteSsdDiskInfo (selecteSsdDiskInfo: LXDiskInfo?) {
        guard let diskInfo = selecteSsdDiskInfo else { return }
        self.clearAlbumBackupLocalSet()
        self.selecteSsdDiskInfo = diskInfo
    }
    
    /// 设置选择的相册
    public func setSelectedAlbums (selectedAlbums: [Album]?) {
        guard let albums = selectedAlbums else { return }
        self.selectedAlbums = albums
    }
    
    /// 设置是否支持自动备份
    public func setAutoBackupStatus (isSupportAutoBackup: Bool?) {
        guard let isSupportAutoBackup = isSupportAutoBackup else {
            return
        }
        self.isSupportAutoBackup = isSupportAutoBackup
    }
    
    /// 设置用户选择的备份的文件类型，默认同时支持视频和照片
    public func setSelectedBackupFileType (fileType: FilterRuleType?) {
        guard let fileType = fileType else { return }
        self.selectedBackupFileType = fileType
    }
    
    /// 设置是否打开格式转化
    public func setFormatConversionSwitch (isSupportFormatConversion: Bool?) {
        guard let isSupportFormatConversion = isSupportFormatConversion else {
            return
        }
        self.isSupportFormatConversion = isSupportFormatConversion
    }
    
    /// 判断是否已经完成外接盘初始化
    func isAlbumBackupSetupFinished() -> Bool {
        let kv = LXMMKVManager.shared.MMKV_Module_Files()
        let backupDiskName = kv.string(forKey: Module_FilesManager_keys.k_album_backup_disk_name)
        return !(backupDiskName == nil)
    }
    
    /// 获取外接盘 BookmarkData
    public func getAlbumBackupDriveBookmarkData () -> Data? {
        guard let url = self.selecteSsdDiskInfo?.path else {
            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
            let kv = LXMMKVManager.shared.MMKV_Module_Files()
            return kv.data(forKey: Module_FilesManager_keys.k_album_backup_disk_book_mark_data)
        }
        if url.startAccessingSecurityScopedResource() {
            defer { url.stopAccessingSecurityScopedResource() }
            do {
                let backupDiskURL = self.selecteSsdDiskInfo!.findRootDirectory()
                let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                return backupDiskBookmarkData
            } catch {
                return nil
            }
        } else {
            return nil
        }
    }
    
    /// 获取备份外接盘名称
    public func getAlbumBackupDriveName() -> String? {
        guard let diskName = self.selecteSsdDiskInfo?.diskName else {
            let kv = LXMMKVManager.shared.MMKV_Module_Files()
            return kv.string(forKey: Module_FilesManager_keys.k_album_backup_disk_name)
        }
        return diskName
    }
        
    /// 获取用户选择的备份相册
    public func getUserSelectedAlbumBackupAlbums() -> [Album]? {
        guard let selectedBackupAlbums = selectedAlbums else {
            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
            let mmkv = LXMMKVManager.shared.MMKV_Module_Files()
            guard let data = mmkv.data(forKey: Module_FilesManager_keys.k_album_backup_albums) else {
                return nil
            }
            do {
                let albums = try JSONDecoder().decode([Album].self, from: data)
                return albums
            } catch {
                print("Failed to decode albums: \(error)")
                return nil
            }
        }
        return selectedBackupAlbums
    }
    
    /// 获取自动备份开关状态
    public func isSupportAlbumAutoBackup() -> Bool {
        guard let isAutoBackup = isSupportAutoBackup else {
            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
            let kv = LXMMKVManager.shared.MMKV_Module_Files()
            let autoBackup = kv.bool(forKey: Module_FilesManager_keys.k_album_backup_rules_autobackup, defaultValue: true)
            return autoBackup
        }
        return isAutoBackup
    }
    
    /// 获取相册备份文件类型（视频和照片/照片/视频）
    public func getAlbumBackupFileType () -> FilterRuleType {
        if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() {
            return FilterRuleType.rule_photo_video
        }
        guard let backupFileType = selectedBackupFileType else {
            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
            let mmkv = LXMMKVManager().MMKV_Module_Files()
            let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_album_backup_rules, defaultValue: FilterRuleType.rule_photo_video.rawValue)
            return FilterRuleType(rawValue: rule) ?? FilterRuleType.rule_photo_video
        }
        return backupFileType
    }
    
    /// 获取格式转化开关状态
    public func isFormatConversionOpen() -> Bool {
        guard let isOpen = isSupportFormatConversion else {
            // 优先取内存中存的值，如果没有才取 MMKV 中存储的值
            let kv = LXMMKVManager.shared.MMKV_Module_Files()
            let isConversionOpen = kv.bool(forKey: Module_FilesManager_keys.k_album_backup_rules_formatConversion, defaultValue: true)
            return isConversionOpen
        }
        return isOpen
    }
    
    /// 设置完备份规则后，将规则存到本地
    public func saveAlbumBackupSetToLocal () {
        saveSelectedSsdDiskInfoToLocal()
        saveSelectedAlbumsToLocal()
        saveAlbumAutoBackupStatusToLocal()
        saveAlbumBackupFileTypeToLocal()
        saveFormatConversionBackupStatusToLocal()
    }
    
    /// 清除本地存储的备份规则
    private func clearAlbumBackupLocalSet () {
        let mmkv = LXMMKVManager().MMKV_Module_Files()
        mmkv.removeValues(forKeys: [Module_FilesManager_keys.k_album_backup_disk_book_mark_data,
                                    Module_FilesManager_keys.k_album_backup_disk_root_url,
                                    Module_FilesManager_keys.k_album_backup_disk_name,
                                    Module_FilesManager_keys.k_album_backup_albums,
                                    Module_FilesManager_keys.k_album_backup_rules_autobackup,
                                    Module_FilesManager_keys.k_album_backup_rules,
                                    Module_FilesManager_keys.k_album_backup_rules_formatConversion])
        
        selecteSsdDiskInfo = nil
        selectedAlbums = nil
        isSupportAutoBackup = nil
        selectedBackupFileType = nil
        isSupportFormatConversion = nil
    }
    
    // MARK: - Private Methods
    private init() {}
    
    /// 将选中的外接盘信息存储到本地
    private func saveSelectedSsdDiskInfoToLocal () {
        guard let url = self.selecteSsdDiskInfo?.path else { return }
        if url.startAccessingSecurityScopedResource() {
            defer { url.stopAccessingSecurityScopedResource() }
            do {
                let backupDiskRootURL = self.selecteSsdDiskInfo!.findRootDirectory()
                let backupDiskBookmarkData = try backupDiskRootURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                let mmkv = LXMMKVManager().MMKV_Module_Files()
                mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_album_backup_disk_book_mark_data)
                mmkv.set(backupDiskRootURL.absoluteString, forKey: Module_FilesManager_keys.k_album_backup_disk_root_url)
                mmkv.set(self.selecteSsdDiskInfo!.diskName, forKey: Module_FilesManager_keys.k_album_backup_disk_name)
                selecteSsdDiskInfo = nil // 将内存中的值置空
            } catch {
                print("Error loading disk info: \(error)")
            }
        }
    }
    
    /// 存储用户选择备份的相册到本地
    private func saveSelectedAlbumsToLocal () {
        guard let albums = self.selectedAlbums else { return }
        let mmkv = LXMMKVManager.shared.MMKV_Module_Files()
        do {
            let data = try JSONEncoder().encode(albums)
            mmkv.set(data, forKey: Module_FilesManager_keys.k_album_backup_albums)
            selectedAlbums = nil // 将内存中的值置空
        } catch {
            print("Failed to encode albums: \(error)")
        }
    }
    
    /// 将用户设置的自动备份开关状态存储到本地
    private func saveAlbumAutoBackupStatusToLocal () {
        guard let isAutoBackup = self.isSupportAutoBackup else {
            return
        }
        let kv = LXMMKVManager.shared.MMKV_Module_Files()
        kv.set(isAutoBackup, forKey: Module_FilesManager_keys.k_album_backup_rules_autobackup)
        self.isSupportAutoBackup = nil // 将内存中的值置空
    }
    
    /// 将用户设置的格式转化开关状态存储到本地
    private func saveFormatConversionBackupStatusToLocal () {
        guard let isOpen = self.isSupportFormatConversion else {
            return
        }
        let kv = LXMMKVManager.shared.MMKV_Module_Files()
        kv.set(isOpen, forKey: Module_FilesManager_keys.k_album_backup_rules_formatConversion)
        self.isSupportFormatConversion = nil // 将内存中的值置空
    }
    
    /// 将用户设置的相册备份文件类型存储到本地
    private func saveAlbumBackupFileTypeToLocal () {
        guard let fileType = self.selectedBackupFileType else { return }
        let mmkv = LXMMKVManager().MMKV_Module_Files()
        let backupFileType = FilterRuleType(rawValue: fileType.rawValue) ?? FilterRuleType.rule_photo_video
        mmkv.set(backupFileType.rawValue, forKey: Module_FilesManager_keys.k_album_backup_rules)
        selectedBackupFileType = nil // 将内存中的值置空
    }
    
    // [缓存app 保存相册的identifer,用来做过备份] Save a single album's localIdentifier to MMKV
    func saveCachedPhoneAlbumLocalIdentifier(albumLocalIdentifier: String) {
        let mmkv = LXMMKVManager.shared.MMKV_Module_Files()
        mmkv.set(albumLocalIdentifier, forKey: Module_FilesManager_keys.k_album_saved_localIdentifier)
    }
    
    //  [缓存app 保存相册的identifer,用来做过备份]  Retrieve the cached album's localIdentifier from MMKV
    func getCachedPhoneAlbumLocalIdentifier() -> String? {
        let mmkv = LXMMKVManager.shared.MMKV_Module_Files()
        return mmkv.string(forKey:Module_FilesManager_keys.k_album_saved_localIdentifier)
    }
}
