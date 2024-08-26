//
//  LexarTransferFinish.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/31.
//

import UIKit

class LexarTransferFinish: UIView {
    
    public var finish_status: Bool = true {
        didSet {
            if finish_status == true {
                img.image = UIImage(named: "backup_success")
                finish_status_Label.text = NSLocalizedString("app_filemanager_completed", comment: "")
            } else {
                img.image = UIImage(named: "backup_fail")
                finish_status_Label.text = NSLocalizedString("app_filemanager_fail_to_backup", comment: "")
            }
        }
    }
    
    
    
    // ----------------------------------------------------//
    public lazy var img: UIImageView = {
        let img = UIImageView(image: UIImage(named: "backup_success"))// backup_fail
        return img
    }()
    // finish status label
    public lazy var finish_status_Label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_heading4)
        label.textAlignment = .center
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    // finish time label
    private lazy var finish_time_Label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular3)
        label.textAlignment = .center
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    
    // finish source label
    private lazy var finish_source_Label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("file_manager_backup_source", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    // finish des label
    private lazy var finish_des_Label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("file_manager_backup_destination", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    // finish source content label
    private lazy var finish_source_content_Label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular3)
        label.textAlignment = .right
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    // finish des content label
    private lazy var finish_des_content_Label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular3)
        label.textAlignment = .right
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    // finish des folder label
    private lazy var finish_des_folder_Label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular4)
        label.textAlignment = .right
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
        makeConstraints()
    }
    
    func setContent(finishTime: String, source: String, des: String, folder: String) {
        finish_time_Label.text = finishTime
        finish_source_content_Label.text = source
        finish_des_content_Label.text = des
        finish_des_folder_Label.text = folder
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        self.addSubview(img)
        self.addSubview(finish_status_Label)
        self.addSubview(finish_time_Label)
        
        self.addSubview(finish_source_Label)
        self.addSubview(finish_source_content_Label)
        
        self.addSubview(finish_des_Label)
        self.addSubview(finish_des_content_Label)
        self.addSubview(finish_des_folder_Label)
        
    }
    
    func makeConstraints() {
        img.snp.makeConstraints { make in
            make.centerX.equalTo(self.snp.centerX)
            make.top.equalTo(32)
            make.size.equalTo(CGSize(width: 100, height: 100))
        }
        
        finish_status_Label.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(img.snp.bottom).offset(8)
        }
        
        finish_time_Label.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(finish_status_Label.snp.bottom).offset(8)
        }
        // ------- //
        finish_source_Label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(finish_time_Label.snp.bottom).offset(48)
            make.height.equalTo(18)
        }
        finish_source_content_Label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(finish_source_Label.snp.centerY)
            make.height.equalTo(18)
            make.left.equalTo(finish_source_Label.snp.right)
        }
        
        finish_des_Label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(finish_source_Label.snp.bottom).offset(15.5)
            make.height.equalTo(18)
            make.bottom.equalTo(-23.6)
        }
        finish_des_content_Label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.bottom.equalTo(finish_des_Label.snp.centerY)
            make.left.equalTo(finish_des_Label.snp.right)
        }
        finish_des_folder_Label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.top.equalTo(finish_des_Label.snp.centerY)
            make.left.equalTo(finish_des_Label.snp.right)
        }
        
        finish_source_Label.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        finish_source_content_Label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        finish_des_Label.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        finish_des_content_Label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
        makeConstraints()
    }

}
