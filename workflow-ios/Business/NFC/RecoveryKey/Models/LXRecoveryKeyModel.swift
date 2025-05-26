//
//  LXRecoveryKeyModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXRecoveryKeyModel {
    @LXFixedLengthArray(wrappedValue: Array(repeating: "", count: 12), length: 12) var items: [String] // items 为包含 12 个字符串的数组

    init(items: [String]) {
        self._items = LXFixedLengthArray<String>(wrappedValue: items, length: 12)
    }
    
    public func getRecoveryKeys () -> LXFixedLengthArray<String> {
        return self._items
    }
}
