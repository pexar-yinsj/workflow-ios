//
//  LexarSelectPhotosView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit
import Photos



class LexarSelectPhotosView: UIView, UICollectionViewDataSource, UICollectionViewDelegate {
    
    var albumsWithAssets: [Album] = []
    
    private let itemSize = floor((kScreenWidth - (22 + 24) * 2 ) / 3)
    
    private lazy var desLabel: UILabel = {
        let label = UILabel()
        label.text = "Select the albums you want to back up"
        label.textColor = getLexarColor(type: .color_text0)
        label.font = getLexarFont(type: .font_body_semibold2)
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: itemSize, height: itemSize+54)
        layout.sectionInset = UIEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)
        layout.minimumInteritemSpacing = 22
        layout.minimumLineSpacing = 20

        collectionView = UICollectionView(frame: CGRectZero, collectionViewLayout: layout)
        collectionView.dataSource = self
        collectionView.delegate = self

        // 注册单元格
        collectionView.register(AlbumItem.self, forCellWithReuseIdentifier: "AlbumItem")
        
        // 注册头部视图
        collectionView.register(AlbumHeader.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "AlbumHeader")

        return collectionView
    }()
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
        requestPhotoLibraryAccess { [self] granted in
            if granted {
                // 获取所有相册及图片
                albumsWithAssets = loadAlbums()
                DispatchQueue.main.async {
                    self.collectionView.reloadData()
                }
            } else {
                print("没有访问相册的权限")
            }
        }
    }
    
    private func createSubViews() {
        addSubview(desLabel)
        addSubview(collectionView)
        
        desLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(32)
        }
        
        collectionView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(desLabel.snp.bottom).offset(26)
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "AlbumItem", for: indexPath) as! AlbumItem
        let album = albumsWithAssets[indexPath.row]
        if let lastAsset = album.assets.first {
            getImage(from: lastAsset) { image in
                DispatchQueue.main.async {
                    if let img = image {
                        cell.configure(with: img, title: album.title, subtitle: String(album.assets.count))
                    }
                }
            }
        }
        
        return cell
    }
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return albumsWithAssets.count
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForHeaderInSection section: Int) -> CGSize {
        return CGSize(width: kScreenWidth, height: 100)
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        if kind == UICollectionView.elementKindSectionHeader {
            let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "AlbumHeader", for: indexPath) as! AlbumHeader
            // 配置 header
            header.titleLabel.text = "Albums"
//            header.select.setTitle("Select All", for: .normal)
            return header
        }
        return UICollectionReusableView()
    }
    
    
    
    func getImage(from asset: PHAsset, completion: @escaping (UIImage?) -> Void) {
        let imageManager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.isSynchronous = true
        
        imageManager.requestImage(for: asset, targetSize: CGSize(width: itemSize, height: itemSize), contentMode: .aspectFill, options: options) { image, _ in
            completion(image)
        }
    }
    
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
} 
