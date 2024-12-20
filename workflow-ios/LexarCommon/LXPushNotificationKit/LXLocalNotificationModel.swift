//
//  LXLocalNotificationModel.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/12.
//

class LXLocalNotificationModel : NSObject {
    // 通知标题
    public var notTitle : String = ""
    // 通知消息内容
    public var notBody: String = ""
    // 通知的声音，默认为 default
    public var notSound: UNNotificationSound = UNNotificationSound.default
    // 触发时机，默认1秒后触发
    public var scheduleTimeInterval: Double = 1.0
    // 是否重复触发
    public var isRepeat:  Bool = false
}
