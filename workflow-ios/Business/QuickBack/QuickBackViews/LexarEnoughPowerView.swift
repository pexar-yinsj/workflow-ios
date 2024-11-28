//
//  LexarEnoughPowerView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/11/27.
//

class LexarEnoughPowerView: UIView {
    // parameters 是否don't show again
    var dismissClosure: ((Bool) -> Void)?
    
    private lazy var enoughPower_image: UIImageView = {
        let img = UIImageView()
        img.image = UIImage(named: "backup_guide_en_1")
        img.contentMode = .scaleAspectFit
        return img
    }()
    
    private lazy var enoughPower_label: UILabel = {
        let tips_lbl = UILabel()
        tips_lbl.textAlignment = .center
        tips_lbl.numberOfLines = 0
        tips_lbl.font = getLexarFont(type: .font_body_regular2)
        tips_lbl.textColor = getLexarColor(type: .color_text0)
        tips_lbl.text = NSLocalizedString("enough_power_tips", comment: "")
        return tips_lbl
    }()
    
    private var OKButton = UIButton()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        self.addSubview(enoughPower_image)
        self.addSubview(enoughPower_label)
        OKButton = getLexarPriaryButton(title: NSLocalizedString("ok", comment: ""), sizeType: .s_large)
        OKButton.addTarget(self, action: #selector(OKAction), for: .touchUpInside)
        OKButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        let notShow = UIButton(frame: CGRectZero)
        notShow.setTitle(NSLocalizedString("dont_show_again", comment: ""), for: .normal)
        notShow.titleLabel?.font = getLexarFont(type: .font_body_regular2)
        notShow.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        notShow.addTarget(self, action: #selector(notShowAgainAction), for: .touchUpInside)
        self.addSubview(OKButton)
        self.addSubview(notShow)
        
        notShow.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.bottom.equalToSuperview().offset(-8)
            make.height.equalTo(36)
        }
        
        OKButton.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.height.equalTo(52)
            make.bottom.equalTo(notShow.snp.top)
        }
        
        enoughPower_image.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(24)
            make.size.equalTo(CGSize(width: 180, height: 158))
            make.centerX.equalToSuperview()
        }
        
        enoughPower_label.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.top.equalTo(enoughPower_image.snp.bottom).offset(12)
            make.bottom.equalTo(OKButton.snp.top).offset(-32)
        }
    }
    
    @objc func OKAction() {
        if let dismiss = dismissClosure {
            dismiss(false)
        }
    }
    
    @objc func notShowAgainAction() {
        if let dismiss = dismissClosure {
            dismiss(true)
        }
    }
    
}
