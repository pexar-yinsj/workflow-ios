//
//  LXHomePageVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/17.
//

import UIKit

extension Notification.Name {
    static let currentBackupStatusChanged = Notification.Name("currentBackupStatusChanged")
    static let backupCompleted = Notification.Name("backupCompleted")
    static let backupFailed = Notification.Name("backupFailed")
    static let LXSSDMediaUpdated = Notification.Name("LXSSDMediaUpdated")
    static let LXPhoneMediaUpdated = Notification.Name("LXPhoneMediaUpdated")
    static let changebackupDrive = Notification.Name("changebackupDrive")
    static let didReconnectedDrive = Notification.Name("didReconnectedDrive")
    static let backupStatusDidChange = Notification.Name("backupStatusDidChange")
    static let autoBackupNotEnabled = Notification.Name("autoBackupNotEnabled")
    
    static let didFlushFileRecords = Notification.Name("didFlushFileRecords")
    
    static let didBackupMediaToExternalDrive = Notification.Name("didBackupMediaToExternalDrive")
    static let didDeleteMediaItemsFromExternalDrive = Notification.Name("didDeleteMediaItemsFromExternalDrive")
    static let didDeleteSSDMediaItemsAndSystemAlbumRefreshed = Notification.Name("didDeleteSSDMediaItemsAndSystemAlbumRefreshed")
    static let singleAssetBackupStarted = Notification.Name("singleAssetBackupStarted")
    
    static let handleBackingupWriteOrReadStreamError = Notification.Name("handleBackingupWriteOrReadStreamError")
    static let previewMediaModeChanged = Notification.Name("previewMediaModeChanged")
    
    // 相册数组源合并更新
    static let mergeMediaItemsIntoCachedSourceUpdated = Notification.Name("mergeMediaItemsIntoCachedSourceUpdated")

}

class LXHomePageVC: LexarViewController, UITableViewDelegate, UITableViewDataSource, LXAlbumBackupVCDelegate, LexarQuickBackControllerDelegate, LXNFCMainVCDelegate {
    
    var quickBack: LexarQuickBackController?
    private var isPresentingQuickBack: Bool = false
    
    var photoBack: LXAlbumBackupVC?
    private var isPresentingPhotoBack: Bool = false
    
    var nfcMainVC: LXNFCMainVC?
    private var isPresentingNFC: Bool = false
    
    private let tableView = UITableView(frame: .zero, style: .plain)
    
