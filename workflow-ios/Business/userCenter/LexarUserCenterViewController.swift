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
        
        createUI()
        
        setItemData()
    }
    
    func setItemData() {
        let item = itemInfo()
        item.title = "Terms of Use"
        item.link = "https://americas.lexar.com/"
        
        let item2 = itemInfo()
        item2.title = "Privacy Policy"
        item2.link = "https://americas.lexar.com/support/warranty/"
        
        items.append(item)
        items.append(item2)
        
        tableView.reloadData()
    }
    
    func createUI() {
        tableView = UITableView(frame: CGRectZero)
        tableView.register(LexarDiskListCell.self, forCellReuseIdentifier: Misc.cellIdentifier)
        tableView.backgroundColor = .white
        tableView.delegate = self
        tableView.dataSource = self
        tableView.rowHeight = 50
        tableView.separatorInset = .zero
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(kUINavigationBarHeight)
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
            cell = UITableViewCell(style: .default, reuseIdentifier: Misc.cellIdentifier)
        }
        let iteminf = items[indexPath.row]
        cell?.textLabel?.text = iteminf.title
        return cell!
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let iteminf = items[indexPath.row]
        print(message: iteminf.link)
        
        let xxx = UserDefaults.standard.object(forKey: "xxx")
        let xxxx = URL(string: xxx as! String)
        
        if ((xxxx?.startAccessingSecurityScopedResource()) != nil) {
            start(url: (((xxxx ?? URL(string: ""))!)))
        }
        
        print(message: "")
    }
    
    func start(url : URL) {
        documentViewController = UIDocumentViewController(document: UIDocument(fileURL: url))
        documentViewController.modalPresentationStyle = .fullScreen
        
        present(documentViewController, animated: true, completion: nil)
    }
}
