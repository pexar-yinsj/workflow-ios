//
//  UICollectionView+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/1/8.
//

extension UICollectionView {
    /// 获取 UICollectionView 对应 start IndexPath 至 end IndexPath 之间所有的 items 并通过数组返回
    /// 注意 IndexPath 包含 section 下标和 item 下标
//    func indexPathsInRange(
//        collectionView: UICollectionView,
//        from start: IndexPath,
//        to end: IndexPath
//    ) -> [IndexPath] {
//        
//        var result: [IndexPath] = []
//        
//        /// 保证在主线程读取 item 数量
//        func safeNumberOfItems(in section: Int) -> Int {
//            if Thread.isMainThread {
//                return collectionView.numberOfItems(inSection: section)
//            } else {
//                var count = 0
//                DispatchQueue.main.sync {
//                    count = collectionView.numberOfItems(inSection: section)
//                }
//                return count
//            }
//        }
//        
//        // MARK: - 统一 section 顺序（始终升序）
//        let startSection = min(start.section, end.section)
//        let endSection = max(start.section, end.section)
//        
//        for section in startSection...endSection {
//            
//            let itemCount = safeNumberOfItems(in: section)
//            if itemCount <= 0 { continue } // ✅ 防止空 section crash
//            
//            let lastIndex = itemCount - 1
//            
//            var lower = 0
//            var upper = lastIndex
//            
//            if start.section == end.section {
//                // 同一 section
//                lower = min(start.item, end.item)
//                upper = max(start.item, end.item)
//                
//            } else if section == start.section {
//                // 起始 section
//                if start.section < end.section {
//                    lower = start.item
//                    upper = lastIndex
//                } else {
//                    lower = 0
//                    upper = start.item
//                }
//                
//            } else if section == end.section {
//                // 结束 section
//                if start.section < end.section {
//                    lower = 0
//                    upper = end.item
//                } else {
//                    lower = end.item
//                    upper = lastIndex
//                }
//            }
//            
//            // ✅ 边界保护（防止越界，比如最后一行不满）
//            lower = max(0, min(lower, lastIndex))
//            upper = max(0, min(upper, lastIndex))
//            
//            // ✅ 防止非法 range（lower > upper）
//            guard lower <= upper else { continue }
//            
//            for item in lower...upper {
//                result.append(IndexPath(item: item, section: section))
//            }
//        }
//        
//        return result
//    }
    func indexPathsInRange(collectionView: UICollectionView, from start: IndexPath, to end: IndexPath) -> [IndexPath] {
        var indexPaths: [IndexPath] = []
        
        /// 确保在主线程调用 numberOfItems
        func safeNumberOfItems(in section: Int) -> Int {
            if Thread.isMainThread {
                return collectionView.numberOfItems(inSection: section)
            } else {
                var count = 0
                DispatchQueue.main.sync {
                    count = collectionView.numberOfItems(inSection: section)
                }
                return count
            }
        }
        
        // 起点和终点的比较逻辑
        let isAscending = start.section < end.section || (start.section == end.section && start.item <= end.item)
        let rangeStart = isAscending ? start : end
        let rangeEnd = isAscending ? end : start
        
        for section in rangeStart.section...rangeEnd.section {
            let startItem: Int
            let endItem: Int
            
            if section == rangeStart.section {
                startItem = rangeStart.item
            } else {
                startItem = 0
            }
            
            if section == rangeEnd.section {
                endItem = rangeEnd.item
            } else {
                endItem = safeNumberOfItems(in: section) - 1
            }
            
            for item in startItem...endItem {
                indexPaths.append(IndexPath(item: item, section: section))
            }
        }
        return isAscending ? indexPaths : indexPaths.reversed()
    }
    
    /// 获取 UICollectionView 所有 cell 的 IndexPath
    func allIndexPaths(collectionView: UICollectionView) -> [IndexPath] {
        var indexPaths: [IndexPath] = []
        let numberOfSections = collectionView.numberOfSections
        for section in 0..<numberOfSections {
            let numberOfItems = collectionView.numberOfItems(inSection: section)
            for item in 0..<numberOfItems {
                indexPaths.append(IndexPath(item: item, section: section))
            }
        }
        return indexPaths
    }
    
    /// 判断传入的 indexPath 是否在 CollectionView 的最后一行
    func isLastRow(in collectionView: UICollectionView, for indexPath: IndexPath) -> Bool {
        // 获取该 section 的总 item 数量
        let itemsInSection = collectionView.numberOfItems(inSection: indexPath.section)
        
        // 获取每行的列数 (根据布局计算)
        guard let flowLayout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout,
              let collectionViewWidth = collectionView.superview?.bounds.width else {
            print("Invalid layout or collection view width")
            return false
        }
        
        let sectionInsets = flowLayout.sectionInset
        let itemSpacing = flowLayout.minimumInteritemSpacing
        let itemSize = flowLayout.itemSize.width
        
        // 计算每行可以容纳的列数
        let availableWidth = collectionViewWidth - sectionInsets.left - sectionInsets.right
        let itemsPerRow = max(Int((availableWidth + itemSpacing) / (itemSize + itemSpacing)), 1)
        
        // 计算当前 item 所在的行
        let currentRow = indexPath.item / itemsPerRow
        
        // 计算总行数
        let totalRows = (itemsInSection + itemsPerRow - 1) / itemsPerRow
        
        // 判断是否为最后一行
        return currentRow == totalRows - 1
    }
    
    /// 获取单个 item 的行高
    func getRowHeight(collectionView: UICollectionView) -> CGFloat? {
        guard let flowLayout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout else {
            print("CollectionView is not using FlowLayout")
            return nil
        }
        
        // 行高等于 item 的高度加上行间距
        let itemHeight = flowLayout.itemSize.height
        let lineSpacing = flowLayout.minimumLineSpacing
        return itemHeight + lineSpacing
    }
}


