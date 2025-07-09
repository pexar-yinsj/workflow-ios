//
//  LXAlbumBackupSettingVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/15.
//
import UIKit

class LXAlbumBackupSettingVC: LXBaseViewController ,LXAlbumBackupSetupViewDelegate{

    private var initialSetupView: LXAlbumBackupSetupView?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        titleView.leftBarType = .l_back_title
        titleView.title = "app_album_backup_setup".lx_localized()
        titleView.rightBarType = .r_none
    
        // Back button action in title view
        titleView.backClosure = { [weak self] in
            self?.dismiss(animated: true)
        }

        // Set up the LXAlbumBackupSetupView below the titleView
        setupInitialSetupView()
    }
    
    deinit {
       print(message: "[deinit]--LXAlbumBackupSettingVC")
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // 将备份规则存储到本地
        LXAlbumBackupSetManager.shared.saveAlbumBackupSetToLocal()
    }
    
    // Method to set up LXAlbumBackupSetupView
    private func setupInitialSetupView() {
        initialSetupView = LXAlbumBackupSetupView(pageSource: .settingPage)
        initialSetupView?.delegate = self  // Set the delegate to self
        initialSetupView?.translatesAutoresizingMaskIntoConstraints = false

        // Closure to handle removal of the view
        initialSetupView?.closeClosure = { [weak self] in
            self?.initialSetupView?.removeFromSuperview()
        }

        guard let setupView = initialSetupView else { return }
        view.addSubview(setupView)

        // Set constraints to position it below titleView and fill the remaining space
        NSLayoutConstraint.activate([
            setupView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            setupView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            setupView.topAnchor.constraint(equalTo: self.titleView.bottomAnchor), // Positioned below titleView
            setupView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor) // Fill the remaining space
        ])
    }

    // Delegate method to handle successful setup
    func setupDidFinishSuccessfully() {
        print("Setup finished successfully.")
        dismiss(animated: true)
    }
    
    func setupDidFetchNoUnbackedMediaItems() {
        print("setupDidFetchNoUnbackedMediaItems 这里不用实现")
    }
    
    func reloadDataSourceForSystemAlbum()
    {
        print("reloadDataSourceForSystemAlbum 这里不用实现")
    }
}
