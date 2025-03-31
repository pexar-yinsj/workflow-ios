//
//  MacroDefines.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/3.
//

import UIKit
import Foundation

// 文件夹相关
// 获取沙盒Document路径
let kDocumentPath = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first
// 获取沙盒Cache路径
let kCachePath = NSSearchPathForDirectoriesInDomains(.cachesDirectory, .userDomainMask, true).first
// 获取沙盒temp路径
let kTempPath = NSTemporaryDirectory()
let HomeDirectory = NSHomeDirectory().fileURL
let DocumentDirectory = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)[0].fileURL
let CachesDirectory = NSSearchPathForDirectoriesInDomains(.cachesDirectory, .userDomainMask, true)[0].fileURL


// 颜色
func kRGBAColor(_ r: CGFloat,_ g: CGFloat,_ b: CGFloat,_ a: CGFloat) -> UIColor {
    return UIColor.init(red: r, green: g, blue: b, alpha: a)
}
func kRGBColor(_ r: CGFloat,_ g: CGFloat,_ b: CGFloat) -> UIColor {
    return UIColor.init(red: r, green: g, blue: b, alpha: 1.0)
}
func kHexColorA(_ HexString: String,_ a: CGFloat) ->UIColor {
    return UIColor.colorWith(hexString: HexString, alpha: a)
}
func kHexColor(_ HexString: String) ->UIColor {
    return UIColor.colorWith(hexString: HexString)
}
let kColor_nil = UIColor.clear
let kColor_000000 = kHexColor("000000")
let kColor_111111 = kHexColor("111111")
let kColor_222222 = kHexColor("222222")
let kColor_333333 = kHexColor("333333")
let kColor_444444 = kHexColor("444444")
let kColor_555555 = kHexColor("555555")
let kColor_666666 = kHexColor("666666")
let kColor_777777 = kHexColor("777777")
let kColor_888888 = kHexColor("888888")
let kColor_999999 = kHexColor("999999")
let kColor_aaaaaa = kHexColor("aaaaaa")
let kColor_bbbbbb = kHexColor("bbbbbb")
let kColor_cccccc = kHexColor("cccccc")
let kColor_dddddd = kHexColor("dddddd")
let kColor_eeeeee = kHexColor("eeeeee")
let kColor_ffffff = kHexColor("ffffff")
let kColor_ff0000 = kHexColor("ff0000")     // 大红
let kColor_00ff00 = kHexColor("00ff00")     // 大黄
let kColor_0000ff = kHexColor("0000ff")     // 大蓝
let kColor_f1f1f1 = kHexColor("f1f1f1")

// 字体 字号
func kFontSize(_ a: CGFloat) -> UIFont {
    return UIFont.systemFont(ofSize: a)
}
func kFontBoldSize(_ a: CGFloat) -> UIFont {
    return UIFont.boldSystemFont(ofSize: a)
}
func kFontForIPhone5or6Size(_ a: CGFloat, _ b: CGFloat) -> UIFont {
    return kUI_IPHONE5 ? kFontSize(a) : kFontSize(b)
}

func getStatusBarHeight() -> CGFloat {
    if let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
        return windowScene.statusBarManager?.statusBarFrame.height ?? 20.0
    }
    return 20.0
}

