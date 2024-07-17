//
//  LexarDiskListCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit

class LexarDiskListCell: UITableViewCell {
    
    var filesName : UILabel!
    
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        
        filesName = UILabel(frame: CGRectMake(15, 10, 300, 30))
        filesName.textColor = .black
        self.contentView.addSubview(filesName)
        
    }
    
    public func setFilesInfo(info : LexarDiskInfo) {
        filesName.text = info.name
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
