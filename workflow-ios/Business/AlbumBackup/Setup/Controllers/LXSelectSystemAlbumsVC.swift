//
//  LXSelectSystemAlbumsVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/26.
//

class LXSelectSystemAlbumsVC: LXBaseViewController, LXSelectAlbumViewDelegate{
    var selectAlbumsClosure: (() -> Void)?
    // 描述文案
    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "app_album_select_albums_tip".lx_localized()
        label.font = UIFont.systemFont(ofSize: 15)
        label.textColor = .gray
        label.textAlignment = .left
        label.numberOfLines = 0
        return label
    }()
    
    // 提示文案
    private let tipLabel: UILabel = {
        let label = UILabel()
        label.attributedText = "app_album_icloud_can_not_backup".lx_localized().boldSubstring(substring: "iCloud", normalFontSize: 11, boldFontSize: 11, color: getLexarColor(type: .color_text1))
//        label.font = UIFont.systemFont(ofSize: 11)
//        label.textColor = .red
        label.textAlignment = .left
        return label
    }()
        
    // 照片选择视图
    private lazy var selectPhotos: LXSelectAlbumView = {
        let selectPhotos = LXSelectAlbumView(frame: .zero, pageSource: .settingPage) // 使用 frame: .zero
        selectPhotos.delegate = self
        return selectPhotos
    }()
    
//    // 确认按钮
//    private lazy var confirmButton: UIButton = {
//        let button = UIButton()
//        button.setTitle("confirm".lx_localized(), for: .normal)
//        button.setTitleColor(.white, for: .normal)
//        button.backgroundColor = .black // 设置按钮颜色
//        button.layer.cornerRadius = 10 // 按钮圆角
//        button.addTarget(self, action: #selector(confirmButtonTapped), for: .touchUpInside)
//        return button
//    }()
    
    // 确认按钮
    private lazy var confirmButton: UIButton = {
        let btnTitle = "confirm".lx_localized()
        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
        btn.isEnabled = true
        btn.addTarget(self, action: #selector(confirmButtonTapped), for: .touchUpInside)
        return btn
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
        selectPhotos.loadAlbumsIfNeeded()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
    }
    
    private func createSubViews() {
        titleView.leftBarType = .l_back_title
        titleView.title = "app_album_select_phone_albums".lx_localized()
        titleView.rightBarType = .r_none
        titleView.backgroundColor = getLexarColor(type: .color_background0)
        titleView.backClosure = { [self] in
            self.dismiss(animated: true)
        }
        
        self.view.backgroundColor = getLexarColor(type: .color_background0)
        // 添加描述文案
        view.addSubview(descriptionLabel)
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleView.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.height.equalTo(20)
        }
        
        // 添加提示文案
        view.addSubview(tipLabel)
        tipLabel.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom).offset(0)
            make.left.equalTo(descriptionLabel)
            make.right.equalTo(descriptionLabel)
            make.height.equalTo(15)
        }
        
        // 配置确认按钮
        view.addSubview(confirmButton)
        confirmButton.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.bottom.equalToSuperview().offset(-34)
            make.height.equalTo(52)
        }
        
        // 配置照片选择视图
        view.addSubview(selectPhotos)
        selectPhotos.snp.makeConstraints { make in
            make.top.equalTo(tipLabel.snp.bottom).offset(32)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.bottom.equalTo(confirmButton.snp.top).offset(-24) // 确保间距为24
//            make.bottom.equalTo(confirmButton.snp.top).offset(-24)
        }
        
        // 选择相册时的回调处理
        selectPhotos.selectAlbumsNextClosure = { [self] in
            // 更新完刷新设置页数据
            if let selectAlbums = selectAlbumsClosure {
                selectAlbums()
            }
        }
    }

    // 确认按钮点击事件
    @objc private func confirmButtonTapped() {
        selectPhotos.nextAction()
        self.dismiss(animated: true)
    }
    
    // MARK:-- LXSelectAlbumViewDelegate
    func didGrantPhotoLibraryAccess(){
        self.confirmButton.isHidden = false
    }
    
    func didDenyPhotoLibraryAccess(){
        self.confirmButton.isHidden = true
    }
    
    func didLimitedPhotoLibraryAccess(albumCount: Int)
    {
        self.confirmButton.isHidden = albumCount > 0 ? false : true
    }
    
    /// 通知是否可以进行下一步（至少选择了一个相册）
    func albumSelectionDidChange(canProceed: Bool)
    {
        self.confirmButton.isEnabled = canProceed
    }
}
