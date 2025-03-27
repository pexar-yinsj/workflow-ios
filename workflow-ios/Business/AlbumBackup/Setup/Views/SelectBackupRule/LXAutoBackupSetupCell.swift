//
//  LXAutoBackupSetupCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/25.
//

import Foundation

class LXAutoBackupSetupCell: UITableViewCell {

    private let containView = UIView()
    private var autoTitle = UILabel()
    private var autoDes = UILabel()
    private var sw = UISwitch()
    private var line = UIView()
    
    var switchAutoBackupClosure: (() -> Void)?
    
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
        
        autoTitle = titleLabel()
        autoDes = desLabel()
        
        sw = getLexarSwitch()
        sw.addTarget(self, action: #selector(switchValueChange), for: .valueChanged)
        
        contentView.addSubview(containView)
        containView.addSubview(autoTitle)
        containView.addSubview(autoDes)
        containView.addSubview(sw)
        containView.addSubview(line)
        
        line.isHidden = sw.isOn
    }
    
    private func updateUIConstraints() {
        containView.snp.makeConstraints { make in
            make.left.top.equalTo(24)
            make.right.equalTo(-24)
        }
        autoTitle.snp.makeConstraints { make in
            make.top.left.equalTo(0)
            make.right.equalTo(-63)
        }
        autoDes.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.top.equalTo(autoTitle.snp.bottom).offset(8)
            make.right.equalTo(-63)
        }
        sw.snp.makeConstraints { make in
            make.top.right.equalTo(0)
        }
        line.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(autoDes.snp.bottom).offset(12)
            make.height.equalTo(1)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
        
        contentView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
    }
    
    public func configContainView(title: String, des: String) {
        autoTitle.text = title
        autoDes.text = des
        sw.isOn = LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup()
        line.isHidden = sw.isOn
        
        updateUIConstraints()
    }
    
    @objc func switchValueChange() {
        line.isHidden = sw.isOn
        LXAlbumBackupSetManager.shared.setAutoBackupStatus(isSupportAutoBackup: sw.isOn)
        if let switchAutoBackup = switchAutoBackupClosure{
            switchAutoBackup()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
