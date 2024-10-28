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
    var isVersionInfo: Bool = false // New property to indicate "App Version" row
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
        
        // Add App Version item without a link, and mark it as version info
        let versionItem = itemInfo()
        versionItem.title = "App Version"
        versionItem.isVersionInfo = true
        items.append(versionItem)
        
        tableView.reloadData()
    }
    
//    func createUI() {
//        tableView = UITableView(frame: CGRectZero)
//        tableView.register(LexarTableCell.self, forCellReuseIdentifier: Misc.cellIdentifier)
//        tableView.backgroundColor = getLexarColor(type: .color_background0)
//        tableView.delegate = self
//        tableView.dataSource = self
//        tableView.isScrollEnabled = false
//        tableView.rowHeight = 60
//        tableView.separatorInset = .zero
//        tableView.separatorStyle = .none
//        view.addSubview(tableView)
//        tableView.snp.makeConstraints { make in
//            make.left.right.bottom.equalTo(0)
//            make.top.equalTo(kUINavigationBarHeight + 24)
//        }
//    }
    
    func createUI() {
        self.view.backgroundColor = getLexarColor(type: .color_background0)
        
        tableView = UITableView(frame: .zero, style: .plain) // Set to grouped style
        tableView.register(LexarTableCell.self, forCellReuseIdentifier: Misc.cellIdentifier)
        tableView.backgroundColor = .white
        tableView.delegate = self
        tableView.dataSource = self
        tableView.isScrollEnabled = false
        tableView.rowHeight = 52
        tableView.separatorInset = .zero
        tableView.separatorStyle = .none
        
        tableView.layer.cornerRadius = 10
        tableView.layer.masksToBounds = true
       
        
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(titleView.snp.bottom).offset(24)
            make.height.equalTo(52 * 3)
        }
    }
    
}

extension LexarUserCenterViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Misc.cellIdentifier) as! LexarTableCell
        let item = items[indexPath.row]
        
        cell.l_titleLabel.text = item.title
        
        if item.isVersionInfo {
            // Configure specifically for App Version cell
            let appVersion = kAppVersion
 
            cell.configureForAppVersion(version: "V\(appVersion ?? "Unknown")")
        } else {
            // Reset cell for normal items
            cell.l_icon.isHidden = false
            cell.versionLabel.text = ""
            cell.selectionStyle = .default
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let item = items[indexPath.row]
        guard !item.isVersionInfo else { return } // Prevent action for App Version cell
        
        let web = LexarWebViewController()
        web.urlString = item.link
        web.modalPresentationStyle = .fullScreen
        present(web, animated: true)
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 52
    }
    
}
