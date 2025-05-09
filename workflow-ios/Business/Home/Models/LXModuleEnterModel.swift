//
//  LXModuleEnterModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/9.
//

enum LXModuleId: String {
    case k_albumBackup = "k_albumBackup"
    case k_quickBackup = "k_quickBackup"
    case k_nfc = "k_nfc"
}

struct LXModuleEnterModel {
    var moduleId: LXModuleId = LXModuleId(rawValue: "") ?? .k_albumBackup
    var icon: String = ""
    var title: String = ""
    var descriptionStr: String = ""
    var onTappedFunc: (() -> Void)? = nil
}
