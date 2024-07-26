//
//  LexarCalendarViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/26.
//

import UIKit

class LexarCalendarViewController: LexarViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Do any additional setup after loading the view.
        
        setupDatePicker()
    }
    
    private func setupDatePicker() {
        
        // 创建一个 UIDatePicker
        let datePicker = UIDatePicker()
        datePicker.datePickerMode = .date
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(datePicker)
        
        // 使用 Auto Layout 约束 UIDatePicker
        NSLayoutConstraint.activate([
            datePicker.centerXAnchor.constraint(equalTo: self.view.centerXAnchor),
            datePicker.centerYAnchor.constraint(equalTo: self.view.centerYAnchor)
        ])
        
        // 创建一个透明的按钮覆盖在 UIDatePicker 上
        let overlayButton = UIButton(type: .custom)
        overlayButton.translatesAutoresizingMaskIntoConstraints = false
        overlayButton.backgroundColor = UIColor.clear
        self.view.addSubview(overlayButton)
        // 使用 Auto Layout 约束透明按钮
        NSLayoutConstraint.activate([
            overlayButton.topAnchor.constraint(equalTo: datePicker.topAnchor),
            overlayButton.leadingAnchor.constraint(equalTo: datePicker.leadingAnchor),
            overlayButton.trailingAnchor.constraint(equalTo: datePicker.trailingAnchor),
            overlayButton.bottomAnchor.constraint(equalTo: datePicker.bottomAnchor)
        ])
        
        // 添加按钮点击事件
        overlayButton.addTarget(self, action: #selector(datePickerTapped), for: .touchUpInside)
    }
    
    @objc private func datePickerTapped() {
        // 在这里执行自定义操作，例如改变样式或弹出自定义日期选择器
        print("DatePicker clicked")
    }
    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}
