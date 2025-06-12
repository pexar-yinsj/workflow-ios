//
//  LXClipNFCDeviceListView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

import UIKit

class LXClipNFCDeviceListView: UIView {
    
    // MARK: - Properties
    var clickedCardClosure: ((LXNFCCardModel) -> Void)?
    private var allNFCCards: [LXNFCCardModel]?
    
    // MARK: - UI Elements
    
    // card list tableview
    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .plain)
        tableView.register(LXClipNFCCardCell.self, forCellReuseIdentifier: LXClipNFCCardCell.k_identifier)
        tableView.sectionHeaderTopPadding = 0
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = true
        tableView.separatorInset = .zero
        tableView.estimatedRowHeight = 401; // 预估高度
        tableView.rowHeight = UITableView.automaticDimension;
        return tableView
    }()
        
    // MARK: - Life Cycle
    
    init(allNFCCards: [LXNFCCardModel]?) {
        super.init(frame: .zero)
        self.allNFCCards = allNFCCards
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Private Methods
    
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(tableView)
        
        tableView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.bottom.equalToSuperview().offset(-34)
        }
    }
}

extension LXClipNFCDeviceListView: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let cardList = self.allNFCCards else {
            return 0
        }
        return cardList.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LXClipNFCCardCell.k_identifier, for: indexPath) as! LXClipNFCCardCell
        cell.selectionStyle = .none
        if let cardList = self.allNFCCards,
           (cardList.count > indexPath.row) {
            let item = cardList[indexPath.row]
            cell.configureCellWithModel(cellModel: item)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let cardList = self.allNFCCards, (cardList.count > indexPath.row) else {
            return
        }
        let item = cardList[indexPath.row]
        clickedCardClosure?(item)
    }
}
