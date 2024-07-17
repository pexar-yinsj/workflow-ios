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
        contentLabel.font = kFontBoldSize(16)
        contentLabel.textColor = kColor_333333
        contentLabel.numberOfLines = 0
        return contentLabel
    }()
    private lazy var desLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = kFontSize(16)
        contentLabel.textColor = kColor_333333
        contentLabel.numberOfLines = 0
        return contentLabel
    }()
    
    private lazy var checkbox:UISwitch = {
        let check = UISwitch()
        check.isOn = false
        check.addTarget(self, action: #selector(swichValueChange), for: .valueChanged)
        check.onTintColor = .green
        check.tintColor = .lightGray
        return check
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createUI()
    }
    
    func setContent(title: String, des: String, select: Bool) {
        titleLabel.text = title
        desLabel.text = des
        checkbox.isOn = select
    }
    
    func createUI() {
        containView = UIView.init(frame: CGRectZero)
        contentView.addSubview(containView)
        containView.layer.cornerRadius = 8
        containView.layer.masksToBounds = true
        containView.backgroundColor = kColor_f1f1f1
        containView.snp.makeConstraints { make in
            make.top.equalTo(12)
            make.bottom.equalTo(0)
            make.left.equalTo(12)
            make.right.equalTo(-12)
        }
        
        containView.addSubview(checkbox)
        containView.addSubview(titleLabel)
        containView.addSubview(desLabel)
        
        checkbox.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.top.equalTo(12)
        }
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(checkbox.snp.left).offset(-12)
            make.top.equalTo(12)
        }
        desLabel.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(checkbox.snp.bottom).offset(8)
            make.bottom.equalTo(-12)
        }
    }
    
    @objc func swichValueChange() {
        print(message: "swichValueChange \(checkbox.isOn)")
        if let ValueChange = swichValueChangedClosure {
            ValueChange(true)
        }
    }
    
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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
