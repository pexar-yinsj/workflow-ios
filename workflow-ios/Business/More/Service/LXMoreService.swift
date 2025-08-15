//
//  LXMoreService.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

class LXMoreService: LXBaseService {
    static let shared = LXMoreService()
    private override init() {}
    
    // MARK: - Public Methods
    /// 获取更多主页面的信息
    public func getMorePageInfo (completion: @escaping (Result<LXMorePageModel, LXNetworkError>) -> Void) {
        // 如果是国内版本直接返回
//#if DOMESTIC
//        let morePageModel = LXMorePageModel()
//        morePageModel.dataSource = getAboutItemList().isEmpty ? [] : [getAboutItemList()]
//        morePageModel.discord = nil
//        completion(.success(morePageModel))
//        return
//#endif
        
        let kv = LXMMKVManager.shared.MMKV_Module_UserCenter()
        let localLastUpdateTs = kv.int64(forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_lastUpdateTs), defaultValue: 0)
        let parameters: [String: Any] = [
            "lastUpdateTs": localLastUpdateTs
        ]
        
        LXNetworkManager.shared.request(
            endpoint: LXAPIConstants.Endpoints.More.getMorePageInfo,
            parameters: parameters
        ) { result in
            switch result {
            case .success(let responseData):
                if let decodedData: LXCommunityModel = responseData.decode() {
                    self.saveMorePageInfoToLocal(decodedModel: decodedData, completion: completion)
                } else {
                    print("======= Failed to decode getMorePageInfo response data: \(responseData)")
                    completion(.failure(.invalidResponse))
                }
            case .failure(let error):
                print("======= Failed to request getMorePageInfodata")
                self.handleError(error, onRetry: nil, completion: completion)
            }
        }
    }
    
    /// 从本地获取数据，例如无网络时从本地获取 discord 和 social media 的数据和 AboutItemList 一起拼接返回 LXMorePageModel
    public func getMorePageInfoFromLocal (_ fail: Bool = false) -> LXMorePageModel {
//#if DOMESTIC
//        let moreModel = LXMorePageModel()
//        moreModel.dataSource = getAboutItemList().isEmpty ? [] : [getAboutItemList()]
//        moreModel.discord = nil
//        return moreModel
//#endif
        if fail {
            // 如果是网络失败，则直接返回 AboutItem 数据，不展示社交入口
            let moreModel = LXMorePageModel()
            moreModel.dataSource = getAboutItemList().isEmpty ? [] : [getAboutItemList()]
            moreModel.discord = nil
            return moreModel
        }
        
        let localCommunityModel = getCommunityDataFromLocal()
        
        let morePageModel = LXMorePageModel()
        morePageModel.discord = localCommunityModel.discord
        morePageModel.dataSource = []
        if !(localCommunityModel.socialMediaList.isEmpty) {
            // social media 有数据数据时需要返回，无数据时不返回
            morePageModel.dataSource.append(localCommunityModel.socialMediaList)
        }
        
        if !(getAboutItemList().isEmpty) {
            // AboutItemList 有数据数据时需要返回，无数据时不返回
            morePageModel.dataSource.append(getAboutItemList())
        }
        return morePageModel
    }
    
    /// 获取 section header 的标题
    public func getSectionHeaderTitles () -> [String?] {
        return ["app_hangout_with_us_title", "about"]
    }
    
    // MARK: - Private Methods
    /// 获取 about items 数据
    private func getAboutItemList () -> [LXAboutItemModel] {
        let useItem = LXAboutItemModel()
        useItem.name = "login_dialog_terms_of_user".lx_localized()
        useItem.url = kAppCurrentLanguage.contains("zh") ? getLexarPrivacy(type: .userTerm_domestic) : getLexarPrivacy(type: .userTerm_international)
        useItem.info = ""
        
        let privacyItem = LXAboutItemModel()
        privacyItem.name = "login_dialog_privacy_policy".lx_localized()
        privacyItem.url = kAppCurrentLanguage.contains("zh") ? getLexarPrivacy(type: .privacy_domestic) : getLexarPrivacy(type: .privacy_international)
        privacyItem.info = ""
        
        let appVersion = kAppVersion
        let versionItem = LXAboutItemModel()
        versionItem.name = "app_mine_software_version".lx_localized()
        versionItem.url = ""
        versionItem.info = "V\(appVersion ?? "Unknown")"
        
        var items = [useItem, privacyItem, versionItem]
        
        #if DEBUG || TESTFLIGHT
                let clearKeychainItem = LXAboutItemModel()
                clearKeychainItem.name = "Clear App Unique ID"
                clearKeychainItem.url  = "lexar-action://clear-app-unique-id" // 自定义“指令”scheme
                items.append(clearKeychainItem)
        #endif
        
        return items
    }
        
    /// 将 MMKV 的 key 拼接上对应的 LanguageCode，防止切换语言后传参的时间戳不变导致了数据未更新
    private func getMoreServiceMMKVKey (_ mmkvKey: String = "") -> String {
        return String(format:"%@_%@", mmkvKey, LXUtils.getLanguageCode())
    }
    
    /// 获取本地存储的 discord 和 social media 数据
    private func getCommunityDataFromLocal () -> LXCommunityModel {
        let communityModel = LXCommunityModel()
        
        let kv = LXMMKVManager.shared.MMKV_Module_UserCenter()
        communityModel.lastUpdateTs = kv.int64(forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_lastUpdateTs), defaultValue: 0)

        let mediaList: [LXSocialMediaModel] = kv.readLocalCustomModelArray(of: LXSocialMediaModel.self, forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_list))
        communityModel.socialMediaList = mediaList
        
        if let data = kv.data(forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_discord)),
           let localDiscord = try? JSONDecoder().decode(LXDiscordModel.self, from: data) {
            communityModel.discord = localDiscord
        } else {
            communityModel.discord = nil
        }
        return communityModel
    }
    
    /// 将获取到的数据保存到本地
    private func saveMorePageInfoToLocal (decodedModel: LXCommunityModel?, completion: @escaping (Result<LXMorePageModel, LXNetworkError>) -> Void) {
        guard let communityModel = decodedModel else {
            // social media 没有数据时只返回 AboutItemList
            let morePageModel = LXMorePageModel()
            morePageModel.dataSource = getAboutItemList().isEmpty ? [] : [getAboutItemList()]
            morePageModel.discord = nil
            completion(.success(morePageModel))
            return
        }
        
        let kv = LXMMKVManager.shared.MMKV_Module_UserCenter()
        let localLastUpdateTs = kv.int64(forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_lastUpdateTs), defaultValue: 0)
        
        if localLastUpdateTs == communityModel.lastUpdateTs {
            // 如果服务端存储的 lastUpdateTs 跟本地存储的 lastUpdateTs 相等，则代表未更新，直接使用本地存储的数据
            let localCommunityModel = getCommunityDataFromLocal()
            communityModel.socialMediaList = localCommunityModel.socialMediaList
            communityModel.discord = localCommunityModel.discord
        } else {
            // 如果服务端存储的 lastUpdateTs 跟本地存储的 lastUpdateTs 不相等，则代表已经更新，需要使用服务端的数据，同时将本地存储的数据更新
            kv.set(communityModel.lastUpdateTs, forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_lastUpdateTs))
            kv.saveCustomModelArrayToLocal(communityModel.socialMediaList, forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_list))
            
            if let discord = communityModel.discord, let data = try? JSONEncoder().encode(discord) {
                kv.set(data, forKey: getMoreServiceMMKVKey(Module_UserCenter_keys.k_socialMedia_discord))
            }
        }
        
        let morePageModel = LXMorePageModel()
        morePageModel.discord = communityModel.discord
        morePageModel.dataSource = []
        if !(communityModel.socialMediaList.isEmpty) {
            // social media 有数据数据时需要返回，无数据时不返回
            morePageModel.dataSource.append(communityModel.socialMediaList)
        }
        
        if !(getAboutItemList().isEmpty) {
            // AboutItemList 有数据数据时需要返回，无数据时不返回
            morePageModel.dataSource.append(getAboutItemList())
        }
        
        completion(.success(morePageModel))
    }
}
