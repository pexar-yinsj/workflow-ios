//
//  ItemsMenuTestViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/3.
//

import UIKit

class ItemsMenuTestViewController: LexarViewController {
    
    var desUrl : URL!
    var albums : [Album] = []
    var isStale : Bool = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        let titles = ["Backup Drive","Phone"]
        var arr:Array<PhotosListViewController> = []
        
        let vc1 = PhotosListViewController()
        vc1.listType = .drive
        self.addChild(vc1)
        arr.append(vc1)
        
        let vc2 = PhotosListViewController()
        vc2.listType = .phone
        self.addChild(vc2)
        arr.append(vc2)
        
        vc1.desUrl = desUrl
        vc2.albums = albums
        
        let slideMenu = ItemsSlideMenu(frame: CGRect(x:0,y:64,width:view.frame.width,height:40), titles:titles, childControllers:arr)
        
        slideMenu.titleStyle = .gradient
        slideMenu.indicatorStyle = .followText
        slideMenu.unSelectedColor = UIColor.gray
        slideMenu.bottomPadding = 4
        slideMenu.indicatorHeight = 2
        slideMenu.bodySuperView = view
        slideMenu.bodyFrame = CGRect.init(x: 0, y: 104, width: view.frame.width, height: view.frame.height - 104)
        view.addSubview(slideMenu)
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
