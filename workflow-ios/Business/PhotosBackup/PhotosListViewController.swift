//
//  PhotosListViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/4.
//

import UIKit
import Photos

enum PhotosListType : Int {
    case drive
    case phone
}

class PhotosListViewController: LexarViewController {
    
    public var listType: PhotosListType = .drive
    
    var desUrl: URL!
    var albums: [Album] = []
    
    var mediaItems: [MediaItem] = []
    var mediaSections: [MediaSection] = []
    
    private var itemSize = floor((kScreenWidth - (22 + 24) * 2 ) / 3)

    var collectionView: UICollectionView!
    
    private let fileManager = FileManager.default
    
    override func viewDidLoad() {
        super.viewDidLoad()

        createSubViews()
    }
    
    private func createSubViews() {
        titleView.isHidden = true
        
        setupScrollViewAndCollectionView()
        
        loadData()
    }
    
    private func loadData() {
        mediaItems = []
        mediaSections = []
        
        if listType == .drive {
            if desUrl.startAccessingSecurityScopedResource() {
                defer {
                    desUrl.stopAccessingSecurityScopedResource()
                }
                loadMediaFromDisk(url: desUrl)
                mediaSections = groupMediaByDate(mediaItems)
                collectionView.reloadData()
            }
        }
        
        if listType == .phone {
            loadMediaFromPhone()
            mediaSections = groupMediaByDate(mediaItems)
            collectionView.reloadData()
        }
    }
    
    private func setupScrollViewAndCollectionView() {
        
        let layout_drive = UICollectionViewFlowLayout()
        layout_drive.sectionHeadersPinToVisibleBounds = true  // 如果你想固定头部
        layout_drive.scrollDirection = .vertical
        layout_drive.minimumInteritemSpacing = 22
        layout_drive.minimumLineSpacing = 20
        layout_drive.headerReferenceSize = CGSize(width: kScreenWidth, height: 34)
        layout_drive.itemSize = CGSizeMake(itemSize, itemSize)
        layout_drive.sectionInset = UIEdgeInsets(top: 16, left: 24, bottom: 10, right: 24)
        
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout_drive)
        collectionView.backgroundColor = getLexarColor(type: .color_background0)
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.register(MediaCell.self, forCellWithReuseIdentifier: "MediaCell_drive")
        collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
        
        view.addSubview(collectionView)
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
//            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom)
        }
    }

}

extension PhotosListViewController: UICollectionViewDataSource {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return mediaSections.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mediaSections[section].items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "MediaCell_drive", for: indexPath) as! MediaCell
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        
        if listType == .drive {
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
        }
        
        if listType == .phone {
            if let asset = mediaItem.asset {
                getImage(from: asset, targetSize: CGSize(width: itemSize, height: itemSize)) { img in
                    runOnMainThread {
                        cell.imageView.image = img
                    }
                }
            }
        }
        
        cell.selectionIndicator.isHidden = !mediaItem.isSelected
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        if kind == UICollectionView.elementKindSectionHeader {
            let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "MediaHeaderView", for: indexPath) as! MediaHeaderView
            header.titleLabel.text = mediaSections[indexPath.section].title
            return header
        }
        print(message: "UICollectionReusableView ---------")
        return UICollectionReusableView()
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
                            mediaItems.append(mediaItem)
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
                mediaItems.append(mediaItem)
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
    
    func isMediaFile(_ fileURL: URL) -> Bool {
        let fileExtension = fileURL.pathExtension.lowercased()
        return ["jpg", "jpeg", "png", "mp4", "mov"].contains(fileExtension)
    }
    
    func getCreationDate(from fileURL: URL) -> Date {
        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        return attributes?[.creationDate] as? Date ?? Date()
    }
}

extension PhotosListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        var mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        mediaItem.isSelected.toggle()
        mediaSections[indexPath.section].items[indexPath.item] = mediaItem
        collectionView.reloadItems(at: [indexPath])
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

class MediaCell: UICollectionViewCell {
    var imageView: UIImageView!
    var selectionIndicator: UIView!
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = getLexarColor(type: .color_background0)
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

