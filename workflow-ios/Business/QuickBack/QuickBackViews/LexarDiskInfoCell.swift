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
        createSubViews()
    }
    
    public func setDiskInfo(diskInfo : LexarDiskInfo) {
        diskInfoView.setDiskInfo(info: diskInfo)
        diskInfoView.backgroundColor = getLexarColor(type: .color_card0)
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        contentView.backgroundColor = getLexarColor(type: .color_card0)
        containView = UIView.init(frame: CGRectZero)
        contentView.addSubview(containView)
        containView.layer.cornerRadius = 6
        containView.layer.masksToBounds = true
        containView.backgroundColor = getLexarColor(type: .color_card0)
        containView.snp.makeConstraints { make in
            make.top.bottom.equalTo(0)
            make.left.equalTo(0)
            make.right.equalTo(-0)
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
