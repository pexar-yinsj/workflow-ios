//
//  LexarDiskCheckCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

class LexarDiskCheckCell: UITableViewCell {
    
    var swichValueChangedClosure: ((Bool) -> Void)?
    
    private var containView = UIView()
    
    private lazy var titleLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = getLexarFont(type: .font_body_semibold1)
        contentLabel.textColor = getLexarColor(type: .color_text0)
        contentLabel.numberOfLines = 0
        return contentLabel
    }()
    private lazy var desLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = getLexarFont(type: .font_body_regular3)
        contentLabel.textColor = getLexarColor(type: .color_text2)
        contentLabel.numberOfLines = 0
        return contentLabel
    }()
    
    private lazy var checkbox:UISwitch = {
        let check = getLexarSwitch()
        check.addTarget(self, action: #selector(swichValueChange), for: .valueChanged)
        return check
    }()
    
    lazy var l_line : UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_divider0)
        return view
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        self.backgroundColor = getLexarColor(type: .color_background0)
        createSubViews()
    }
    
    func setContent(title: String, des: String, select: Bool) {
        titleLabel.text = title
        desLabel.text = des
        checkbox.isOn = select
    }
    
    func createSubViews() {
        containView = UIView.init(frame: CGRectZero)
        contentView.addSubview(containView)
//        containView.layer.cornerRadius = 6
//        containView.layer.masksToBounds = true
        containView.backgroundColor = getLexarColor(type: .color_background0)
        containView.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.bottom.equalTo(0)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        containView.addSubview(checkbox)
        containView.addSubview(titleLabel)
        containView.addSubview(desLabel)
        containView.addSubview(l_line)
        
        checkbox.snp.makeConstraints { make in
            make.right.top.equalTo(0)
        }
        titleLabel.snp.makeConstraints { make in
            make.top.left.equalTo(0)
            make.right.equalTo(checkbox.snp.left)
            make.centerY.equalTo(checkbox.snp.centerY)
        }
        desLabel.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(checkbox.snp.bottom).offset(12)
            make.bottom.equalTo(-12)
        }
        l_line.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
            make.height.equalTo(1)
        }
    }
    
    @objc func swichValueChange() {
        print(message: "swichValueChange \(checkbox.isOn)")
        if let ValueChange = swichValueChangedClosure {
            ValueChange(checkbox.isOn)
        }
    }
    
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
