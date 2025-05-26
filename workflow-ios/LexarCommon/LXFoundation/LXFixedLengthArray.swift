//
//  LXFixedLengthArray.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

/**
 * 统一封装的约束固定长度的数组
 * 使用举例：@LXFixedLengthArray(length: 12) var items: [String]  代表 items 是一个包含 12 个 string 的数组
 */

@propertyWrapper
struct LXFixedLengthArray<T> {
    private var value: [T]
    private let length: Int

    var wrappedValue: [T] {
        get { value }
        set {
            precondition(newValue.count == length, "数组必须正好包含 \(length) 个元素")
            value = newValue
        }
    }

    init(wrappedValue: [T], length: Int) {
        precondition(wrappedValue.count == length, "数组必须正好包含 \(length) 个元素")
        self.length = length
        self.value = wrappedValue
    }
}
