//
//  PhotosBackupViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/22.
//

import UIKit
import Photos

class PhotosBackupViewController: LexarViewController {
    
    var isStale: Bool = false // 存储的 url 是否过期
    
    var desUrl: URL!
    var albums: [Album] = []
    
    var disconnectView = PhotosBackupNotConnectView()
    
    let connectView = UIView()
    
    let statusView = PhotosBackupStatusView()
    
    var scrollView = UIScrollView()
    var collectionView_drive: UICollectionView!
    var collectionView_phone: UICollectionView!
    
    var mediaItems_drive: [MediaItem] = []
    var mediaSections_drive: [MediaSection] = []
    
    var mediaItems_phone: [MediaItem] = []
    var mediaSections_phone: [MediaSection] = []
    
    private let itemSize = floor((kScreenWidth - (22 + 24) * 2 ) / 3)
    
    let fileManager = FileManager.default

    override func viewDidLoad() {
        super.viewDidLoad()
        
        createSubViews()
    }
    
    func createSubViews() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "Photos Backup"
        view.addSubview(titleView)
        
        view.addSubview(disconnectView)
        disconnectView.diskConnectedClosure = { 
            
        }
        disconnectView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
        }
        
        view.addSubview(connectView)
        connectView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
        }
        
        connectView.addSubview(statusView)
        statusView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(24)
        }
        
        //  TODO 假装在变化
        statusView.configure(with: .newItemsChecking)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.statusView.configure(with: .itemsToBackUp(itemCount: 100))
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                self.statusView.configure(with: .backingUp(itemsLeft: 33))
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self.statusView.configure(with: .itemsRemaining(itemCount: 43))
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self.statusView.configure(with: .noNewItems)
                        
                    }
                }
            }
        }
        connectView.addSubview(scrollView)
        scrollView.isPagingEnabled = true
        scrollView.delegate = self
        scrollView.bounces = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(statusView.snp.bottom)
        }
        
        setupCollectionView()
        
        DispatchQueue.main.async {
            let contentWidth = self.view.frame.width * 2
            let contentHeight = kScreenHeight - self.titleView.frame.height - kUIStatusBarHeight
            self.scrollView.contentSize = CGSize(width: contentWidth, height: contentHeight)
        }
        
        connectStatusChange(isStale: isStale)
    }
    
    private func setupCollectionView() {
        let layout_drive = UICollectionViewFlowLayout()
        layout_drive.sectionHeadersPinToVisibleBounds = true  // 如果你想固定头部
        layout_drive.scrollDirection = .vertical
        layout_drive.minimumInteritemSpacing = 22
        layout_drive.minimumLineSpacing = 20
        layout_drive.headerReferenceSize = CGSize(width: kScreenWidth, height: 34)
        layout_drive.itemSize = CGSizeMake(itemSize, itemSize)
        layout_drive.sectionInset = UIEdgeInsets(top: 16, left: 24, bottom: 10, right: 24)
        
        let layout_phone = UICollectionViewFlowLayout()
        layout_phone.sectionHeadersPinToVisibleBounds = true  // 如果你想固定头部
        layout_phone.scrollDirection = .vertical
        layout_phone.minimumInteritemSpacing = 22
        layout_phone.minimumLineSpacing = 20
        layout_phone.headerReferenceSize = CGSize(width: kScreenWidth, height: 34)
        layout_phone.itemSize = CGSizeMake(itemSize, itemSize)
        layout_phone.sectionInset = UIEdgeInsets(top: 16, left: 24, bottom: 10, right: 24)
        
        collectionView_drive = UICollectionView(frame: .zero, collectionViewLayout: layout_drive)
        collectionView_drive.dataSource = self
        collectionView_drive.delegate = self
        collectionView_drive.register(MediaCell.self, forCellWithReuseIdentifier: "MediaCell_drive")
        collectionView_drive.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView_drive")
        
        scrollView.addSubview(collectionView_drive)
        collectionView_drive.snp.makeConstraints { make in
            make.left.top.bottom.equalToSuperview()
            make.width.equalTo(view.snp.width)
            make.height.equalToSuperview()
        }
        
        collectionView_phone = UICollectionView(frame: .zero, collectionViewLayout: layout_phone)
        collectionView_phone.dataSource = self
        collectionView_phone.delegate = self
        collectionView_phone.register(MediaCell.self, forCellWithReuseIdentifier: "MediaCell_phone")
        collectionView_phone.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView_phone")
        
        scrollView.addSubview(collectionView_phone)
        collectionView_phone.snp.makeConstraints { make in
            make.left.equalTo(collectionView_drive.snp.right)
            make.top.bottom.equalToSuperview()
            make.width.equalTo(view.snp.width)
            make.height.equalToSuperview()
        }
    }
    
    func loadMediaFromDisk(url: URL) {
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            for file in fileURLs {
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        // 如果是目录，递归扫描
                        loadMediaFromDisk(url: file)
                    } else {
                        if isMediaFile(file) {
                            let creationDate = getCreationDate(from: file)
                            let mediaItem = MediaItem(asset: PHAsset(), imgUrl: file, creationDate: creationDate)
                            mediaItems_drive.append(mediaItem)
                        }
                    }
                }
            }
            
        } catch  {
            print("Failed to load files from USB: \(error.localizedDescription)")
        }
    }
    
    func loadMediaFromPhone() {
        for album in albums {
            guard let assetCollection = fetchAlbum(with: album.localIdentifier) else { return }
            let assets = fetchAssets(in: assetCollection)
            for item in assets {
                let mediaItem = MediaItem(asset: item, imgUrl: URL(string: "-"), creationDate: item.creationDate ?? Date())
                mediaItems_phone.append(mediaItem)
            }
        }
    }
    
    func groupMediaByDate(_ mediaItems: [MediaItem]) -> [MediaSection] {
        let groupedDict = Dictionary(grouping: mediaItems) { (item) -> String in
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: item.creationDate)
        }
        
        return groupedDict.map { MediaSection(title: $0.key, items: $0.value) }.sorted { $0.title > $1.title }
    }
    
    private func connectStatusChange(isStale: Bool) {
        if isStale {
            view.bringSubviewToFront(disconnectView)
        } else {
            view.bringSubviewToFront(scrollView)
            
            if desUrl.startAccessingSecurityScopedResource() {
                defer {
                    desUrl.stopAccessingSecurityScopedResource()
                }
                loadMediaFromDisk(url: desUrl)
                mediaSections_drive = groupMediaByDate(mediaItems_drive)
                collectionView_drive.reloadData()
            }
            
            loadMediaFromPhone()
            mediaSections_phone = groupMediaByDate(mediaItems_phone)
            collectionView_phone.reloadData()
            
        }
    }
    
    func isMediaFile(_ fileURL: URL) -> Bool {
        let fileExtension = fileURL.pathExtension.lowercased()
        return ["jpg", "jpeg", "png", "mp4", "mov"].contains(fileExtension)
    }
    
    func getCreationDate(from fileURL: URL) -> Date {
        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        return attributes?[.creationDate] as? Date ?? Date()
    }
    
}

