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
    
    // Restore 还原相关通知，待确认是否都需要TODO:Comic
    static let singleAssetRestoreStarted = Notification.Name("singleAssetRestoreStarted")
    static let batchRestoreStatusChanged = Notification.Name("batchRestoreStatusChanged")
    static let restoreCompleted = Notification.Name("restoreCompleted")
    static let restoreFailed = Notification.Name("restoreFailed")
    static let restoreCancelled = Notification.Name("restoreCancelled")
}

class LXHomePageVC: LXBaseViewController, UITableViewDelegate, UITableViewDataSource, LXAlbumBackupVCDelegate, LexarQuickBackControllerDelegate {
    
    // MARK: - UI Elements
    
    var quickBack: LexarQuickBackController?
    private var isPresentingQuickBack: Bool = false
    var photoBack: LXAlbumBackupVC?
    private var isPresentingPhotoBack: Bool = false
    private let tableView = UITableView(frame: .zero, style: .plain)
    var models: [LXModuleEnterModel?] = []
    private let headImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "homepage_head"))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // MARK: - Life Cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        initView()
        
        models = [
            LXModuleEnterModel(moduleId: LXModuleId.k_albumBackup, icon: "photo_backup",
                               title: "app_album_photo_backup_title".lx_localized(),
                               descriptionStr: "app_main_album_backup_desc".lx_localized(),
                               onTappedFunc: { [weak self] in self?.photosBackupAction() }),
            LXModuleEnterModel(moduleId: LXModuleId.k_quickBackup,
                               icon: "quick_offload",
                               title: "app_filemanager_quick_offload".lx_localized(),
                               descriptionStr: "app_main_function_tip".lx_localized(),
                               onTappedFunc: { [weak self] in self?.quickBackAction() }),
            LXModuleEnterModel(moduleId: LXModuleId.k_nfc,
                               icon: "nfc_enter",
                               title: "app_nfc_emulation_pssd_nfc_key".lx_localized(),
                               descriptionStr: "app_nfc_emulation_pssd_nfc_key_desc".lx_localized(),
                               onTappedFunc: { [weak self] in self?.onClickedNFCAction() }),
        ]
    }
    
    // MARK: - Private Methods
    
    private func initView() {
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back
        titleView.title = ""
        view.addSubview(titleView)
        view.addSubview(headImageView)
        
        headImageView.snp.makeConstraints { make in
            make.top.equalTo(view.snp.top)
            make.left.right.equalToSuperview()
            make.height.equalTo(view.snp.width).multipliedBy(332.0 / 393.0)
        }
        
        let containerView = UIView()
        containerView.backgroundColor = getLexarColor(type: .color_background0)
        
        containerView.layer.cornerRadius = 32
        containerView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        containerView.clipsToBounds = true
        view.addSubview(containerView)
        
        let headerView = UIView()
        headerView.backgroundColor = .clear
        containerView.addSubview(headerView)
        
        let footerView = UIView()
        footerView.backgroundColor = .clear
        containerView.addSubview(footerView)
        
        tableView.delegate = self
        tableView.dataSource = self
        tableView.isScrollEnabled = true
        tableView.separatorStyle = .none
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.register(LXModuleEnterCell.self, forCellReuseIdentifier: LXModuleEnterCell.identifier)
        containerView.addSubview(tableView)
        
        containerView.snp.makeConstraints { make in
            make.top.equalTo(headImageView.snp.bottom).offset(-43)
            make.left.right.bottom.equalToSuperview()
        }
        
        headerView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.equalTo(43)
        }
        
        footerView.snp.makeConstraints { make in
            make.bottom.leading.trailing.equalToSuperview()
            make.height.equalTo(99 + 32)
        }
        
        tableView.snp.makeConstraints { make in
            make.top.equalTo(headerView.snp.bottom)
            make.bottom.equalTo(footerView.snp.top)
            make.leading.trailing.equalToSuperview()
        }
    }
    
    // MARK: - TableView DataSource and Delegate Methods
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return models.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: LXModuleEnterCell.identifier, for: indexPath) as? LXModuleEnterCell,
              let model = models[indexPath.row] else {
            return UITableViewCell()
        }
        
        cell.configure(with: UIImage(named: model.icon),
                       title: model.title,
                       description: model.descriptionStr)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let model = models[indexPath.row], let tappedAction = model.onTappedFunc else { return }
        tappedAction()
    }
    
    // MARK: - Actions
    
    private func quickBackAction() {
        let mmkv = LXMMKVManager.shared.MMKV_Module_local()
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
    
    private func backupAction() {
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
    
    private func photosBackupAction() {
        if photoBack == nil {
            photoBack = LXAlbumBackupVC()
            photoBack?.delegate = self
        }
        
        guard let photoBack = photoBack, !isPresentingPhotoBack else {
            print("photoBack instance is nil or already being presented")
            return
        }
        
        // TODO:Comic 开启备份前需要做一些reset操作,因为之前可能是从cancelling状态过来的，这里需要注意一下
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
    
    private func onClickedNFCAction () {
        let nfcMainVC = LXNFCMainVC()
        let navController = LXNFCNavigationController(rootViewController: nfcMainVC)
        navController.modalPresentationStyle = .fullScreen
        navController.modalTransitionStyle = .coverVertical
        self.present(navController, animated: true, completion: {})
    }
    
    // MARK: - LXAlbumBackupVCDelegate
    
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
}
