////
////  PhotoViewController.swift
////  workflow-ios
////
////  Created by jasper.zang on 2024/8/22.
////
//
//import UIKit
//import Photos
//
//class PhotoViewController: LexarViewController, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
//
//    var collectionView: UICollectionView!
//    var album: Album?  // 用于存储传递过来的相册
//
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        
//        titleView.leftBarType = .l_back_title
//        titleView.rightBarType = .r_exit
//        
//        setupCollectionView()
//    }
//
//    func setupCollectionView() {
//        let layout = UICollectionViewFlowLayout()
//        let itemSize = (self.view.bounds.width - 40) / 3  // 每行三个图片
//        layout.itemSize = CGSize(width: itemSize, height: itemSize)
//        layout.minimumInteritemSpacing = 10
//        layout.minimumLineSpacing = 10
//
//        collectionView = UICollectionView(frame: CGRectZero, collectionViewLayout: layout)
//        collectionView.backgroundColor = .white
//        collectionView.dataSource = self
//        collectionView.delegate = self
//
//        // 注册单元格
//        collectionView.register(AlbumItem.self, forCellWithReuseIdentifier: "AlbumItem")
//        self.view.addSubview(collectionView)
//        collectionView.snp.makeConstraints { make in
//            make.left.right.bottom.equalTo(0)
//            make.top.equalTo(titleView.snp.bottom).offset(12)
//        }
//    }
//
//    // UICollectionViewDataSource
//
//    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
//        return album?.assets.count ?? 0
//    }
//
//    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
//        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "AlbumItem", for: indexPath) as! AlbumItem
//        if let asset = album?.assets[indexPath.row] {
//            getImage(from: asset) { image in
//                DispatchQueue.main.async {
////                    cell.imageView.image = image
//                }
//            }
//        }
//        return cell
//    }
//    
//    func getImage(from asset: PHAsset, completion: @escaping (UIImage?) -> Void) {
//        let imageManager = PHImageManager.default()
//        let options = PHImageRequestOptions()
//        options.isSynchronous = true
//        
//        imageManager.requestImage(for: asset, targetSize: CGSize(width: 100, height: 100), contentMode: .aspectFill, options: options) { image, _ in
//            completion(image)
//        }
//    }
//}