extension PhotosBackupViewController: UICollectionViewDataSource {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        if collectionView == collectionView_drive {
            return mediaSections_drive.count
        }
        return mediaSections_phone.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if collectionView == collectionView_drive {
            return mediaSections_drive[section].items.count
        }
        return mediaSections_phone[section].items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if collectionView == collectionView_drive {
            let cell = collectionView_drive.dequeueReusableCell(withReuseIdentifier: "MediaCell_drive", for: indexPath) as! MediaCell
            let mediaItem = mediaSections_drive[indexPath.section].items[indexPath.item]
            if desUrl.startAccessingSecurityScopedResource() {
                do {
                    if let url = mediaItem.imgUrl {
                        let imageData = try Data(contentsOf: url)
                        runOnMainThread {
                            if let img = UIImage(data: imageData) {
                                cell.imageView.image = img
                            }
                        }
                    }
                } catch {
                    print(message: "cell \(error.localizedDescription)")
                }
            }
            cell.selectionIndicator.isHidden = !mediaItem.isSelected
            return cell
        } else if collectionView == collectionView_phone {
            let cell = collectionView_phone.dequeueReusableCell(withReuseIdentifier: "MediaCell_phone", for: indexPath) as! MediaCell
            let mediaItem = mediaSections_phone[indexPath.section].items[indexPath.item]
            if let asset = mediaItem.asset {
                getImage(from: asset, targetSize: CGSize(width: itemSize, height: itemSize)) { img in
                    runOnMainThread {
                        cell.imageView.image = img
                        print(message: img)
                    }
                }
            }
            cell.selectionIndicator.isHidden = !mediaItem.isSelected
            return cell
        }
        
        return UICollectionViewCell()
    }
    
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        
        if collectionView == collectionView_drive {
            if kind == UICollectionView.elementKindSectionHeader {
                let header = collectionView_drive.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "MediaHeaderView_drive", for: indexPath) as! MediaHeaderView
                header.titleLabel.text = mediaSections_drive[indexPath.section].title
                return header
            }
        } else {
            if kind == UICollectionView.elementKindSectionHeader {
                let header = collectionView_phone.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "MediaHeaderView_phone", for: indexPath) as! MediaHeaderView
                header.titleLabel.text = mediaSections_phone[indexPath.section].title
                return header
            }
        }
        return UICollectionReusableView()
    }
    

}

extension PhotosBackupViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView == collectionView_drive {
            var mediaItem = mediaSections_drive[indexPath.section].items[indexPath.item]
            mediaItem.isSelected.toggle()
            mediaSections_drive[indexPath.section].items[indexPath.item] = mediaItem
            collectionView_drive.reloadItems(at: [indexPath])
        } else {
            var mediaItem = mediaSections_phone[indexPath.section].items[indexPath.item]
            mediaItem.isSelected.toggle()
            mediaSections_phone[indexPath.section].items[indexPath.item] = mediaItem
            collectionView_phone.reloadItems(at: [indexPath])
        }
    }
    
//    func selectAllItems() {
//        for sectionIndex in mediaSections_drive.indices {
//            for itemIndex in mediaSections_drive[sectionIndex].items.indices {
//                mediaSections_drive[sectionIndex].items[itemIndex].isSelected = true
//            }
//        }
//        collectionView_drive.reloadData()
//    }
//    
//    func deselectAllItems() {
//        for sectionIndex in mediaSections_drive.indices {
//            for itemIndex in mediaSections_drive[sectionIndex].items.indices {
//                mediaSections_drive[sectionIndex].items[itemIndex].isSelected = false
//            }
//        }
//        collectionView_drive.reloadData()
//    }
}

extension PhotosBackupViewController: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
//        print(message: "\(scrollView.contentOffset)")
    }
}

class MediaCell: UICollectionViewCell {
    var imageView: UIImageView!
    var selectionIndicator: UIView!
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        imageView = UIImageView(frame: contentView.bounds)
        contentView.addSubview(imageView)
        imageView.layer.cornerRadius = 8
        
        selectionIndicator = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
        selectionIndicator.backgroundColor = .blue
        selectionIndicator.isHidden = true
        contentView.addSubview(selectionIndicator)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}

class MediaHeaderView: UICollectionReusableView {
    var titleLabel: UILabel!
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        titleLabel = UILabel(frame: bounds)
        titleLabel.font = UIFont.boldSystemFont(ofSize: 16)
        addSubview(titleLabel)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