    // Adding a headImageView for the top image
    private let headImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "homepage_head"))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        initView()
    }
    
    func initView() {
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back
        titleView.title = ""
        view.addSubview(titleView)
        
        // Adding the head image view
        view.addSubview(headImageView)
        
        headImageView.snp.makeConstraints { make in
            make.top.equalTo(view.snp.top)
            make.left.right.equalToSuperview()
            make.height.equalTo(view.snp.width).multipliedBy(332.0 / 393.0) // Keep aspect ratio
        }
        
        // Setup table view below the head image view
        setupTableView()
    }
    
    private func setupTableView() {
           // Create the tableHeaderView with a height of 43
           let headerView = UIView()
           headerView.frame = CGRect(x: 0, y: 0, width: view.frame.width, height: 43)
           headerView.backgroundColor = .clear // You can change the background color if necessary
           
           tableView.tableHeaderView = headerView
           
           tableView.delegate = self
           tableView.dataSource = self
           tableView.isScrollEnabled = false
           tableView.separatorStyle = .none
           tableView.backgroundColor = getLexarColor(type: .color_background0)
           tableView.register(LXHomePageTableViewCell.self, forCellReuseIdentifier: LXHomePageTableViewCell.identifier)
           view.addSubview(tableView)
           
           tableView.snp.makeConstraints { make in
               make.top.equalTo(headImageView.snp.bottom).offset(-43) // Adjust the position to account for header
               make.left.right.bottom.equalToSuperview()
           }
           
           // Apply rounded corners to the top-left and top-right corners of the table view
           tableView.layer.cornerRadius = 32
           tableView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner] // Top-left and top-right
           tableView.clipsToBounds = true
       }
    
    // MARK: - TableView DataSource and Delegate Methods
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 3 // Two options: Photo Backup and Quick Offload
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: LXHomePageTableViewCell.identifier, for: indexPath) as? LXHomePageTableViewCell else {
            return UITableViewCell()
        }
        
        if indexPath.row == 0 {
            cell.configure(with: UIImage(named: "nfc_enter"), title: "pSSD NFC Key".lx_localized(), description: "Unlock your Lexar NFC pSSD ".lx_localized())
        } else if indexPath.row == 1 {
            cell.configure(with: UIImage(named: "photo_backup"), title: "app_album_photo_backup_title".lx_localized(), description: "app_main_album_backup_desc".lx_localized())
        } else if indexPath.row == 2 {
            cell.configure(with: UIImage(named: "quick_offload"), title: "app_filemanager_quick_offload".lx_localized(), description: "app_main_function_tip".lx_localized())
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.row == 0 {
            goToNFCModule()
        } else if indexPath.row == 1 {
            photosBackupAction()
        } else if indexPath.row == 2 {
            quickBackAction()
        }
    }
    
    private func goToNFCModule () {
        if nfcMainVC == nil {
            nfcMainVC = LXNFCMainVC()
            nfcMainVC?.delegate = self
        }
        
        guard let nfcMainVC = nfcMainVC, !isPresentingNFC else {
            print("nfcMainVC instance is nil or already being presented")
            return
        }
        
        isPresentingNFC = true
        nfcMainVC.modalPresentationStyle = .fullScreen
        self.present(nfcMainVC, animated: true, completion: {
            self.isPresentingNFC = false
        })
    }
    
    func quickBackAction() {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_local()
        let guide = mmkv.bool(forKey: Module_user_local_keys.k_quick_backup_guide)
        if guide == false {
            let guide = LexarQuickBackGuideController()
            guide.startCompletion = { [weak self] in
                self?.backupAction()
                mmkv.set(true, forKey: Module_user_local_keys.k_quick_backup_guide)
            }
            guide.modalPresentationStyle = .fullScreen
            self.present(guide, animated: true)
        } else {
            backupAction()
        }
    }
    
    func backupAction() {        
        if quickBack == nil {
            quickBack = LexarQuickBackController()
            quickBack?.delegate = self
        }
        
        guard let quickBack = quickBack, !isPresentingQuickBack else {
            print("photoBack instance is nil or already being presented")
            return
        }
        
        isPresentingQuickBack = true
        quickBack.modalPresentationStyle = .fullScreen
        self.present(quickBack, animated: true, completion: {
            self.isPresentingQuickBack = false
        })
        
    }
    
    func photosBackupAction() {
        if photoBack == nil {
            photoBack = LXAlbumBackupVC()
            photoBack?.delegate = self
        }
        
        guard let photoBack = photoBack, !isPresentingPhotoBack else {
            print("photoBack instance is nil or already being presented")
            return
        }
        
        // TODO:Comic 开启备份前需要做一些reset操作,因为之前可能是从cancelling状态过来的，这里需要注意一下
//        LXPhotoBackupManager.shared?.reset()
        LXPhotoBackupManager.releaseInstance()
        LXPhotoBackupManager.createInstance()
        
        LXPhotosAccess.releaseInstance() // 释放
        LXPhotosAccess.createInstance() // 创建
        
        isPresentingPhotoBack = true
        photoBack.modalPresentationStyle = .fullScreen
        self.present(photoBack, animated: true, completion: {
            self.isPresentingPhotoBack = false
        })
    }
    
    func didRequestCleanupPhotosBackup() {
        if let photoBack = photoBack {
            photoBack.delegate = nil
            photoBack.dismiss(animated: true, completion: {
                self.photoBack = nil
            })
        }
    }
    
    // MARK: - LexarQuickBackControllerDelegate
    func didRequestCleanupQuickBackup() {
        if let quickBack = quickBack {
            quickBack.delegate = nil
            quickBack.dismiss(animated: false, completion: {
                self.quickBack = nil
            })
        }
    }
    
    // MARK: - LXNFCMainVCDelegate
    func didRequestCleanupNFCModule() {
        if let nfcMainVC = nfcMainVC {
            nfcMainVC.delegate = nil
            nfcMainVC.dismiss(animated: false, completion: {
                self.nfcMainVC = nil
            })
        }
    }
}
