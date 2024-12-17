//
//  LexarTransferFinishViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/31.
//

import UIKit
import UniformTypeIdentifiers

enum overViewErrorType {
    case error_none
    case error_cancel
    case error_connection
    case error_nofile
    case error_read
    case error_write
    case error_no_space
    case error_file_integrity
    case error_file_deleted
    case error_progress_stuck //进度卡住的情况
}

class LexarTransferFinishViewController: LexarViewController, UIDocumentPickerDelegate ,UIDocumentInteractionControllerDelegate {
    
    var retryClosure: (() -> Void)?
        
    public var tfModel = transferFinishModel()
    
    private var OKButton = UIButton()
    
    private var finishView = LexarTransferFinish()
    
    var documentInteractionController: UIDocumentInteractionController?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.cancelEdge = true
        BackupService.backupFinishWithModel(tfModel)
        initView()
    }
    
    func initView() {
        if tfModel.finish_error_reason == .error_file_integrity {
            titleView.rightBarType = .r_none
            titleView.leftBarType = .l_back_title
            titleView.title = "Transferring"
            titleView.backClosure = {
                self.dismiss(animated: true)
            }
            view.addSubview(titleView)
            
            finishView = LexarTransferFinish(frame: CGRectZero)
            finishView.finish_status = tfModel.finishStatus
            finishView.setContent(finishTime: tfModel.finishTime, source: tfModel.source, des: tfModel.des, folder: tfModel.folder)
            view.addSubview(finishView)
            finishView.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.top.equalTo(titleView.snp.bottom).offset(0)
            }
            finishView.finish_status_Label.text = NSLocalizedString("app_filemanager_file_integroty_fail", comment: "")
        } else {
            titleView.rightBarType = .r_exit
            titleView.leftBarType = .l_back
            titleView.title = ""
            view.addSubview(titleView)
            
            finishView = LexarTransferFinish(frame: CGRectZero)
            finishView.finish_status = tfModel.finishStatus
            finishView.setContent(finishTime: tfModel.finishTime, source: tfModel.source, des: tfModel.des, folder: tfModel.folder)
            view.addSubview(finishView)
            finishView.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.top.equalTo(titleView.snp.bottom).offset(32)
            }
        }
        
        
        finishView = LexarTransferFinish(frame: CGRectZero)
        finishView.finish_status = tfModel.finishStatus
        finishView.setContent(finishTime: tfModel.finishTime, source: tfModel.source, des: tfModel.des, folder: tfModel.folder)
        view.addSubview(finishView)
        finishView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(titleView.snp.bottom).offset(32)
        }
        
        if tfModel.finish_error_reason == .error_cancel ||
            tfModel.finish_error_reason == .error_nofile {
            finishView.img.image = UIImage(named: "backup_cancel")
            finishView.finish_status_Label.text = NSLocalizedString("app_filemanager_no_increment_files_title", comment: "")
        }
        
        if tfModel.finishStatus == true && tfModel.finish_error_reason != .error_nofile {
            let overView = LexarTransferSuccessOverView()
            overView.setContent(totalSize: tfModel.totalSize, files: tfModel.totalFiles, duration: tfModel.duration)
            view.addSubview(overView)
            overView.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.top.equalTo(finishView.snp.bottom)
            }
        } else {
            var msg = ""
            switch tfModel.finish_error_reason {
            case .error_cancel:
                msg = ""
                break
            case .error_file_deleted:
                msg = NSLocalizedString("file_transfer_interrupted", comment: "")
                break
            case .error_nofile:
                msg = NSLocalizedString("file_manager_no_increment_files_tip", comment: "")
                break
            case .error_file_integrity:
                msg = String(format: NSLocalizedString("file_manager_backup_md5_check_error", comment: "") ,tfModel.file_integrity_count)
                break
            case .error_connection, .error_progress_stuck:
                msg = NSLocalizedString("file_manager_backup_driver_disconnect", comment: "")
                break
            case .error_read:
//                msg = NSLocalizedString("file_manager_backup_source_storage_error", comment: "")
                msg = NSLocalizedString("file_manager_backup_driver_disconnect", comment: "") // 统一降所有的断连,改为一样的提示
                break
            case .error_write:
                msg = NSLocalizedString("file_manager_backup_fail_other_error", comment: "")
            case .error_no_space:
                msg = NSLocalizedString("file_manager_insufficient_space_tip", comment: "")
                break
                
            default:
                break
            }
            
            if tfModel.finish_error_reason == .error_connection ||
                tfModel.finish_error_reason == .error_progress_stuck ||
                tfModel.finish_error_reason == .error_read ||
                tfModel.finish_error_reason == .error_no_space ||
                tfModel.finish_error_reason == .error_file_integrity ||
                tfModel.finish_error_reason == .error_file_deleted ||
                tfModel.finish_error_reason == .error_cancel
            {
                let overView = LexarTransferErrorDetailOverView()
                overView.setContent(reason: msg, totalSize: tfModel.totalSize, files: tfModel.totalFiles, remaining: formatNumberWithComma(tfModel.file_remaining_count), duration: tfModel.duration)
                view.addSubview(overView)
                overView.snp.makeConstraints { make in
                    make.left.equalTo(24)
                    make.right.equalTo(-24)
                    make.top.equalTo(finishView.snp.bottom)
                }
            } else {
                let overView = LexarTransferErrorOverView()
                overView.setContent(reason: msg)
                view.addSubview(overView)
                overView.snp.makeConstraints { make in
                    make.left.equalTo(24)
                    make.right.equalTo(-24)
                    make.top.equalTo(finishView.snp.bottom)
                }
            }
        }
        
        buttonsView()
        
    }
    
    func buttonsView() {
        if tfModel.finishStatus == true {
            OKButton = getLexarPriaryButton(title: NSLocalizedString("ok", comment: ""), sizeType: .s_large)
            OKButton.addTarget(self, action: #selector(OKAction), for: .touchUpInside)
            OKButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
            view.addSubview(OKButton)
            OKButton.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.bottom.equalTo(-34)
                make.height.equalTo(52)
            }
            let viewFilesButton = getViewFilesButton()
            view.addSubview(viewFilesButton)
            viewFilesButton.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.bottom.equalTo(OKButton.snp.top).offset(-12)
                make.height.equalTo(52)
            }
        } else {
            OKButton = getLexarPriaryButton(title: NSLocalizedString("ok", comment: ""), sizeType: .s_large)
            if tfModel.finish_error_reason == .error_file_integrity {
                OKButton = getLexarSecondaryButton(title: NSLocalizedString("ok", comment: ""), sizeType: .s_large)
            }
            OKButton.addTarget(self, action: #selector(OKAction), for: .touchUpInside)
            OKButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
            view.addSubview(OKButton)
            OKButton.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.bottom.equalTo(-34)
                make.height.equalTo(52)
            }
            
            if tfModel.finish_error_reason == .error_no_space ||
                tfModel.finish_error_reason == .error_cancel  {
                let viewFilesButton = getViewFilesButton()
                view.addSubview(viewFilesButton)
                viewFilesButton.snp.makeConstraints { make in
                    make.left.equalTo(24)
                    make.right.equalTo(-24)
                    make.bottom.equalTo(OKButton.snp.top).offset(-12)
                    make.height.equalTo(52)
                }
            }
            
            if tfModel.finish_error_reason == .error_file_integrity {
                let retryButton = getLexarPriaryButton(title: NSLocalizedString("retry", comment: ""), sizeType: .s_large)
                retryButton.addTarget(self, action: #selector(retryAction), for: .touchUpInside)
                view.addSubview(retryButton)
                retryButton.snp.makeConstraints { make in
                    make.left.equalTo(24)
                    make.right.equalTo(-24)
                    make.bottom.equalTo(OKButton.snp.top).offset(-12)
                    make.height.equalTo(52)
                }
                let viewFilesButton = getViewFilesButton()
                view.addSubview(viewFilesButton)
                viewFilesButton.snp.makeConstraints { make in
                    make.left.equalTo(24)
                    make.right.equalTo(-24)
                    make.bottom.equalTo(retryButton.snp.top).offset(-12)
                    make.height.equalTo(52)
                }
            }
        }
    }
    
    func getViewFilesButton() -> UIButton {
        let viewFilesButton = UIButton(frame: CGRectZero)
        viewFilesButton.setTitle(NSLocalizedString("app_filemanager_view_transferred_files", comment: ""), for: .normal)
        viewFilesButton.titleLabel?.font = getLexarFont(type: .font_body_regular1)
        viewFilesButton.setTitleColor(getLexarColor(type: .color_link_hover), for: .normal)
        viewFilesButton.addTarget(self, action: #selector(filesAction), for: .touchUpInside)
        return viewFilesButton
    }
    
    @objc func retryAction() {
        if let retry = retryClosure {
            NotificationCenter.default.post(name: Notification.Name("LexarQuickBackNotification"), object: nil)
            self.dismiss(animated: true)
            retry()
        }
    }
    
    @objc func filesAction() {
        let info_key = Module_FilesManager_keys.k_last_selectDisks_DES_URL
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        if let urlstring = kv.string(forKey: info_key) {
            if var url = URL(string: urlstring)?.safeURL() {
                if url.startAccessingSecurityScopedResource() {
                    let folder = tfModel.folder
                    if folder.count > 1 {
                        url = url.appendingPathComponent(folder).safeURL() ?? url
                    }
                    let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.item])
                    documentPicker.isModalInPresentation = true
                    documentPicker.delegate = self
                    documentPicker.directoryURL = url
                    self.present(documentPicker, animated: true, completion: nil)
                }
            }
        }
    }
    
    @objc func OKAction() {
        if tfModel.finish_error_reason == .error_progress_stuck {
            print(message: "[OKAction] 退出，Workflow 断电结束")
            dismissToInitialViewController()
            return
        }
        // Notify LexarQuickBackController of the action through the notification center.
        NotificationCenter.default.post(name: Notification.Name("LexarQuickBackNotification"), object: nil)
        
        // Dismiss all presented view controllers to return to LexarQuickBackController
        var targetViewController: UIViewController? = self
        while let presentingVC = targetViewController?.presentingViewController {
            targetViewController = presentingVC
            if presentingVC is LexarQuickBackController {
                print(message: "[OKAction] 找到 targetViewController")
                break
            }
        }
        
        // If targetViewController is non-nil, attempt to dismiss it
        if let rootVC = targetViewController {
            // TODO:Comic
            print(message: "[OKAction] 正常退出，targetViewController有值")
            rootVC.dismiss(animated: true, completion: nil)
        } else {
            // If there’s no presenting view controller, fall back to base class method
            print(message: "[OKAction] 异常退出，targetViewController为空")
            dismissToInitialViewController()
        }
    }
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let selectedURL = urls.first else { return }
        
        // Create and configure UIDocumentInteractionController
        documentInteractionController = UIDocumentInteractionController(url: selectedURL)
        documentInteractionController?.delegate = self
        
        // Present the preview, if supported
        if documentInteractionController?.presentPreview(animated: true) == false {
            // If preview is not available, you can present other options
            documentInteractionController?.presentOptionsMenu(from: view.bounds, in: view, animated: true)
        }
    }
    
    // UIDocumentInteractionControllerDelegate method to specify the view controller for the preview
    func documentInteractionControllerViewControllerForPreview(_ controller: UIDocumentInteractionController) -> UIViewController {
        return self
    }
}
