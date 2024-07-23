//
//  LexarSettingViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 7/23/24.
//

import UIKit



class LexarSettingViewController: LexarViewController {
    
    private struct cellID {
        static let CellID_Check = "CellID_Check"
    }
    
    var tableView = UITableView()
    
    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        initViewController()
        
        
    }
    
    func initViewController() {
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_exit
        titleView.title = "Setting"
        
        tableView = UITableView(frame: CGRectZero, style: .grouped)
        tableView.register(LexarDiskCheckCell.self, forCellReuseIdentifier: cellID.CellID_Check)
        tableView.backgroundColor = getLexarColor(type: .color_background1)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
        tableView.estimatedRowHeight = 90
        tableView.separatorInset = .zero
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-57)
            make.top.equalTo(titleView.snp.bottom).offset(0)
            make.bottom.equalTo(0)
        }
    }

    

}

extension LexarSettingViewController: UITableViewDelegate,UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 2
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let cell = tableView.dequeueReusableCell(withIdentifier: cellID.CellID_Check) as! LexarDiskCheckCell
        cell.selectionStyle = .none
        cell.setContent(title: "File Integrity Check", des: "Turning on File Integrity Check will verify the file's hash to ensure consistency and prevent damage during transfer. Note that this will increase transfer time by 30%.", select: true)
        return cell

    }
    
}
