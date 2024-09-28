//
//  LXSelectSystemPhotoAlbumsVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/26.
//

class LXSelectSystemPhotoAlbumsVC: LexarViewController {
    
    private var selectedAlbumsWithAssets: [Album] = []
    
    var selectAlbumsClosure: (() -> Void)?
      
    private lazy var selectPhotos: LexarSelectPhotosView = {
        let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight), pageSource: .settingPage)
        return selectPhotos
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
    }
    
    private func createSubViews() {
        titleView.leftBarType = .l_back_title
        titleView.title = "Slelect Albums"
        titleView.rightBarType = .r_exit
        titleView.backClosure = { [self] in
            self.dismiss(animated: true)
        }
        
        selectPhotos.frame = CGRect(x: 0, y: titleView.y + titleView.height, width: self.view.width, height: self.view.height - (titleView.y + titleView.height))
        
        view.addSubview(selectPhotos)
        
        selectPhotos.selectPhotosNextClosure = { [self] assets in
            selectedAlbumsWithAssets = assets
            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets) // 保存用户选择备份的相册
            
            // 更新完刷新设置页数据
            if let selectAlbums = selectAlbumsClosure {
                selectAlbums()
            }
            
            // TODO:Comic
            self.dismiss(animated: true)
        }
    }

}