// 相关尺寸
// 获取屏幕大小
let kScreenSize = UIScreen.main.responds(to: #selector(getter: UIScreen.nativeBounds)) ? CGSize(width: UIScreen.main.nativeBounds.size.width / UIScreen.main.nativeScale, height: UIScreen.main.nativeBounds.size.height / UIScreen.main.nativeScale) : UIScreen.main.bounds.size
let kScreenWidth = kScreenSize.width
let kScreenHeight = kScreenSize.height
let kScreenBounds = UIScreen.main.bounds

// 获取状态栏、标题栏、导航栏高度
let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene

let kUIStatusBarHeight: CGFloat = windowScene?.statusBarManager?.statusBarFrame.height ?? 19.0
// UIApplication.shared.statusBarFrame.size.height

let kUINavigationBarHeight: CGFloat =  kUI_IPHONEX ? 88 : 44
let KUITabBarHeight: CGFloat = kUI_IPHONEX ? 83 : 49
// navigationBarHeight默认高度44 （iPhoneX 88）
// tabBarHeight默认高度49     （iPhoneX 83）


// APP版本号
let kAppVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"]


// 手机相关
// 当前系统版本号
let kVersion = (UIDevice.current.systemVersion as NSString).floatValue
// 检测用户系统版本号
let kiOS13 = (kVersion >= 13.0)
let kiOS12 = (kVersion >= 12.0 && kVersion < 13.0)
let kiOS11 = (kVersion >= 11.0 && kVersion < 12.0)
let kiOS10 = (kVersion >= 10.0 && kVersion < 11.0)
let kiOS9 = (kVersion >= 9.0 && kVersion < 10.0)
let kiOS8 = (kVersion >= 8.0 && kVersion < 9.0)
let kiOS12Later = (kVersion >= 12.0)
let kiOS11Later = (kVersion >= 11.0)
let kiOS10Later = (kVersion >= 10.0)
let kiOS9Later = (kVersion >= 9.0)
let kiOS8Later = (kVersion >= 8.0)

// 获取当前语言
let kAppCurrentLanguage = Locale.preferredLanguages[0]
// 判断是否为iPhone
let kDeviceIsiPhone = (UI_USER_INTERFACE_IDIOM() == .phone)
// 判断是否为iPad
let kDeviceIsiPad = (UI_USER_INTERFACE_IDIOM() == .pad)
// 判断 iPhone 的屏幕尺寸
let kSCREEN_MAX_LENGTH = max(kScreenWidth, kScreenHeight)
let kSCREEN_MIN_LENGTH = min(kScreenWidth, kScreenHeight)

// 适配 350 375 414       568 667 736
func kAutoLayoutWidth(_ width: CGFloat) -> CGFloat {
    return width * kScreenWidth / 375.0
}
func kAutoLayoutHeigth(_ height: CGFloat) -> CGFloat {
    return height * kScreenHeight / 667.0
}

// 机型判断
let kUI_IPHONE = (UIDevice.current.userInterfaceIdiom == .phone)
let kUI_IPHONE5 = (kUI_IPHONE && kSCREEN_MAX_LENGTH == 568.0)
let kUI_IPHONE6 = (kUI_IPHONE && kSCREEN_MAX_LENGTH == 667.0)
let kUI_IPHONEPLUS = (kUI_IPHONE && kSCREEN_MAX_LENGTH == 736.0)
let kUI_IPHONEX = (kUI_IPHONE && kSCREEN_MAX_LENGTH > 780.0)

/// 主线程执行
public func runOnMainThread(_ block: @escaping () -> Void) {
    if Thread.isMainThread {
        // 已经在主线程，直接执行代码
        block()
    } else {
        // 不在主线程，调度到主线程执行
        DispatchQueue.main.async {
            block()
        }
    }
}

/// 路径拼接
public func getLexarFileUrl(sourceUrl: String, item: String) -> String {
    var des = sourceUrl
    if des.hasSuffix("/") {
        des = sourceUrl + item
    } else {
        des = sourceUrl + "/" + item
    }
    return des
}

//public func folderSize(at url: URL) -> Int64 {
//    var totalSize: Int64 = 0
//    
//    do {
//        let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
//        while let fileURL = fileEnumerator?.nextObject() as? URL {
//            let size = try fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
//            totalSize += Int64(size)
//        }
//    } catch {
//        print("Error while trying to get folder size: \(error)")
//    }
//    
//    return totalSize
//}

public func calculateFolderSizeAsync(at url: URL, completion: @escaping (Int64) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async {
        var totalSize: Int64 = 0
        
        do {
            let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles])
            while let fileURL = fileEnumerator?.nextObject() as? URL {
                let size = try fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                totalSize += Int64(size)
            }
        } catch {
            print("Error while trying to get folder size: \(error)")
        }
        
        // Return the result back on the main thread
        DispatchQueue.main.async {
            completion(totalSize)
        }
    }
}


