//
//  LXHomePageVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/17.
//

import UIKit

extension Notification.Name {
    static let backupProgressUpdated = Notification.Name("backupProgressUpdated")
    static let preBackupCompletionUpdated = Notification.Name("preBackupCompletionUpdated")
    static let backupCompleted = Notification.Name("backupCompleted")
    static let backupFailed = Notification.Name("backupFailed")
    static let LXSSDMediaUpdated = Notification.Name("LXSSDMediaUpdated")
    static let LXPhoneMediaUpdated = Notification.Name("LXPhoneMediaUpdated")
    static let changebackupDrive = Notification.Name("changebackupDrive")
}

class LXHomePageVC: LexarViewController, UITableViewDelegate, UITableViewDataSource, PhotosBackupViewControllerDelegate, LexarQuickBackControllerDelegate {
    
    var quickBack: LexarQuickBackController?
    private var isPresentingQuickBack: Bool = false
    
    var photoBack: PhotosBackupViewController?
    private var isPresentingPhotoBack: Bool = false
    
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
        return 2 // Two options: Photo Backup and Quick Offload
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: LXHomePageTableViewCell.identifier, for: indexPath) as? LXHomePageTableViewCell else {
            return UITableViewCell()
        }
        
        if indexPath.row == 0 {
            cell.configure(with: UIImage(named: "photo_backup"), title: "Photo Backup", description: "Securely back up all phone photos and videos to the external disk")
        } else if indexPath.row == 1 {
            cell.configure(with: UIImage(named: "quick_offload"), title: "Quick Offload", description: "Secure data offloads for reliable and efficient backups")
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.row == 0 {
            photosBackupAction()
        } else if indexPath.row == 1 {
            quickBackAction()
        }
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
//        let quickBack = LexarQuickBackController()
//        quickBack.modalPresentationStyle = .fullScreen
//        self.present(quickBack, animated: true)
        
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
            photoBack = PhotosBackupViewController()
            photoBack?.delegate = self
        }
        
        guard let photoBack = photoBack, !isPresentingPhotoBack else {
            print("photoBack instance is nil or already being presented")
            return
        }
        
        isPresentingPhotoBack = true
        photoBack.modalPresentationStyle = .fullScreen
        self.present(photoBack, animated: true, completion: {
            self.isPresentingPhotoBack = false
        })
    }
    
    func didRequestCleanupPhotosBackup() {
        if let photoBack = photoBack {
            photoBack.delegate = nil
            photoBack.dismiss(animated: false, completion: {
                print("[PhotosBackupViewController] --[didRequestCleanupPhotosBackup]")
                self.photoBack = nil
            })
        }
    }
    
    // MARK:-- LexarQuickBackControllerDelegate
    func didRequestCleanupQuickBackup() {
        if let quickBack = quickBack {
            quickBack.delegate = nil
            quickBack.dismiss(animated: false, completion: {
                print("[PhotosBackupViewController] --[didRequestCleanupQuickBackup]")
                self.quickBack = nil
            })
        }
    }
}
