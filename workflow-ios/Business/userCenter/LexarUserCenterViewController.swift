//
//  LexarUserCenterViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit

class itemInfo: NSObject {
    var title : String = ""
    var link  : String = ""
}

class LexarUserCenterViewController: LexarViewController {
    
    private var items: [itemInfo] = []
    
    private struct Misc {
        static let cellIdentifier = "MoreCellID"
    }
    
    var tableView : UITableView!
    
    var documentViewController = UIDocumentViewController()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back
        titleView.title = NSLocalizedString("main_nav_more", comment: "")
        titleView.font = getLexarFont(type: .font_heading3)
        
        createUI()
        
        setItemData()
    }
    
    func setItemData() {
        let item = itemInfo()
        let item2 = itemInfo()
        item.title = NSLocalizedString("login_dialog_terms_of_user", comment: "")
        item2.title = NSLocalizedString("login_dialog_privacy_policy", comment: "")
        
        if kAppCurrentLanguage.contains("zh") {
            item.link  = getLexarPrivacy(type: .userTerm_domestic)
            item2.link = getLexarPrivacy(type: .privacy_domestic)
        } else {
            item.link = getLexarPrivacy(type: .userTerm_international)
            item2.link = getLexarPrivacy(type: .privacy_international)
        }
        
        items.append(item)
        items.append(item2)
        
        tableView.reloadData()
    }
    
    func createUI() {
        tableView = UITableView(frame: CGRectZero)
        tableView.register(LexarTableCell.self, forCellReuseIdentifier: Misc.cellIdentifier)
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.isScrollEnabled = false
        tableView.rowHeight = 60
        tableView.separatorInset = .zero
        tableView.separatorStyle = .none
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(kUINavigationBarHeight + 24)
        }
    }
    
}

extension LexarUserCenterViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell = tableView.dequeueReusableCell(withIdentifier: Misc.cellIdentifier)
        if cell == nil {
            cell = UITableViewCell(style: .value1, reuseIdentifier: Misc.cellIdentifier)
        }
        let iteminf = items[indexPath.row]
        cell?.textLabel?.text = iteminf.title
        return cell!
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let iteminf = items[indexPath.row]
        let web = LexarWebViewController()
        web.urlString = iteminf.link
        web.modalPresentationStyle = .fullScreen
        self.present(web, animated: true)
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 60
    }
    
}
