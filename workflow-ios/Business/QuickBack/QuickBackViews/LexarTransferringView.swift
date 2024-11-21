//
//  LexarTransferringView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/30.
//

import UIKit

class LexarTransferringView: UIView {
    
    public var progress: CGFloat = 0 {
        didSet {
            progress_view.progress = Float(progress)
            progress_label.text = String(format: "%.2f", (progress * 100)) + "%"
        }
    }
    
    public var file_name: String = "" {
        didSet {
            name_file.text = file_name
        }
    }
    
    public var time_speed: String = "" {
        didSet {
            leftTime_speed_label.text = time_speed
        }
    }
    
    public var from: String = "" {
        didSet {
            name_from_disk.text = from
        }
    }
    
    public var to: String = "" {
        didSet {
            name_to_disk.text = to
        }
    }
    
    public var folder: String = "" {
        didSet {
            name_folder.text = "/" + folder
        }
    }
    public var percentageOfAll: String = "" {
        didSet {
            transferPercentage.text = percentageOfAll
        }
    }
    
    
    // ----------------------------------------------------//
    // source disk name
    private lazy var name_from_disk: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_semibold4)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    // des disk name
    private lazy var name_to_disk: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_semibold4)
        label.textColor = getLexarColor(type: .color_text0)
        
        return label
    }()
//    private lazy var transfer_img: UIImageView = {
//        let img = UIImageView(image: UIImage(named: "transform_dir"))
//        return img
//    }()
    
    private lazy var transfer_img: UIImageView = {
        let img = UIImageView()
        img.contentMode = .scaleAspectFit
        img.animationImages = (1...12).compactMap { UIImage(named: "quickbackup_running_\($0)") }
        img.animationDuration = 0.6 // 设置轮播间隔（1.5秒）
        img.animationRepeatCount = 0 // 无限循环
        img.startAnimating() // 开始动画
        return img
    }()
    
    // 文件夹名称
    private lazy var name_folder: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular4)
        label.textColor = getLexarColor(type: .color_text3)
        return label
    }()
    // 好大一个progress
    private lazy var progress_label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_big_progress)
        label.textColor = getLexarColor(type: .color_text0)
        label.textAlignment = .right
        return label
    }()
    // size for transferred / full size
    private lazy var transferPercentage: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_regular4)
        label.textColor = getLexarColor(type: .color_text2)
        label.textAlignment = .right
        return label
    }()
    
    // 隔断线条
    private lazy var line_view: UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_divider0)
        return view
    }()
    
    // 进度条
    private lazy var progress_view: LexarProgressView = {
        let progress = LexarProgressView(frame: CGRectMake(0, 1, kScreenWidth-72, 8))
        progress.progressColors = [.colorWith(hexString: "#8CF18C"), .colorWith(hexString: "#087D10")]
        progress.progress = 0
        progress.layer.cornerRadius = 4.0
        progress.clipsToBounds = true
        return progress
    }()
    // transferring file name
    private lazy var name_file: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_semibold4)
        label.textColor = getLexarColor(type: .color_text0)
        return label
    }()
    // transfer left time (speed)
    private lazy var leftTime_speed_label: UILabel = {
        let label = UILabel()
        label.font = getLexarFont(type: .font_body_semibold4)
        label.textColor = getLexarColor(type: .color_text0)
        label.textAlignment = .right
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
        makeConstraints()
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        
        self.addSubview(name_from_disk)
        self.addSubview(name_to_disk)
        self.addSubview(transfer_img)
        self.addSubview(name_folder)
        
        self.addSubview(progress_label)
        self.addSubview(transferPercentage)
        
        self.addSubview(line_view)
        
        self.addSubview(progress_view)
        
        self.addSubview(name_file)
        self.addSubview(leftTime_speed_label)
        
    }
    
    func makeConstraints() {
        
        progress_label.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.top.equalTo(12)
            make.height.equalTo(55)
        }
        transferPercentage.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.top.equalTo(progress_label.snp.bottom)
            make.size.equalTo(CGSizeMake(140, 15))
        }
        
        name_from_disk.snp.makeConstraints { make in
            make.left.top.equalTo(12)
            make.height.equalTo(15)
            make.right.equalTo(progress_label.snp.left)
        }
        transfer_img.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(name_from_disk.snp.bottom).offset(2)
            make.size.equalTo(CGSizeMake(20, 20))
        }
        name_to_disk.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(transfer_img.snp.bottom).offset(2)
            make.height.equalTo(15)
            make.right.equalTo(progress_label.snp.left)
        }
        name_folder.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(name_to_disk.snp.bottom)
            make.height.equalTo(15)
            make.right.equalTo(transferPercentage.snp.left)
        }
        
        line_view.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(name_folder.snp.bottom).offset(10)
            make.height.equalTo(1)
        }
        
        progress_view.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(line_view.snp.bottom).offset(10)
            make.height.equalTo(8)
        }
        
        leftTime_speed_label.snp.makeConstraints { make in
            make.top.equalTo(progress_view.snp.bottom).offset(10)
            make.right.equalTo(-12)
            make.bottom.equalTo(-12)
        }
        name_file.snp.makeConstraints { make in
            make.top.equalTo(progress_view.snp.bottom).offset(10)
            make.left.equalTo(12)
            make.right.equalTo(leftTime_speed_label.snp.left).offset(-20)
            make.bottom.equalTo(-12)
        }
        leftTime_speed_label.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        name_file.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        progress_label.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        name_from_disk.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        name_to_disk.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
    }
    
    func startAnimation() {
        guard !transfer_img.isAnimating else { return } // 如果已经在动画中，直接返回
        transfer_img.startAnimating()
    }
    
    func stopAnimation() {
        guard transfer_img.isAnimating else { return } // 如果动画已经停止，直接返回
        transfer_img.stopAnimating()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
        makeConstraints()
    }
    
}
