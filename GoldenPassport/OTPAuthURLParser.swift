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
        // otpauth://totp/user@host?secret=DA82347xxx&issuer=xxx
        // otpauth://totp/host?secret=ABCDEFG
        
        // 1. 检查 URL 格式是否合法
        guard let url = URL(string: otpAuthURL) else {
            return nil
        }
        
        // 2. 检查 scheme 是否为 otpauth
        guard let scheme = url.scheme, scheme == "otpauth" else {
            return nil
        }
        
        // 3. 检查 host (协议类型: totp/hotp)
        guard let urlHost = url.host, !urlHost.isEmpty else {
            return nil
        }
        protocal = urlHost
        
        // 4. 解析 path 获取 user 和 host
        let pathComponent = url.lastPathComponent
        guard !pathComponent.isEmpty else {
            return nil
        }
        
        let parts = pathComponent.components(separatedBy: "@")
        if parts.count > 1 {
            guard let firstPart = parts.first, !firstPart.isEmpty,
                  let lastPart = parts.last, !lastPart.isEmpty else {
                return nil
            }
            user = firstPart
            host = lastPart
        } else {
            guard let firstPart = parts.first, !firstPart.isEmpty else {
                return nil
            }
            host = firstPart
        }
        
        // 5. 解析 query 获取 secret
        guard let query = url.query, !query.isEmpty else {
            return nil
        }
        
        let queryComponents = query.components(separatedBy: "&")
        var foundSecret: String?
        
        for component in queryComponents {
            if component.hasPrefix("secret=") {
                let keyValue = component.components(separatedBy: "=")
                if keyValue.count >= 2 {
                    foundSecret = keyValue[1]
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
