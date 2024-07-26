//
//  LexarCalendarCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/25.
//

import UIKit
import JTAppleCalendar

class LexarCalendarCell: JTACDayCell {
    lazy var currentDate: UIView = {
        let view = UIView()
        view.layer.cornerRadius = view.frame.width/2
        view.layer.borderWidth = 1
        view.layer.borderColor = getLexarColor(type: .color_text0).cgColor
        return view
    }()
    lazy var selectedView: UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_text0)
        return view
    }()
    lazy var dateLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .center
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        initSubview()
    }
    
    func initSubview() {
        contentView.addSubview(dateLabel)
        contentView.addSubview(currentDate)
        contentView.addSubview(selectedView)
        
        
        
        dateLabel.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
