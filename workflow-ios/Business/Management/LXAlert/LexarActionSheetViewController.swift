//
//  LexarActionSheetViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/24.
//

import UIKit

enum ActionSheetContentType {
    case setFolderName
    case calendarPicker
}

typealias StringClosureCallback = (String) -> Void

class LexarActionSheetViewController: UIViewController {
    
    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    
    var nextStepClosure: StringClosureCallback?
    
    public var actionSheetType : ActionSheetContentType = .setFolderName
    
    private lazy var setNameView: LexarSetNameView = {
        let view = LexarSetNameView()
        return view
    }()
    
    private lazy var calendarView: CalendarView = {
        let calendar = CalendarView(frame: CGRectMake(0, 0, 332, 307))
        
        return calendar
    }()
    
    private lazy var calendarBottomView: UIView = {
        let view = UIView(frame: CGRectMake(0, 0, 356, 391))
        view.backgroundColor = getLexarColor(type: .color_card0)
        view.layer.cornerRadius = 6
        view.layer.masksToBounds = true
        var confirm = getLexarPriaryButton(title: "Confirm", sizeType: .s_medium)
        confirm.addTarget(self, action: #selector(dateSelect), for: .touchUpInside)
        view.addSubview(confirm)
        confirm.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.bottom.equalTo(-12)
            make.height.equalTo(40)
            make.width.equalTo(82)
        }
        var cancel = getLexarSecondaryButton(title: "Cancel", sizeType: .s_medium)
        cancel.addTarget(self, action: #selector(topTapped), for: .touchUpInside)
        view.addSubview(cancel)
        cancel.snp.makeConstraints { make in
            make.right.equalTo(confirm.snp.left).offset(-12)
            make.bottom.equalTo(-12)
            make.height.equalTo(40)
            make.width.equalTo(82)
        }
        
        return view
    }()
    
    private var folderName: String = ""
    var backClosure: StringClosureCallback?

    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_view_clear)
        
