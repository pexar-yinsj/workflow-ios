//
//  AlbumCollectionViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/22.
//

import UIKit
import Photos

struct Album {
    let title: String
    let assets: [PHAsset]
}

class AlbumCollectionViewController: LexarViewController, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    var collectionView: UICollectionView!
    var albumsWithAssets: [Album] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_exit
        
        setupCollectionView()
        requestPhotoLibraryAccess { granted in
            if granted {
                // 获取所有相册及图片
                self.loadAlbums()
                DispatchQueue.main.async {
                    self.collectionView.reloadData()
                }
            } else {
                print("没有访问相册的权限")
            }
        }
    }

    func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        let itemSize = (self.view.bounds.width - 40) / 3  // 每行三个相册
        layout.itemSize = CGSize(width: itemSize, height: itemSize)
        layout.minimumInteritemSpacing = 10
        layout.minimumLineSpacing = 10

        collectionView = UICollectionView(frame: CGRectZero, collectionViewLayout: layout)
        collectionView.backgroundColor = .white
        collectionView.dataSource = self
        collectionView.delegate = self

        // 注册单元格
        collectionView.register(PhotoCell.self, forCellWithReuseIdentifier: "PhotoCell")
        
        // 注册头部视图
        collectionView.register(AlbumHeader.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "Header")

        self.view.addSubview(collectionView)
        collectionView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(12)
        }
    }

    func loadAlbums() {
        let albums = fetchAllAlbums()
        for album in albums {
            let assets = fetchAssets(in: album)
            let albumData = Album(title: album.localizedTitle ?? "无标题", assets: assets)
            albumsWithAssets.append(albumData)
        }
    }
    
    func requestPhotoLibraryAccess(completion: @escaping (Bool) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus()
        
        if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization { newStatus in
                completion(newStatus == .authorized)
            }
        } else {
            completion(status == .authorized)
        }
    }
    
    func fetchAllAlbums() -> [PHAssetCollection] {
        var albums: [PHAssetCollection] = []
        
        let smartAlbums = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .albumRegular, options: nil)
        smartAlbums.enumerateObjects { collection, _, _ in
            albums.append(collection)
        }
        
        let userAlbums = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: nil)
        userAlbums.enumerateObjects { collection, _, _ in
            albums.append(collection)
        }
        
        return albums
    }
    
    func fetchAssets(in collection: PHAssetCollection) -> [PHAsset] {
        var assets: [PHAsset] = []
        
        let fetchResult = PHAsset.fetchAssets(in: collection, options: nil)
        fetchResult.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }
        
        return assets
    }
    
    // UICollectionViewDataSource
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1  // 只有一个 section，显示所有相册
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return albumsWithAssets.count  // 返回相册的数量
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "PhotoCell", for: indexPath) as! PhotoCell
        
        let album = albumsWithAssets[indexPath.row]
        
        cell.title.text = album.title
        // 获取相册中的最后一张图片作为封面
        if let lastAsset = album.assets.last {
            getImage(from: lastAsset) { image in
                DispatchQueue.main.async {
                    cell.imageView.image = image
                }
            }
        }
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let album = albumsWithAssets[indexPath.row]
        let photoViewController = PhotoViewController()
        photoViewController.album = album  // 传递选中的相册
        photoViewController.modalPresentationStyle = .fullScreen
        self.present(photoViewController, animated: true)
    }

    // UICollectionViewDelegateFlowLayout
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForHeaderInSection section: Int) -> CGSize {
        return CGSize(width: collectionView.bounds.width, height: 40)
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "Header", for: indexPath) as! AlbumHeader
        header.titleLabel.text = ""//albumsWithAssets[indexPath.section].title
        return header
    }
    
    func getImage(from asset: PHAsset, completion: @escaping (UIImage?) -> Void) {
        let imageManager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.isSynchronous = true
        
        imageManager.requestImage(for: asset, targetSize: CGSize(width: 100, height: 100), contentMode: .aspectFill, options: options) { image, _ in
            completion(image)
        }
    }
}

class PhotoCell: UICollectionViewCell {
    var imageView: UIImageView!
    var title : UILabel!
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        imageView = UIImageView(frame: self.contentView.bounds)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        self.contentView.addSubview(imageView)
        
        title = UILabel()
        title.font = getLexarFont(type: .font_body_semibold3)
        title.textColor = getLexarColor(type: .color_text0)
        self.contentView.addSubview(title)
        
        imageView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        title.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.height.equalTo(22)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

class AlbumHeader: UICollectionReusableView {
    var titleLabel: UILabel!
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        titleLabel = UILabel(frame: self.bounds)
        titleLabel.font = UIFont.boldSystemFont(ofSize: 16)
        self.addSubview(titleLabel)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
