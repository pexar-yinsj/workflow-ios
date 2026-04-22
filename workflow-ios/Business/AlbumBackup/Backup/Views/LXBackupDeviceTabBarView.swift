//
//  LXBackupDeviceTabBarView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 3/24/26.
//

import Foundation
import UIKit

final class LXBackupDeviceTabBarView: UIView {
    var didSelectPhone: ((LXPhoneRecord, Int) -> Void)?

    private(set) var items: [LXPhoneRecord] = []
    private var selectedIndex: Int = 0

    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.minimumInteritemSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: 4, left: 24, bottom: 12, right: 24)

        let view = UICollectionView(frame: .zero, collectionViewLayout: layout)
        view.backgroundColor = getLexarColor(type: .color_background0)
        view.showsHorizontalScrollIndicator = false
        view.alwaysBounceHorizontal = true
        view.dataSource = self
        view.delegate = self
        view.register(LXBackupDeviceTabCell.self, forCellWithReuseIdentifier: LXBackupDeviceTabCell.reuseID)
        return view
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = getLexarColor(type: .color_background0)
        clipsToBounds = true

        addSubview(collectionView)
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updatePhones(_ items: [LXPhoneRecord], selectedIndex: Int = 0) {
        self.items = items
        self.selectedIndex = max(0, min(selectedIndex, max(0, items.count - 1)))
        collectionView.reloadData()

        guard !items.isEmpty else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.items.indices.contains(self.selectedIndex) else { return }
            let indexPath = IndexPath(item: self.selectedIndex, section: 0)
            self.collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
            self.scrollToSelected(animated: false)
        }
    }

    func selectPhone(at index: Int, animated: Bool = true) {
        guard items.indices.contains(index) else { return }
        selectedIndex = index
        collectionView.reloadData()

        let indexPath = IndexPath(item: index, section: 0)
        collectionView.selectItem(at: indexPath, animated: animated, scrollPosition: [])
        scrollToSelected(animated: animated)
    }

    private func scrollToSelected(animated: Bool) {
        guard items.indices.contains(selectedIndex) else { return }
        let indexPath = IndexPath(item: selectedIndex, section: 0)
        collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: animated)
    }

    private func displayTitle(for record: LXPhoneRecord) -> String {
        if record.uniqueDeviceId == UIDevice.persistentVendorID {
            return record.modelName + " (" + "app_album_this_device".lx_localized() + ")"
        }
        return record.modelName
    }

    private func indexOfCurrentPhone(in items: [LXPhoneRecord]) -> Int {
        items.firstIndex(where: { $0.uniqueDeviceId == UIDevice.persistentVendorID }) ?? 0
    }

    func reloadFromDAO() {
        let phones = LXPhoneInfoDAO.shared.fetchAllPhones()
        let selected = indexOfCurrentPhone(in: phones)
        updatePhones(phones, selectedIndex: selected)
    }
}

extension LXBackupDeviceTabBarView: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let record = items[indexPath.item]
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LXBackupDeviceTabCell.reuseID, for: indexPath) as! LXBackupDeviceTabCell
        cell.configure(with: record, isSelected: indexPath.item == selectedIndex)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard items.indices.contains(indexPath.item) else { return }
        selectedIndex = indexPath.item
        collectionView.reloadData()
        scrollToSelected(animated: true)
        didSelectPhone?(items[indexPath.item], indexPath.item)
    }

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let title = displayTitle(for: items[indexPath.item]) as NSString
        let font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        let textWidth = ceil(title.size(withAttributes: [.font: font]).width)
        let width = max(92, textWidth + 36)
        return CGSize(width: width, height: 36)
    }
}
