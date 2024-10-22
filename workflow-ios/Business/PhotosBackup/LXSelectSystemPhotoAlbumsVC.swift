//
//  LXSelectSystemPhotoAlbumsVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/26.
//

//class LXSelectSystemPhotoAlbumsVC: LexarViewController {
//    
//    private var selectedAlbumsWithAssets: [Album] = []
//    
//    var selectAlbumsClosure: (() -> Void)?
//      
//    private lazy var selectPhotos: LexarSelectPhotosView = {
//        let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight), pageSource: .settingPage)
//        return selectPhotos
//    }()
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        createSubViews()
//    }
//    
//    private func createSubViews() {
//        titleView.leftBarType = .l_back_title
//        titleView.title = "Select Albums"
//        titleView.rightBarType = .r_none
//        titleView.backClosure = { [self] in
//            self.dismiss(animated: true)
//        }
//        
//        selectPhotos.frame = CGRect(x: 0, y: titleView.y + titleView.height, width: self.view.width, height: self.view.height - (titleView.y + titleView.height))
//        
//        view.addSubview(selectPhotos)
//        
//        selectPhotos.selectPhotosNextClosure = { [self] assets in
//            selectedAlbumsWithAssets = assets
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets) // 保存用户选择备份的相册
//            
//            // 更新完刷新设置页数据
//            if let selectAlbums = selectAlbumsClosure {
//                selectAlbums()
//            }
//            
//            // TODO:Comic
//            self.dismiss(animated: true)
//        }
//    }
//
//}


//class LXSelectSystemPhotoAlbumsVC: LexarViewController {
//    
//    private var selectedAlbumsWithAssets: [Album] = []
//    
//    var selectAlbumsClosure: (() -> Void)?
//    
//    // 描述文案
//    private let descriptionLabel: UILabel = {
//        let label = UILabel()
//        label.text = "Select the albums you want to back up"
//        label.font = UIFont.systemFont(ofSize: 14)
//        label.textColor = .gray
//        label.textAlignment = .center
//        label.numberOfLines = 0
//        return label
//    }()
//    
//    // 照片选择视图
//    private lazy var selectPhotos: LexarSelectPhotosView = {
//        let selectPhotos = LexarSelectPhotosView(frame: CGRect(x: 0, y: 0, width: kScreenWidth, height: kScreenHeight), pageSource: .settingPage)
//        return selectPhotos
//    }()
//    
//    // 确认按钮
//    private lazy var confirmButton: UIButton = {
//        let button = UIButton()
//        button.setTitle("Confirm", for: .normal)
//        button.setTitleColor(.white, for: .normal)
//        button.backgroundColor = .black // 设置按钮颜色
//        button.layer.cornerRadius = 10 // 按钮圆角
//        button.addTarget(self, action: #selector(confirmButtonTapped), for: .touchUpInside)
//        return button
//    }()
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        createSubViews()
//    }
//    
//    private func createSubViews() {
//        titleView.leftBarType = .l_back_title
//        titleView.title = "Select Albums"
//        titleView.rightBarType = .r_none
//        titleView.backClosure = { [self] in
//            self.dismiss(animated: true)
//        }
//        
//        // 添加描述文案
//        view.addSubview(descriptionLabel)
//        descriptionLabel.snp.makeConstraints { make in
//            make.top.equalTo(titleView.snp.bottom).offset(16)
//            make.left.equalToSuperview().offset(20)
//            make.right.equalToSuperview().offset(-20)
//        }
//        
//        // 配置照片选择视图
//        selectPhotos.frame = CGRect(x: 0, y: descriptionLabel.y + descriptionLabel.height, width: self.view.width, height: self.view.height - (descriptionLabel.y + descriptionLabel.height) - 80)
//        view.addSubview(selectPhotos)
//        
//        // 配置确认按钮
//        view.addSubview(confirmButton)
//        confirmButton.snp.makeConstraints { make in
//            make.left.equalToSuperview().offset(24)
//            make.right.equalToSuperview().offset(-24)
//            make.bottom.equalToSuperview().offset(-34)
//            make.height.equalTo(52)
//        }
//        
//        // 选择相册时的回调处理
//        selectPhotos.selectPhotosNextClosure = { [self] assets in
//            selectedAlbumsWithAssets = assets
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets) // 保存用户选择备份的相册
//            
//            // 更新完刷新设置页数据
//            if let selectAlbums = selectAlbumsClosure {
//                selectAlbums()
//            }
//            
//            self.dismiss(animated: true)
//        }
//    }
//
//    // 确认按钮点击事件
//    @objc private func confirmButtonTapped() {
//        // TODO:Comic
//        self.dismiss(animated: true)
//    }
//}


class LXSelectSystemPhotoAlbumsVC: LexarViewController {
    
    private var selectedAlbumsWithAssets: [Album] = []
    
    var selectAlbumsClosure: (() -> Void)?
    
    // 描述文案
    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "Select the albums you want to back up"
        label.font = UIFont.systemFont(ofSize: 14)
        label.textColor = .gray
        label.textAlignment = .left
        label.numberOfLines = 0
        return label
    }()
    
    // 照片选择视图
    private lazy var selectPhotos: LexarSelectPhotosView = {
        let selectPhotos = LexarSelectPhotosView(frame: .zero, pageSource: .settingPage) // 使用 frame: .zero
        return selectPhotos
    }()
    
    // 确认按钮
    private lazy var confirmButton: UIButton = {
        let button = UIButton()
        button.setTitle("Confirm", for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = .black // 设置按钮颜色
        button.layer.cornerRadius = 10 // 按钮圆角
        button.addTarget(self, action: #selector(confirmButtonTapped), for: .touchUpInside)
        return button
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
    }
    
    private func createSubViews() {
        titleView.leftBarType = .l_back_title
        titleView.title = "Select Albums"
        titleView.rightBarType = .r_none
        titleView.backgroundColor = .white
        titleView.backClosure = { [self] in
            self.dismiss(animated: true)
        }
        
        self.view.backgroundColor = .white
        // 添加描述文案
        view.addSubview(descriptionLabel)
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleView.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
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
            make.top.equalTo(descriptionLabel.snp.bottom).offset(32)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.bottom.equalTo(confirmButton.snp.top).offset(-24)
        }
        
        // 选择相册时的回调处理
        selectPhotos.selectPhotosNextClosure = { [self] assets in
            selectedAlbumsWithAssets = assets
            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets) // 保存用户选择备份的相册
            
            // 更新完刷新设置页数据
            if let selectAlbums = selectAlbumsClosure {
                selectAlbums()
            }
            
            self.dismiss(animated: true)
        }
    }

    // 确认按钮点击事件
    @objc private func confirmButtonTapped() {
        self.dismiss(animated: true)
    }
}
