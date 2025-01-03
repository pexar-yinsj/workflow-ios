//
//  LexarMMKVModuleKeys.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/25.
//

import Foundation

// FilesManager Module & Keys
public struct Module_FilesManager_keys {
    static let module_id = "Module_FilesManager"
    
    static let k_last_selectDisks_SRC_URL = "selectDisks_SRC_URL"
    
    static let k_last_selectDisks_DES_URL = "selectDisks_DES_URL"
    
    static let k_photos_backup_disk_url = "photos_backup_disk_url"  // 记录备份磁盘的根目录，只包含到磁盘名，用于检测磁盘是否插上或者拔出
    static let k_photos_backup_root_url = "photos_backup_root_url"  // 记录备份磁的根目录，包含备份到目录 如
    static let k_photos_backup_disk_name = "photos_backup_disk_name"
    static let k_photos_backup_disk_id = "photos_backup_disk_id" //当前磁盘Id
    
    static let k_photos_backup_main_folder_name = "photos backup main folder name"
    
    static let k_photos_backup_albums = "photos_backup_albums"
    static let k_photos_backup_rules_autobackup = "photos_backup_rules_autobackup"
    static let k_photos_backup_rules = "photos_backup_rules"
    static let k_photos_backup_setFinish = "photos_backup_setFinish"
    
    // 备份的时候使用
//    static let k_photos_backup_filter_view = "photos_backup_filter_view"
//    static let k_photos_backup_filter_type = "photos_backup_filter_type"
    
    // 过滤的时候使用
    static let k_photos_backup_filter_view_drive = "photos_backup_filter_view_drive"
    static let k_photos_backup_filter_type_drive = "photos_backup_filter_type_drive"
    static let k_photos_backup_filter_view_phone = "photos_backup_filter_view_phone"
    static let k_photos_backup_filter_type_phone = "photos_backup_filter_type_phone"
    
    
    static let k_photos_all_system_assets = "photos_all_system_assets"
    
    
}

// UserCenter Module & Keys
public struct Module_UserCenter_keys {
    static let module_id = "Module_UserCenter"
    
    static let k_userModelInfo = "userModelInfo"
    
    
}

// LoginStatus Module & Keys
public struct Module_LoginStatus_keys {
    static let module_id = "Module_LoginStatus"
    
    static let k_loginStatus = "loginSuccess"
}

// AppStatus Module & Keys
public struct Module_AppStatus_keys {
    static let module_id = "Module_AppStatus"
    
    static let k_appVersion = "appVersion"
}

// useTerm & pricacy
public struct Module_private_keys {
    static let module_id = "Module_private"
    
    static let k_acceptStatus = "acceptStatus"
    static let k_notificationPopupShowStatus = "k_notificationPopupShowStatus"
    static let k_notificationAcceptStatus = "k_notificationAcceptStatus"
    static let k_selectDriveGuideALertShowed = "k_selectDriveGuideALertShowed"
}

// User local privious
public struct Module_user_local_keys {
    static let module_id = "Module_user_local"
    
    static let k_file_integrity_check = "file_integrity_check"
    static let k_quick_backup_guide = "quick_backup_guide"
    static let k_enough_power = "quick_backup_enough_power"
}