public func formatFileSize(bytes: String) -> String {
    var result = ""
    if let bytes = Int64(bytes) {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
//        if bytes >= byteFormatValue.format_GB { // 如果大于等于 1GB
//            formatter.allowedUnits = [.useGB]
//        } else if bytes >= byteFormatValue.format_MB { // 如果大于等于 1MB
//            formatter.allowedUnits = [.useMB]
//        } else if bytes >= byteFormatValue.format_KB {
//            formatter.allowedUnits = [.useKB]
//        } else { // 否则以字节为单位
//            formatter.allowedUnits = [.useBytes]
//        }
        result = formatter.string(fromByteCount: Int64(bytes))
    } else {
        result = ""
        print(message: "ERROR - LexarDiskInfo formatFileSize fail : \(bytes)")
    }
    return result
}

/// 是否使用单位
public func formatSecondsToString(seconds: Int64, useUnit: Bool) -> String{
    if seconds < 60 {
        // 小于60秒，直接显示秒
        return useUnit ?  String(format:"\(seconds) %@", "second".lx_localized()) : "0:\(seconds)"
    } else if seconds < 3600 {
        // 小于1小时，显示分钟和秒
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        if remainingSeconds == 0 {
            return useUnit ? String(format:"\(minutes) %@", "minute".lx_localized()) : "\(minutes):00"
        } else {
            return useUnit ? String(format:"\(minutes) %@ \(remainingSeconds) %@", "minute".lx_localized(), "second".lx_localized()) : "\(minutes):\(remainingSeconds)"
        }
    } else {
        // 大于等于1小时，显示小时和分钟或秒
        let hours = seconds / 3600
        let remainingSeconds = seconds % 3600
        if remainingSeconds == 0 {
            return useUnit ?  String(format:"\(hours) %@", "hour".lx_localized()) : "\(hours):00:00"
        } else if remainingSeconds < 60 {
            return useUnit ? String(format:"\(hours) %@ \(remainingSeconds) %@", "hour".lx_localized(), "second".lx_localized()) : "\(hours):00:\(remainingSeconds)"
        } else {
            let minutes = remainingSeconds / 60
            let remainingSecondsInHour = remainingSeconds % 60
            if remainingSecondsInHour == 0 {
                return useUnit ? String(format:"\(hours) %@ \(minutes) %@", "hour".lx_localized(), "minute".lx_localized()) : "\(hours):\(minutes):00"
            } else {
                return useUnit ? String(format:"\(hours) %@ \(minutes) %@ \(remainingSecondsInHour) %@", "hour".lx_localized(), "minute".lx_localized(), "second".lx_localized()) : "\(hours):\(minutes):\(remainingSecondsInHour)"
            }
        }
    }
}

/// Int 类型的数字转换为带逗号的字符串 - 12345 -> 12,345
public func formatNumberWithComma(_ number: Int64) -> String {
    let numberFormatter = NumberFormatter()
    numberFormatter.numberStyle = .decimal
    return numberFormatter.string(from: NSNumber(value: number)) ?? ""
}

// Helper method to format time in hh:mm:ss
// Helper method to format time in hh:mm:ss
public func formatTimelabelToString(seconds: Int64, useUnit: Bool) -> String {
    if seconds < 60 {
        // 小于60秒，直接显示秒，格式为 0:秒数
        return useUnit ? String(format:"\(seconds) %@", "second".lx_localized()) : String(format: "0:%02d", seconds)
    } else if seconds < 3600 {
        // 小于1小时，显示为 分钟:秒数
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return useUnit
            ? String(format:"\(minutes) %@ \(remainingSeconds) %@",  "minute".lx_localized() ,"second".lx_localized())
            : String(format: "%d:%02d", minutes, remainingSeconds)
    } else {
        // 大于等于1小时，显示为 小时:分钟:秒
        let hours = seconds / 3600
        let remainingSeconds = seconds % 3600
        let minutes = remainingSeconds / 60
        let finalSeconds = remainingSeconds % 60
        return useUnit
            ? String(format:"\(hours) %@ \(minutes) %@ \(remainingSeconds) %@", "hour".lx_localized() , "minute".lx_localized() ,"second".lx_localized())
            : String(format: "%d:%02d:%02d", hours, minutes, finalSeconds)
    }
}
/**
 字符串是否为空
 @param str NSString 类型 和 子类
 @return  BOOL类型 true or false
 */
