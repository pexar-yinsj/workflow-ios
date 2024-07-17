//
//  ViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/3.
//

import UIKit

class ViewController: UIViewController, UIDocumentPickerDelegate {
    
    var sourceURL: URL?
    var destinationURL: URL?
    let fileManager = FileManager.default
    var progress: Progress?

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        
        let copyBtn = UIButton(type: .system)
        copyBtn.frame = CGRectMake(100, 100, 200, 40)
        copyBtn.addTarget(self, action: #selector(copyFile), for: .touchUpInside)
        copyBtn.setTitle("Copy Files", for: .normal)
        copyBtn.layer.borderColor = UIColor.red.cgColor
        view.addSubview(copyBtn)
    }
    
    @objc func copyFile() {
        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        documentPicker.delegate = self
        self.present(documentPicker, animated: true, completion: nil)
    }
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
                
        if sourceURL == nil {
            // This is the source URL
            sourceURL = url
            // Now let the user pick the destination URL
            let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
            documentPicker.delegate = self
            self.present(documentPicker, animated: true, completion: nil)
        } else {
            // This is the destination URL
            destinationURL = url
            // Now start the copy
            startCopy()
        }
    }
    func startCopy() {
        guard let sourceURL = sourceURL, let destinationURL = destinationURL else { return }
        
        if sourceURL.startAccessingSecurityScopedResource() && destinationURL.startAccessingSecurityScopedResource() {
            progress = Progress(totalUnitCount: 1)
            progress?.becomeCurrent(withPendingUnitCount: 1)
            
            progress?.addObserver(self, forKeyPath: #keyPath(Progress.fractionCompleted), options: .new, context: nil)
            
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try self.fileManager.copyItem(at: sourceURL, to: destinationURL)
                } catch {
                    print("Failed to copy item: \(error)")
                }
                
                DispatchQueue.main.async {
                    self.progress?.resignCurrent()
                    print("Copy finished")
                }
            }
        } else {
            print("sourceURL :\(sourceURL.startAccessingSecurityScopedResource()) destinationURL: \(destinationURL.startAccessingSecurityScopedResource())")
        }
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == #keyPath(Progress.fractionCompleted) {
            DispatchQueue.main.async {
                print("progress ---\(String(format: "%.2f", self.progress?.fractionCompleted ?? 0))-----")
            }
        }
    }
}

