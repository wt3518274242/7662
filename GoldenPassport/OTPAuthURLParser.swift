//
//  OTPAuthURLParser.swift
//  GoldenPassport
//
//  Created by StanZhai on 2017/2/26.
//  Copyright © 2017年 StanZhai. All rights reserved.
//

import Foundation

class OTPAuthURLParser {
    var protocal: String
    var user: String?
    var host: String
    var secret: String
    
    init?(_ otpAuthURL: String) {
        // 标准 OTPAuth URL 格式:
        // otpauth://totp/[issuer:]label?secret=xxx&issuer=xxx
        // otpauth://totp/user@host?secret=xxx
        // otpauth://totp/host?secret=xxx
        
        // 1. 检查 URL 格式和 scheme
        guard otpAuthURL.hasPrefix("otpauth://") else {
            return nil
        }
        
        // 2. 手动解析 URL（避免 URL 类对非标准 scheme 的解析问题）
        // 移除 "otpauth://" 前缀
        let contentStart = otpAuthURL.index(otpAuthURL.startIndex, offsetBy: 10)
        let content = String(otpAuthURL[contentStart...])
        
        // 3. 解析 type (totp/hotp)
        guard let firstSlashIndex = content.firstIndex(of: "/") else {
            return nil
        }
        
        let type = String(content[..<firstSlashIndex])
        guard type == "totp" || type == "hotp" else {
            return nil
        }
        protocal = type
        
        // 4. 解析 path 和 query 部分
        let afterType = content[firstSlashIndex...]
        
        // 找到 path 开始位置（跳过前导斜杠）
        var pathStart = afterType.index(after: firstSlashIndex)
        while pathStart < afterType.endIndex && afterType[pathStart] == "/" {
            pathStart = afterType.index(after: pathStart)
        }
        
        if pathStart >= afterType.endIndex {
            return nil
        }
        
        let pathAndQuery = afterType[pathStart...]
        
        // 分离 path 和 query
        var path: String
        var query: String?
        
        if let queryStartIndex = pathAndQuery.firstIndex(of: "?") {
            path = String(pathAndQuery[..<queryStartIndex])
            let queryContentStart = pathAndQuery.index(after: queryStartIndex)
            if queryContentStart < pathAndQuery.endIndex {
                query = String(pathAndQuery[queryContentStart...])
            }
        } else {
            path = String(pathAndQuery)
            query = nil
        }
        
        // 5. 解码 path（处理 URL 编码字符如 %20 空格）
        guard let decodedPath = path.removingPercentEncoding, !decodedPath.isEmpty else {
            return nil
        }
        
        // 6. 解析 user 和 host
        // 策略：只分割第一个 @，支持邮箱格式（如 user@example.com）
        // 同时支持标准格式（如 Issuer:user@example.com）
        if let atIndex = decodedPath.firstIndex(of: "@") {
            let userPart = String(decodedPath[..<atIndex])
            let hostPart = String(decodedPath[decodedPath.index(after: atIndex)...])
            
            if !userPart.isEmpty && !hostPart.isEmpty {
                user = userPart
                host = hostPart
            } else if !userPart.isEmpty {
                user = nil
                host = userPart
            } else if !hostPart.isEmpty {
                user = nil
                host = hostPart
            } else {
                return nil
            }
        } else {
            user = nil
            host = decodedPath
        }
        
        // 7. 解析 query 获取 secret
        guard let queryString = query, !queryString.isEmpty else {
            return nil
        }
        
        let queryComponents = queryString.components(separatedBy: "&")
        var foundSecret: String?
        
        for component in queryComponents {
            if component.hasPrefix("secret=") {
                let keyValue = component.components(separatedBy: "=")
                if keyValue.count >= 2 {
                    let secretPart = keyValue[1]
                    foundSecret = secretPart.removingPercentEncoding ?? secretPart
                    break
                }
            }
        }
        
        guard let secretValue = foundSecret, !secretValue.isEmpty else {
            return nil
        }
        secret = secretValue
    }
}
