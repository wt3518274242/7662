//
//  DataManager.swift
//  GoldenPassport
//
//  Created by StanZhai on 2017/2/26.
//  Copyright © 2017年 StanZhai. All rights reserved.
//

import Foundation

final class DataManager {
    static let shared = DataManager()
    private let authDataFile = "gp.secrets"
    private let configFile = "config.plist"

    private var authData: [String: String]
    private var config: [String: String]

    private init() {
        authData = [:]
        config = [:]
        authData = loadData(authDataFile)
        config = loadData(configFile)
    }

    func addOTPAuthURL(tag: String, url: String) {
        authData[tag] = url
        saveData(authDataFile, data: authData)
    }
    
    func hasOTPAuthURL(tag: String) -> Bool {
        return authData[tag] != nil
    }

    func removeOTPAuthURL(tag: String) {
        authData.removeValue(forKey: tag)
        saveData(authDataFile, data: authData)
    }

    func allAuthCode() -> [(key: String, value: String)] {
        var result: [(key: String, value: String)] = []
        for d in authData {
            let url = d.value
            
            guard let otpData = OTPAuthURLParser(url) else {
                result.append((key: d.key, value: "<invalid url>"))
                continue
            }
            
            guard let data = OTPAuthURL.base32Decode(otpData.secret) else {
                result.append((key: d.key, value: "<invalid secret>"))
                continue
            }
            
            guard let gen = TOTPGenerator(secret: data,
                                           algorithm: TOTPGenerator.defaultAlgorithm(),
                                           digits: TOTPGenerator.defaultDigits(),
                                           period: TOTPGenerator.defaultPeriod()) else {
                result.append((key: d.key, value: "<generator failed>"))
                continue
            }
            
            guard let code = gen.generateOTP(for: Date()) else {
                result.append((key: d.key, value: "<generate failed>"))
                continue
            }

            result.append((key: d.key, value: code))
        }
        return result
    }

    func dataCount() -> Int {
        return authData.count
    }

    func getHttpServerAutoStart() -> Bool {
        let auto = getConfig("http_server_auto_start")
        if (auto == nil || auto == "true") {
            return true;
        } else {
            return false;
        }
    }

    func saveHttpServerAutoStart(auto: Bool) {
        saveConfig(key: "http_server_auto_start", value: "\(auto)")
    }

    func getHttpServerPort() -> String {
        return getConfig("http_server_port") ?? "\(DEFAULT_HTTP_PORT)"
    }

    func saveHttpServerPort(port: String) {
        saveConfig(key: "http_server_port", value: port)
    }

    func getConfig(_ key: String) -> String? {
        return config[key]
    }

    func saveConfig(key: String, value: String) {
        config[key] = value
        saveData(configFile, data: config)
    }
    
    func importData(dist: URL) -> Int {
        let d = NSKeyedUnarchiver.unarchiveObject(withFile: dist.path)
        guard let data = d as? [String: String] else {
            return 0
        }
        var count = 0;
        for k in data {
            if authData[k.key] == nil {
                authData[k.key] = k.value
                count = count + 1
            }
        }
        saveData(authDataFile, data: authData)
        return count
    }
    
    func exportData(dist: URL) {
        let fileLocation = "\(dataFilePath)\(authDataFile)"
        let fileUrl = URL(fileURLWithPath: fileLocation)
        let manager = FileManager.default
        try? manager.copyItem(at: fileUrl, to: dist)
    }

    private func saveData(_ dataFile: String, data: [String: String]) {
        let fileLocation = "\(dataFilePath)\(dataFile)"
        let fileUrl = URL(fileURLWithPath: fileLocation)
        try? NSKeyedArchiver.archivedData(withRootObject: data).write(to: fileUrl)
    }

    private func loadData(_ dataFile: String) -> [String: String] {
        let fileLocation = "\(dataFilePath)\(dataFile)"
        let d = NSKeyedUnarchiver.unarchiveObject(withFile: fileLocation)
        guard let data = d as? [String: String] else {
            return [:]
        }
        return data
    }

    private var dataFilePath: String {
        let fileManager = FileManager.default
        let paths = NSSearchPathForDirectoriesInDomains(
            Foundation.FileManager.SearchPathDirectory.applicationSupportDirectory,
            Foundation.FileManager.SearchPathDomainMask.userDomainMask,
            true)
        guard let basePath = paths.first else {
            let tempPath = NSTemporaryDirectory()
            return tempPath + "GoldenPassport/"
        }
        let path = basePath + "/GoldenPassport/"
        if !fileManager.fileExists(atPath: path) {
            do {
                try fileManager.createDirectory(atPath: path, withIntermediateDirectories: true, attributes: nil)
            } catch {
                print(error)
            }
        }
        
        return path
    }
    
}
