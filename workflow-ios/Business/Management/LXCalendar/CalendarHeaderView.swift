//
//  CalendarHeaderView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/26.
//

import UIKit

open class CalendarHeaderView: UIView {
    
    var backClosure: (() -> Void)?
    var goToNextMonth: (() -> Void)?
    var goToPreviousMonth: (() -> Void)?
    
    var style: CalendarView.Style = CalendarView.Style.Default {
        didSet {
            updateStyle()
        }
    }
    
    var monthLabel: UILabel!
    
    var dayLabels = [UILabel]()
    
    var preMonth: UIButton!
    
    var nextMonth: UIButton!
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        
        self.translatesAutoresizingMaskIntoConstraints = false
        
        monthLabel = UILabel()
        monthLabel.translatesAutoresizingMaskIntoConstraints = false
        monthLabel.backgroundColor = UIColor.clear
        self.addSubview(monthLabel)
        
        for _ in 0..<7 {
            let label = UILabel()
            label.translatesAutoresizingMaskIntoConstraints = false
            label.backgroundColor = UIColor.clear
            
            dayLabels.append(label)
            self.addSubview(label)
        }
        preMonth = UIButton()
        preMonth.tag = 100001
        preMonth.setImage(UIImage(named: "Previous"), for: .normal)
        preMonth.addTarget(self, action: #selector(monthChange), for: .touchUpInside)
        self.addSubview(preMonth)
        nextMonth = UIButton()
        nextMonth.tag = 100002
        nextMonth.setImage(UIImage(named: "Next"), for: .normal)
        nextMonth.addTarget(self, action: #selector(monthChange), for: .touchUpInside)
        self.addSubview(nextMonth)
    }
    
    @objc func monthChange(sender: UIButton) {
        if sender.tag == 100001 {
            if let pre = goToPreviousMonth {
                pre()
            }
        }
        
        if sender.tag == 100002 {
            if let next = goToNextMonth {
                next()
            }
        }
    }
    
    public func updateStyle() {
        self.monthLabel.textAlignment = NSTextAlignment.left
        self.monthLabel.font = style.headerFont
        self.monthLabel.textColor = style.headerTextColor
        self.monthLabel.backgroundColor = style.headerBackgroundColor
        
        let formatter = DateFormatter()
        formatter.locale = style.locale
        formatter.timeZone = style.calendar.timeZone
        
        let start = style.firstWeekday == .sunday ? 0 : 1
        var i = 0
        
        for index in start..<(start+7) {
            let label = dayLabels[i]
            label.font = style.weekdaysFont
            label.text = style.weekDayTransform == .capitalized ? formatter.shortWeekdaySymbols[(index % 7)].capitalized : formatter.shortWeekdaySymbols[(index % 7)].uppercased()
            label.textColor = style.weekdaysTextColor
            label.textAlignment = .center
            
            i = i + 1
        }

        self.backgroundColor = style.weekdaysBackgroundColor
    }
    
    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override open func layoutSubviews() {
        super.layoutSubviews()
        
        var isRtl = UIApplication.shared.userInterfaceLayoutDirection == .rightToLeft
        
        if #available(iOS 10.0, *) {
            isRtl = self.effectiveUserInterfaceLayoutDirection == .rightToLeft
        }
        
        let width = calculateTextWidth(text: self.monthLabel.text ?? "", font: style.headerFont)
        
        self.monthLabel?.frame = CGRect(
            x: style.headerTopMargin,
            y: style.headerTopMargin,
            width: width,
            height: self.bounds.size.height
                    - style.headerTopMargin
                    - style.weekdaysHeight
                    - style.weekdaysBottomMargin
                    - style.weekdaysTopMargin
        )
        
        var labelFrame = CGRect(
            x: 0,
            y: self.bounds.size.height
                - style.weekdaysBottomMargin
                - style.weekdaysHeight,
            width: self.bounds.size.width / 7.0,
            height: style.weekdaysHeight
        )
        
        if isRtl {
            labelFrame.origin.x = self.bounds.size.width - labelFrame.width
        }
        
        for lbl in self.dayLabels {
            lbl.frame = labelFrame
            
            labelFrame.origin.x += isRtl ? -labelFrame.size.width : labelFrame.size.width
        }
        
        self.nextMonth.frame = CGRect(
            x: self.bounds.width
            - 24
            - style.headerTopMargin,
            y: style.headerTopMargin,
            width: 15,
            height: self.bounds.size.height
                - style.headerTopMargin
                - style.weekdaysHeight
                - style.weekdaysBottomMargin
                - style.weekdaysTopMargin
        )
        
        self.preMonth.frame = CGRect(
            x: self.bounds.width
            - style.headerTopMargin
            - 24
            - 28
            - 15,
            y: style.headerTopMargin,
            width: 15,
            height: self.bounds.size.height
                - style.headerTopMargin
                - style.weekdaysHeight
                - style.weekdaysBottomMargin
                - style.weekdaysTopMargin
        )
    }
    
    func calculateTextWidth(text: String, font: UIFont) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [.font: font]
        let textSize = (text as NSString).size(withAttributes: attributes)
        return textSize.width
    }
}
