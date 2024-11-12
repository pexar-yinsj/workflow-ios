//
//  LexarTransferOverView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/31.
//

import UIKit

class LexarTransferSuccessOverView: UIView {
    
    // --------------------------------------- //
    private lazy var overView_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_overview", comment: "")
        label.font = getLexarFont(type: .font_body_semibold2)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var left_size_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_total_size", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    private lazy var left_files_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_total_files_transferred", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    private lazy var left_remaining_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_total_remaining", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    private lazy var left_duration_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_duration", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    
    private lazy var right_size_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var right_files_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var right_remaining_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var right_duration_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var reason_label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
        makeConstraints()
    }
    
    func setContent(totalSize: String? = "", remaining: String? = "", files: String? = "", duration:String? = "") {
        right_remaining_label.text = remaining
        right_size_label.text = totalSize
        right_files_label.text = files
        right_duration_label.text = duration
    }
    
    func initFailView() {
        
        self.addSubview(reason_label)
        
        reason_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(overView_label.snp.bottom).offset(8)
            make.bottom.equalTo(-12)
        }
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        
        self.addSubview(overView_label)
        self.addSubview(left_size_label)
        self.addSubview(left_files_label)
        self.addSubview(left_remaining_label)
        self.addSubview(left_duration_label)
        
        self.addSubview(right_size_label)
        self.addSubview(right_files_label)
        self.addSubview(right_remaining_label)
        self.addSubview(right_duration_label)
    }
    
    func makeConstraints() {
        overView_label.snp.makeConstraints { make in
            make.left.top.equalTo(12)
            make.height.equalTo(20)
        }
        left_size_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(overView_label.snp.bottom).offset(8)
            make.height.equalTo(18)
        }
        left_files_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(left_size_label.snp.bottom).offset(8)
            make.height.equalTo(18)
        }
        left_remaining_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(left_files_label.snp.bottom).offset(8)
            make.height.equalTo(18)
        }
        left_duration_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(left_remaining_label.snp.bottom).offset(8)
            make.height.equalTo(18)
            make.bottom.equalTo(-12)
        }
        
        right_size_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_size_label.snp.centerY)
        }
        right_files_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_files_label.snp.centerY)
        }
        right_remaining_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_remaining_label.snp.centerY)
        }
        right_duration_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_duration_label.snp.centerY)
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
        makeConstraints()
    }
}

class LexarTransferErrorOverView: UIView {
    
    // --------------------------------------- //
    private lazy var overView_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_overview", comment: "")
        label.font = getLexarFont(type: .font_body_semibold2)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    
    private lazy var reason_label: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
        makeConstraints()
    }
    
    func setContent(reason: String = "") {
        reason_label.text = reason
    }
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        
        self.addSubview(overView_label)
        self.addSubview(reason_label)
        
    }
    
    func makeConstraints() {
        overView_label.snp.makeConstraints { make in
            make.left.top.equalTo(12)
            make.height.equalTo(20)
        }
        reason_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(overView_label.snp.bottom).offset(8)
            make.bottom.equalTo(-12)
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
        makeConstraints()
    }
}

class LexarTransferErrorDetailOverView: UIView {
    
    private lazy var overView_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_overview", comment: "")
        label.font = getLexarFont(type: .font_body_semibold2)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var left_size_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_total_size", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    private lazy var left_files_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_total_files_transferred", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    private lazy var left_remaining_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_total_remaining", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    private lazy var left_duration_label: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("app_filemanager_duration", comment: "")
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()
    
    private lazy var right_size_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var right_files_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var right_remaining_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var right_duration_label: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    private lazy var reason_label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text2)
        label.numberOfLines = 0
        return label
    }()
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
        makeConstraints()
    }
    
    func setContent(reason: String? = "", totalSize: String? = "", files: String? = "", remaining: String? = "", duration:String? = "") {
        reason_label.text = reason
        right_size_label.text = totalSize
        right_files_label.text = files
        right_remaining_label.text = remaining
        right_duration_label.text = duration
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        
        self.addSubview(reason_label)
        self.addSubview(overView_label)
        self.addSubview(left_size_label)
        self.addSubview(left_files_label)
        self.addSubview(left_remaining_label)
        self.addSubview(left_duration_label)
        
        self.addSubview(right_size_label)
        self.addSubview(right_files_label)
        self.addSubview(right_remaining_label)
        self.addSubview(right_duration_label)
    }
    
    func makeConstraints() {
        overView_label.snp.makeConstraints { make in
            make.left.top.equalTo(12)
            make.height.equalTo(20)
        }
        reason_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(overView_label.snp.bottom).offset(8)
        }
        left_size_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(reason_label.snp.bottom).offset(8)
            make.height.equalTo(18)
        }
        left_files_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(left_size_label.snp.bottom).offset(8)
            make.height.equalTo(18)
        }
        left_remaining_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(left_files_label.snp.bottom).offset(8)
            make.height.equalTo(18)
        }
        left_duration_label.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(left_remaining_label.snp.bottom).offset(8)
            make.height.equalTo(18)
            make.bottom.equalTo(-12)
        }
        
        right_size_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_size_label.snp.centerY)
        }
        right_files_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_files_label.snp.centerY)
        }
        right_remaining_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_remaining_label.snp.centerY)
        }
        right_duration_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(left_duration_label.snp.centerY)
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
        makeConstraints()
    }
}
