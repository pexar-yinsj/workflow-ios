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
    
    static let k_backup_rules = "backup_rules"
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
}

// User local privious
public struct Module_user_local_keys {
    static let module_id = "Module_user_local"
    
    static let k_file_integrity_check = "file_integrity_check"
    static let k_quick_backup_guide = "quick_backup_guide"
    static let k_enough_power = "quick_backup_enough_power"
}