        initView()
    }
    
    func initView() {
        let topButton = UIButton()
        topButton.addTarget(self, action: #selector(topTapped), for: .touchUpInside)
        view.addSubview(topButton)
        topButton.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        if actionSheetType == .setFolderName {
            setFolderName()
        }
        
        if actionSheetType == .calendarPicker {
            calendarPicker()
        }
    }
    
    func setFolderName() {
        view.addSubview(setNameView)
        setNameView.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
        }
        
        setNameView.dismissClosure = {
            self.dismiss(animated: true)
        }
        
        setNameView.datePickerClosure = { [self] in
            let pick = LexarActionSheetViewController()
            pick.actionSheetType = .calendarPicker
            pick.item_from = item_from
            pick.item_to = item_to
            pick.modalPresentationStyle = .overFullScreen
            self.present(pick, animated: true)
            pick.backClosure = { [self] (name: String) -> Void in
                folderName = name
                print(message: folderName)
                self.setNameView.folderName = folderName
            }
        }
        
        setNameView.nextClosure = { [self] (name) in
            let nameValid = checkName(name: name)
            if nameValid {
                checkFolder(name: name)
            } else {
                LexarAlertController.alert("", message: "Please avoid using the following symbols in the name: '?', '、', '/', '\\', '*', '<', '>', '|'.", buttons: ["OK"]) { action, index in
                    
                }
            }
        }
    }
    
    func checkFolder(name: String) {
        var des = item_to.path.absoluteString
        if des.hasSuffix("/") {
            des = item_to.path.absoluteString + name
        } else {
            des = item_to.path.absoluteString + "/" + name
        }
        let desUrl = URL(string: des)
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: desUrl!.path) {
            do {
                if item_from.path.startAccessingSecurityScopedResource() &&
                    item_to.path.startAccessingSecurityScopedResource() {
                    try fileManager.createDirectory(at: desUrl!, withIntermediateDirectories: true, attributes: nil)
                    checkDiskSize(name: name)
                }
            } catch {
                print("创建目录时出错: \(error)")
                // USB 无法监听，在断连情况下会触发此操作
                let msg = "Connection failed. Please check the connection cable."
                LexarAlertController.alert("", message: msg,
                                           buttons: ["Yes"]) { action, idx in
                }
            }
        } else {
            // 目录已存在
            let msg = String(format: "Folder %@ already exists. Do you want to continue the backup?", folderName)
            LexarAlertController.alert("", message: msg,
                                       buttons: ["No", "Yes"]) { [self] action, idx in
                if idx == 1 {
                    checkDiskSize(name: name)
                }
            }
        }
    }
    
    func checkDiskSize(name: String) {
        var item_fsize: Int64 = 0
        if item_from.path.startAccessingSecurityScopedResource() {
            item_fsize = folderSize(at: item_from.path)
        }
        let item_tsize = item_to.available
        if item_tsize < item_fsize {
            LexarAlertController.alert("", message: "The backup destination does not have enough space to fit the backup.", buttons: ["OK"]) { action, index in
                
            }
        } else {
            if item_fsize > 0 && Double((item_tsize - item_fsize) / item_fsize) < 0.1 {
                let msg = "The backup destination has only 10% more space than the source data, which may result in a backup failure. Do you want to continue?"
                LexarAlertController.alert("", message: msg, buttons: ["No", "Yes"]) { action, index in
                    if index == 1 {
                        let quickStatus = LexarQuickBackProgressController()
                        quickStatus.modalPresentationStyle = .fullScreen
                        quickStatus.item_from = self.item_from
                        quickStatus.item_to = self.item_to
                        quickStatus.folderName = name
                        self.present(quickStatus, animated: true)
                    }
                }
            } else {
                let quickStatus = LexarQuickBackProgressController()
                quickStatus.modalPresentationStyle = .fullScreen
                quickStatus.item_from = self.item_from
                quickStatus.item_to = self.item_to
                quickStatus.folderName = name
                self.present(quickStatus, animated: true)
            }
        }
        
        
    }
    
    func calendarPicker() {
        view.addSubview(calendarBottomView)
        calendarBottomView.addSubview(calendarView)
        
        let style = CalendarView.Style()
        
        
        style.cellShape                = .round//.bevel(8.0)
        style.cellColorDefault         = .clear
        style.cellColorToday           = getLexarColor(type: .color_background1)
        style.cellSelectedBorderColor  = getLexarColor(type: .color_text0)
        style.cellEventColor           = .clear
        style.headerTextColor          = getLexarColor(type: .color_text0)
        
        style.cellTextColorDefault     = getLexarColor(type: .color_text0)
        style.cellTextColorToday       = getLexarColor(type: .color_text0)
        style.cellTextColorWeekend     = getLexarColor(type: .color_text0)
        style.cellColorOutOfRange      = .clear
            
        style.headerBackgroundColor    = getLexarColor(type: .color_card0)
        style.weekdaysBackgroundColor  = getLexarColor(type: .color_card0)
        style.weekdaysTextColor        = getLexarColor(type: .color_text3)
        style.firstWeekday             = .sunday
        
        style.locale                   = Locale(identifier: "en_US")
        
        style.cellFont = getLexarFont(type: .font_body_regular1)
        style.headerFont = getLexarFont(type: .font_body_semibold1)
        style.weekdaysFont = getLexarFont(type: .font_body_semibold3)
        
        style.headerTopMargin          = 12
        style.weekdaysBottomMargin     = 0
        style.weekdaysTopMargin        = 0
        style.weekdaysTopMargin        = 0
        style.weekdaysHeight           = 18
        style.headerHeight             = 64
        
        
        calendarView.style = style
        
        calendarView.dataSource = self
        calendarView.delegate = self
        
        calendarView.direction = .horizontal
        calendarView.multipleSelectionEnable = false
        calendarView.marksWeekends = true
        
        
        calendarView.backgroundColor = getLexarColor(type: .color_card0)
        
        calendarBottomView.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(356, 391))
            make.center.equalTo(view.snp.center)
        }
        
        calendarView.snp.makeConstraints { make in
            make.size.equalTo(CGSize(width: 356, height: 320))
            make.centerX.equalTo(calendarBottomView.snp.centerX)
            make.top.equalTo(12)
        }
        
        
    }
    
    @objc func topTapped() {
        self.dismiss(animated: true)
    }
    
    @objc func dateSelect() {
        if folderName.count <= 0 {
            folderName = Date().toString(format: .custom("YYYY_MM_dd")) ?? ""
        }
        if backClosure != nil {
            backClosure!(folderName)
        }
        self.dismiss(animated: true)
    }
    
}

extension LexarActionSheetViewController: CalendarViewDataSource {
    
    func startDate() -> Date {
        
        var dateComponents = DateComponents()
        dateComponents.month = -12
        
        let today = Date()
        
        let threeMonthsAgo = self.calendarView.calendar.date(byAdding: dateComponents, to: today)!
        
        return threeMonthsAgo
    }
    
    func endDate() -> Date {
        
        var dateComponents = DateComponents()
      
        dateComponents.month = 12
        let today = Date()
        
        let twoYearsFromNow = self.calendarView.calendar.date(byAdding: dateComponents, to: today)!
        
        return twoYearsFromNow
  
    }
  
    override func viewDidAppear(_ animated: Bool) {
        
        super.viewDidAppear(animated)
        
        let today = Date()
        
        if actionSheetType == .calendarPicker {
            self.calendarView.selectDate(today)
            self.calendarView.setDisplayDate(today)
        }
    }
}

extension LexarActionSheetViewController: CalendarViewDelegate {
    
    
    func calendar(_ calendar: CalendarView, didSelectDate date : Date, withEvents events: [CalendarEvent]) {
        folderName = date.toString(format: .custom("YYYY_MM_dd")) ?? ""
    }
       
    func calendar(_ calendar: CalendarView, didScrollToMonth date : Date) {
        print(self.calendarView.selectedDates)
//           self.datePicker.setDate(date, animated: true)
   }
    
    func calendar(_ calendar: CalendarView, didLongPressDate date : Date, withEvents events: [CalendarEvent]?) {
       
    }
}

extension LexarActionSheetViewController {
    func checkName(name : String) -> Bool {
        if name.count >= 255 {
            return false
        }
        
        let array = ["?", "、", "/", "╲", "*", "<", ">", "|"]
        for item in array {
            if name.contains(item) {
                return false
            }
        }
        
        return true
    }
    
    
}
