//
//  NFCNDEFMessage+LXExtention.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/10.
//

import CoreNFC

extension NFCNDEFMessage {
    
    // 判断某个 NFCNDEFMessage 是否和另外一个 NFCNDEFMessage 相等
    func isEqualTo(_ other: NFCNDEFMessage) -> Bool {
        return areNDEFMessagesEqual(self, other)
    }
    
    private func areNDEFMessagesEqual(_ msg1: NFCNDEFMessage?, _ msg2: NFCNDEFMessage?) -> Bool {
        guard let msg1 = msg1, let msg2 = msg2 else {
            return false
        }
        
        // 数量不同，必不相等
        if msg1.records.count != msg2.records.count {
            return false
        }
        
        for (record1, record2) in zip(msg1.records, msg2.records) {
            if !arePayloadsEqual(record1, record2) {
                return false
            }
        }
        return true
    }

    private func arePayloadsEqual(_ p1: NFCNDEFPayload, _ p2: NFCNDEFPayload) -> Bool {
        return p1.typeNameFormat == p2.typeNameFormat &&
               p1.type == p2.type &&
               p1.identifier == p2.identifier &&
               p1.payload == p2.payload
    }
}
