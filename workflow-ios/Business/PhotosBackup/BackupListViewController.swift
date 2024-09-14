//
//  BackupListViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/14.
//

import UIKit

class BackupListViewController: LexarViewController {
    
    var mediaItems: [MediaItem] = []
    var desUrl: URL = URL(string: "-")!
    
    var backupstatus: BackupState = .unknown
    
    private let statusView = PhotosBackupStatusView()
    
    private var collectionView: UICollectionView!
    
    private let itemSize = CGSizeMake(floor((kScreenWidth - 24 * 2 - 2 * 3) / 4), floor((kScreenWidth - 24 * 2 - 2 * 3) / 4))

    override func viewDidLoad() {
        super.viewDidLoad()

        createSubViews()
    }
    
    private func createSubViews() {
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back_title
        titleView.title = "Backup List"
        view.addSubview(titleView)
        
        setupStatusView()
        
        setupCollectionView()
        
    }
    
    /// 设置备份状态栏视图
    private func setupStatusView() {
        view.addSubview(statusView)
        statusView.snp.makeConstraints { make in
            make.top.equalTo(titleView.snp.bottom).offset(24)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        statusView.statusViewActionClosure = { status in
            print(message: "statusView did clicked")
        }
        statusView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        statusView.configure(with: backupstatus)
    }
    
    private func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.sectionHeadersPinToVisibleBounds = true
        layout.scrollDirection = .vertical
        layout.minimumInteritemSpacing = 2
        layout.minimumLineSpacing = 2
        layout.headerReferenceSize = CGSize(width: kScreenWidth, height: 44)
        layout.itemSize = itemSize
        layout.sectionInset = UIEdgeInsets(top: 8, left: 24, bottom: 0, right: 24)
        
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = getLexarColor(type: .color_background0)
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.register(MediaCell.self, forCellWithReuseIdentifier: "MediaCell")
        collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
        
        view.addSubview(collectionView)
        collectionView.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.top.equalTo(statusView.snp.bottom).offset(16)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom)
        }
    }
}

extension BackupListViewController: UICollectionViewDataSource {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mediaItems.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "MediaCell", for: indexPath) as! MediaCell
        let mediaItem = mediaItems[indexPath.item]
        cell.backuplist = true
        cell.configure(listType: .phone, mediaItem: mediaItem, targetSize: itemSize, desUrl: desUrl)
        
        return cell
    }
}

extension BackupListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        // TODO 预览页面跳转
    }
}
