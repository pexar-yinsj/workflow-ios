//
//  LXSettingVC.swift
//  workflow-ios
//
//  Created by jasper.zang on 7/23/24.
//

import UIKit

class LXSettingVC: LXBaseViewController {
    
    private struct cellID {
        static let CellID_Check = "CellID_Check"
        static let CellID_Quick = "k_quick_backup_guide"
    }
    
    var tableView = UITableView()
    
    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        initViewController()
        
        
    }
    
    func initViewController() {
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_none
        titleView.title = NSLocalizedString("settings", comment: "")
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            // TODO:Comic
            self.dismiss(animated: true)
        }
        
        tableView = UITableView(frame: CGRectZero, style: .grouped)
        tableView.register(LexarDiskCheckCell.self, forCellReuseIdentifier: cellID.CellID_Check)
        tableView.register(LXMorePageCell.self, forCellReuseIdentifier: cellID.CellID_Quick)
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
        tableView.estimatedRowHeight = 90
        tableView.separatorInset = .zero
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.right.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
            make.bottom.equalTo(0)
        }
    }
}

extension LXSettingVC: UITableViewDelegate,UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 2
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.row == 0 {
            return 135
        } else {
            return 62
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        if indexPath.row == 0 {
            let cell = tableView.dequeueReusableCell(withIdentifier: cellID.CellID_Check) as! LexarDiskCheckCell
            cell.selectionStyle = .none
            let mmkv = LXMMKVManager.shared.MMKV_Module_local()
            let check = mmkv.bool(forKey: Module_user_local_keys.k_file_integrity_check)
            let title = NSLocalizedString("file_manager_integrity_check", comment: "")
            let des = NSLocalizedString("file_manager_integrity_check_description", comment: "")
            cell.setContent(title: title, des: des, select: check)
            cell.swichValueChangedClosure = { (isOn: Bool) in
                mmkv.set(isOn, forKey: Module_user_local_keys.k_file_integrity_check)
            }
            return cell
        } else {
            let cell = tableView.dequeueReusableCell(withIdentifier: cellID.CellID_Quick) as! LXMorePageCell
            cell.l_titleLabel.isHidden = false
            cell.l_titleLabel.font = getLexarFont(type: .font_body_semibold1)
            cell.l_titleLabel.text = NSLocalizedString("app_filemanager_user_manual", comment: "")
            cell.l_icon.isHidden = false
            cell.l_line.isHidden = false
            cell.l_line.snp.updateConstraints() { make in
                make.right.equalTo(-24)
            }
            cell.roundedContainerView.backgroundColor = getLexarColor(type: .color_background0)
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.row == 0 {return}
        let guide = LexarQuickBackGuideController()
        guide.startCompletion = {
        }
        guide.modalPresentationStyle = .fullScreen
        self.present(guide, animated: true)
    }
    
}
