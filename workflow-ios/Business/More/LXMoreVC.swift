//
//  LXMoreVC.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit
import SafariServices
import WebKit
import ProgressHUD

private struct MorePageCellType {
    static let k_LXMorePageCell = "LXMorePageCell"
}

class LXMoreVC: LXBaseViewController, LXDiscordViewDelegate {
    private lazy var discordView: LXDiscordView = {
        return LXDiscordView()
    }()
    
    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .plain)
        tableView.register(LXMorePageCell.self, forCellReuseIdentifier: MorePageCellType.k_LXMorePageCell)
        tableView.register(LXMorePageSectionHeader.self, forHeaderFooterViewReuseIdentifier: LXMorePageSectionHeader.reuseIdentifier)
        tableView.sectionHeaderTopPadding = 0

        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = true
        tableView.separatorInset = .zero
        tableView.estimatedRowHeight = 52; // 预估高度
        tableView.rowHeight = UITableView.automaticDimension;
        return tableView
    }()
    
     private var viewModel = LXMorePageModel()

    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        /// 增加调试入口
        LXEnvironmentSwitcher.shared.setup()
        
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back
        titleView.title = NSLocalizedString("main_nav_more", comment: "")
        titleView.font = getLexarFont(type: .font_heading3)
//        self.viewModel = LXMoreService.shared.getMorePageInfoFromLocal()
        
        createUI()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        sendMorePageInfoRequest()
    }
        
    // MARK: - Private Methods
    private func createUI() {
        self.view.backgroundColor = getLexarColor(type: .color_background0)
        
        self.view.addSubview(discordView)
        discordView.delegate = self
        discordView.isHidden = true
        self.view.addSubview(tableView)
        
        discordView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(titleView.snp.bottom).offset(24)
        }
        
       self.tableView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(self.discordView.snp.bottom).offset(24)
            make.bottom.equalToSuperview()
        }
    }
    
    private func updateUIConstraints () {
        if (discordView.isHidden) {
            discordView.snp.remakeConstraints { make in
                make.height.equalTo(0)
            }
        }
        
        let tableViewTopView = (discordView.isHidden) ? self.titleView : discordView
        self.tableView.snp.remakeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(tableViewTopView.snp.bottom).offset(24)
            make.bottom.equalToSuperview()
        }
        
        UIView.animate(withDuration: 0.05) {
            self.view.layoutIfNeeded()
        }
    }
    
    /// 更新 discordView
    private func updateDiscordViewUI () {
        guard let discord = self.viewModel.discord, !(discord.url == "") else {
            self.discordView.isHidden = true
            self.updateUIConstraints()
            return
        }
        self.discordView.configUIWithModel(model: self.viewModel.discord)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self = self else { return }
            self.discordView.isHidden = false
            self.updateUIConstraints()
        }
    }
    
    /// 请求数据
    private func sendMorePageInfoRequest () {
        LXMoreService.shared.getMorePageInfo { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let morePageInfo):
                // 拉取信息成功，刷新界面
                self.viewModel = morePageInfo
            case .failure(let error):
                // 拉取信息失败，从本地获取 discord 和 social media 信息
                logInfo("sendMorePageInfoRequest fail.")
                self.viewModel = LXMoreService.shared.getMorePageInfoFromLocal()
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                guard let self = self else { return }
                self.updateDiscordViewUI()
                self.tableView.reloadData()
            }
        }
    }
    
    /// 通过浏览器打开链接，如果失败则通过 webview 兜底
    private func openUrlWithSafari (_ urlString: String?) {
        guard let urlString = urlString,
              let url = URL(string: urlString),
              UIApplication.shared.canOpenURL(url) else {
            openUrlWithWebView(urlString)
            return
        }
        
        UIApplication.shared.open(url, options: [:], completionHandler: { [self] success in
            if success {
                print("======== Safari 打开成功")
            } else {
                print("======== Safari 打开失败")
                self.openUrlWithWebView(urlString)
            }
        })
    }
    
    /// 通过 webview 打开链接
    private func openUrlWithWebView (_ urlString: String?) {
        guard let urlString = urlString else {
            return
        }
        let web = LXWebViewController()
        web.urlString = urlString
        web.modalPresentationStyle = .fullScreen
        present(web, animated: true)
    }
    
    // MARK: - LXDiscordViewDelegate
    func didClickedDiscord () {
        guard let discord = self.viewModel.discord, !(discord.url == "") else {
            self.discordView.isHidden = true
            return
        }
        openUrlWithSafari(discord.url)
    }
}

extension LXMoreVC: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return self.viewModel.dataSource.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let sectionList = self.viewModel.dataSource[section] as? [LXBaseModel?] else {
            return 0
        }
        return sectionList.count
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 52
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 24
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let footerView = UIView()
        footerView.backgroundColor = getLexarColor(type: .color_background0)
        return footerView
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        let sectionList = LXMoreService.shared.getSectionHeaderTitles()
        guard self.viewModel.dataSource.count > 1,
              (sectionList.count > section) else {
            //  跟交互确认了，当只有一个 section 的时候不展示 header
            return 0.01 // 不要写 0
        }
        return 30
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let sectionList = LXMoreService.shared.getSectionHeaderTitles()
        guard let header = tableView.dequeueReusableHeaderFooterView(withIdentifier: LXMorePageSectionHeader.reuseIdentifier) as? LXMorePageSectionHeader,
              self.viewModel.dataSource.count > 1,
              (sectionList.count > section),
              let sectionTitle = sectionList[section]  else {
            //  跟交互确认了，当只有一个 section 的时候不展示 header
            return UIView(frame: .zero)
        }
        header.configSectionHeaderWithTitle(title: sectionTitle)
        return header
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: MorePageCellType.k_LXMorePageCell, for: indexPath) as! LXMorePageCell
        cell.selectionStyle = .none
        if let sectionList = self.viewModel.dataSource[indexPath.section] as? [LXBaseModel?],
              (sectionList.count > indexPath.row),
              let item = sectionList[indexPath.row] {
            cell.configureCellWithModel(cellModel: item, isShowLine: (indexPath.row == (sectionList.count - 1))) // 最后一行不显示下划线
        }
        cell.lx_applySectionCorners(rowIndex: indexPath.row, rowCount: tableView.numberOfRows(inSection: indexPath.section), cornerRadius: 10)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let sectionList = self.viewModel.dataSource[indexPath.section] as? [LXBaseModel?],
              (sectionList.count > indexPath.row),
              let item = sectionList[indexPath.row] else {
            return
        }
        
        switch item {
        case let socialMediaModel as LXSocialMediaModel:
            // 点击了 Social Media 的 cell
            if socialMediaModel.url == "" { return }
            tableView.deselectRow(at: indexPath, animated: true)
            openUrlWithSafari(socialMediaModel.url)
        case let aboutItemModel as LXAboutItemModel:
            // 点击了 About Item 的 cell
            if !aboutItemModel.url.lx_isValidWebURL { return }
            tableView.deselectRow(at: indexPath, animated: true)
            openUrlWithWebView(aboutItemModel.url)
        default:
            print("Do Nothing!!!")
        }
    }
}
