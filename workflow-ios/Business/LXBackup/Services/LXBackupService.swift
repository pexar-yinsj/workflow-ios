//
//  LXBackupService.swift
//  workflow-ios
//
//  Created by Nilson on 2024/12/13.
//

class LXBackupService {
    // 备份完成后调用（包括备份成功、备份失败）
    open class func backupFinishWithModel(_ backupModel: transferFinishModel) {
        pushLocalNotificationsWithBackupStatus(backupModel)
    }
    
    // 备份完成后触发本地通知
    private class func pushLocalNotificationsWithBackupStatus (_ backupModel: transferFinishModel) {
        let model = LXLocalNotificationModel()
        model.notBody = ""
        if (backupModel.finishStatus == true) && (backupModel.finish_error_reason != .error_nofile) {
            model.notBody = NSLocalizedString("app_filemanager_offload_success_tip", comment: "")
        } else {
            model.notBody = NSLocalizedString("app_filemanager_offload_fail_tip", comment: "")
        }
        
        model.notTitle = "Lexar"
        model.scheduleTimeInterval = 0.5
        model.isRepeat = false
        LXLocalNotificationService.scheduleLocalNotificationWithModel(model)
    }
}
