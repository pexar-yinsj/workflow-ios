//
//  LexarCalendarHeaderView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/1.
//

import UIKit
import JTAppleCalendar

class LexarCalendarHeaderView: JTACMonthReusableView {
    
    let weekList : Array = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .left
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    
    private lazy var weekView: UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_card0)
        return view
    }()
        
    var title: String? {
        didSet {
            titleLabel.text = title
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = .white
        self.addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.right.equalTo(0)
            make.height.equalTo(44)
        }
        weekView = UIView()
        var labelArray = Array<UILabel>()
        for item in weekList {
            var label = UILabel()
            label.text = item
            label.textColor = getLexarColor(type: .color_label_tertiary)
            label.font = getLexarFont(type: .font_body_semibold3)
            label.textAlignment = .center
            labelArray.append(label)
            weekView.addSubview(label)
        }
        
        self.addSubview(weekView)
        weekView.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
            make.height.equalTo(20)
        }
        makeLabelConstraints(items: labelArray)
    }
    
    func makeLabelConstraints(items: Array<UILabel>) {
        for (idx, item) in items.enumerated() {
            if items.count < 2 { return }
            if idx == 0 {
                item.snp.makeConstraints({ (make) in
                    make.left.top.bottom.equalTo(self)
                    make.width.equalTo(items[idx + 1])
                    make.right.equalTo(items[idx + 1].snp.left)
                })
            } else if idx == items.count - 1 {
                item.snp.makeConstraints({ (make) in
                    make.right.top.bottom.equalTo(self)
                    make.width.equalTo(items[idx - 1])
                })
            } else {
                item.snp.makeConstraints({ (make) in
                    make.top.bottom.equalTo(self)
                    make.left.equalTo(items[idx - 1].snp.right)
                    make.width.equalTo(items[idx - 1].snp.width)
                })
            }
        }

    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}
