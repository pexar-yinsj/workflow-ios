//
//  LexarDiskInfoCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

class LexarDiskInfoCell: UITableViewCell {
    
    var onOpenFilesClosure: (() -> Void)?
    var onClearFilesClosure: (() -> Void)?
    
    private var diskInfoView = LexarDiskInfoView()
    private var containView = UIView()
        
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createUI()
    }
    
    public func setDiskInfo(diskInfo : LexarDiskInfo) {
        diskInfoView.setDiskInfo(info: diskInfo)
    }
    
    func createUI() {
        containView = UIView.init(frame: CGRectZero)
        contentView.addSubview(containView)
        containView.layer.cornerRadius = 8
        containView.layer.masksToBounds = true
        containView.backgroundColor = kColor_f1f1f1
        containView.snp.makeConstraints { make in
            make.top.bottom.equalTo(0)
            make.left.equalTo(12)
            make.right.equalTo(-12)
        }
        
        diskInfoView = LexarDiskInfoView.init(frame: CGRectZero)
        containView.addSubview(diskInfoView)
        diskInfoView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        diskInfoView.onSelectDiskClosure = { [self] in
            if let openFiles = onOpenFilesClosure {
                openFiles()
            }
        }
        
        diskInfoView.onClearClosure = { [self] in
            if let clear = onClearFilesClosure {
                clear()
            }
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
