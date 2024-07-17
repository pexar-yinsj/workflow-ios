//
//  LexarCalendarView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/28.
//

import UIKit


class LexarCalendarView: UIView {
    private var calendar: FSCalendar!
    private var header = LexarCalendarHeaderView()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        creaateUI()
    }
    
    private func creaateUI() {
        
        calendar = FSCalendar(frame: CGRect(x: 0, y: 0, width: self.frame.width, height: self.frame.height))
        calendar.dataSource = self
        calendar.delegate = self
        calendar.backgroundColor = .white
        addSubview(calendar)
        
        calendar.appearance.weekdayTextColor = UIColor.red
        calendar.appearance.headerTitleColor = UIColor.red
        calendar.appearance.eventDefaultColor = UIColor.green
        calendar.appearance.selectionColor = UIColor.blue
//        calendar.appearance.headerDateFormat = "yyyy/MM/DD"
//        calendar.appearance.headerTitleAlignment = .center
        
        calendar.appearance.todayColor = UIColor.orange
        calendar.appearance.borderRadius = 0
        calendar.appearance.headerMinimumDissolvedAlpha = 1.0
        
        header = LexarCalendarHeaderView.init(frame: CGRectMake(0, 0, calendar.frame.width, 40))
        calendar.calendarHeaderView.addSubview(header)
        
        header.title = Date().toString(format: .custom("YYYY/MM/dd"), timeZone: .local, locale: Locale.current)
        header.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
    }
    
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}

extension LexarCalendarView :FSCalendarDelegate, FSCalendarDataSource {
    func calendar(_ calendar: FSCalendar, didSelect date: Date, at monthPosition: FSCalendarMonthPosition) {
        if monthPosition == .previous || monthPosition == .next {
            calendar.setCurrentPage(date, animated: true)
        }
        let dateString = date.toString(format: .custom("YYYY/MM/dd"), timeZone: .local, locale: Locale.current)
        print(message: dateString)
        header.title = dateString
        
    }
}