func kStringIsEmpty(_ str: String!) -> Bool {
    if str.isEmpty {
        return true
    }
    if str == nil {
        return true
    }
    if str.count < 1 {
        return true
    }
    if str == "(null)" {
        return true
    }
    if str == "null" {
        return true
    }
    return false
}
// 字符串判空 如果为空返回@“”
func kStringNullToEmpty(_ str: String) -> String {
    let resutl = kStringIsEmpty(str) ? "" : str
    return resutl
}
func kStringNullToReplaceStr(_ str: String,_ replaceStr: String) -> String {
    let resutl = kStringIsEmpty(str) ? replaceStr : str
    return resutl
}

/**
 数组是否为空
 @param array NSArray 类型 和 子类
 @return BOOL类型 true or false
 */
func kArrayIsEmpty(_ array: [String]) -> Bool {
    let str: String! = array.joined(separator: "")
    if str == nil {
        return true
    }
    if str == "(null)" {
        return true
    }
    if array.count == 0 {
        return true
    }
    if array.isEmpty {
        return true
    }
    return false
}
/**
 字典是否为空
 @param dic NSDictionary 类型 和子类
 @return BOOL类型 true or false
 */
func kDictIsEmpty(_ dict: NSDictionary) -> Bool {
    let str: String! = "\(dict)"
    if str == nil {
        return true
    }
    if str == "(null)" {
        return true
    }
    if dict .isKind(of: NSNull.self) {
        return true
    }
    if dict.allKeys.count == 0 {
        return true
    }
    return false
}

// 开发的时候打印，但是发布的时候不打印,使用方法，输入print(message: "输入")
func print<T>(message: T, fileName: String = #file, methodName: String = #function, lineNumber: Int = #line) {
    #if DEBUG
    //获取当前时间
    let now = Date()
    // 创建一个日期格式器
    let dformatter = DateFormatter()
    dformatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    // 要把路径最后的字符串截取出来
    let lastName = ((fileName as NSString).pathComponents.last!)
    print("\(dformatter.string(from: now)) [\(lastName)][第\(lineNumber)行] \n\t\t \(message)")
    #endif
}

//代码缩写
let kApplication = UIApplication.shared
let kAPPKeyWindow = kApplication.keyWindow
let kAppDelegate = kApplication.delegate
let kAppNotificationCenter = NotificationCenter.default
let kAppRootViewController = kAppDelegate?.window??.rootViewController

// 注册通知
func kNOTIFY_ADD(observer: Any, selector: Selector, name: String) {
    return NotificationCenter.default.addObserver(observer, selector: selector, name: Notification.Name(rawValue: name), object: nil)
}
// 发送通知
func kNOTIFY_POST(name: String, object: Any) {
    return NotificationCenter.default.post(name: Notification.Name(rawValue: name), object: object)
}
// 移除通知
func kNOTIFY_REMOVE(observer: Any, name: String) {
    return NotificationCenter.default.removeObserver(observer, name: Notification.Name(rawValue: name), object: nil)
}

extension DispatchQueue {

    private static var _onceTracker = [String]()

    /**
     Executes a block of code, associated with a unique token, only once.  The code is thread safe and will
     only execute the code once even in the presence of multithreaded calls.

     - parameter token: A unique reverse DNS style name such as com.vectorform.<name> or a GUID
     - parameter block: Block to execute once
     */
    class func once(token: String, block:()->Void) {
        objc_sync_enter(self); defer { objc_sync_exit(self) }

        if _onceTracker.contains(token) {
            return
        }

        _onceTracker.append(token)
        block()
    }
}
