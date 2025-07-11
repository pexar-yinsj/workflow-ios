//
//  LXFormatConversionCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 7/11/25.
//

import Foundation

class LXBackupSetupFormatConversionCell: UITableViewCell {

    private let containView = UIView()
    private var formatTitle = UILabel()
    private var formatDes = UILabel()
    private var sw = UISwitch()
    private var line = UIView()
    
    var switchFormatConversionClosure: (() -> Void)?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func titleLabel() -> UILabel {
        let label = UILabel()
        label.textColor =  getLexarColor(type:.color_text0)
        label.font = UIFont.boldSystemFont(ofSize: 17)
        return label
    }
    
    private func desLabel() -> UILabel {
        let label = UILabel()
        label.textColor =  getLexarColor(type:.color_text3)
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 13)
        return label
    }
    
    private func createSubViews() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        containView.backgroundColor = getLexarColor(type: .color_background0)
        line.backgroundColor = getLexarColor(type:.color_boarder0)
        
        formatTitle = titleLabel()
        formatDes = desLabel()
        
        sw = getLexarSwitch()
        sw.addTarget(self, action: #selector(switchValueChange), for: .valueChanged)
        
        contentView.addSubview(containView)
        containView.addSubview(formatTitle)
        containView.addSubview(formatDes)
        containView.addSubview(sw)
        containView.addSubview(line)
        
        line.isHidden = sw.isOn
    }
    
    private func updateUIConstraints() {
        containView.snp.makeConstraints { make in
            make.left.top.equalTo(24)
            make.right.equalTo(-24)
        }
        formatTitle.snp.makeConstraints { make in
            make.top.left.equalTo(0)
            make.right.equalTo(-63)
        }
        formatDes.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.top.equalTo(formatTitle.snp.bottom).offset(8)
            make.right.equalTo(-63)
        }
        sw.snp.makeConstraints { make in
            make.top.right.equalTo(0)
        }
        line.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(formatDes.snp.bottom).offset(12)
            make.height.equalTo(1)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
        
        contentView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
    }
    
    public func configContainView(title: String, des: String) {
        formatTitle.text = title
        formatDes.text = des
        sw.isOn = LXAlbumBackupSetManager.shared.isFormatConversionOpen()
        line.isHidden = sw.isOn
        
        updateUIConstraints()
    }
    
    @objc func switchValueChange() {
        LXAlbumBackupSetManager.shared.setFormatConversionSwitch(isSupportFormatConversion: sw.isOn)
        if let switchFormatConversion = switchFormatConversionClosure{
            switchFormatConversion()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
