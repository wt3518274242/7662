//
//  AddVerifyKeyController.swift
//  GoldenPassport
//
//  Created by StanZhai on 2017/2/25.
//  Copyright © 2017年 StanZhai. All rights reserved.
//

import Cocoa
import CoreImage

class AddVerifyKeyWindow: NSWindowController, NSWindowDelegate {
    @IBOutlet weak var otpTextField: NSTextField!
    @IBOutlet weak var tagTextField: NSTextField!
    
    override var windowNibName : String! {
        return "AddVerifyKeyWindow"
    }
    
    override func windowDidLoad() {
        super.windowDidLoad()
        self.window?.isOpaque = false
        //self.window?.titlebarAppearsTransparent = true
        //self.window?.styleMask = [window!.styleMask, .fullSizeContentView]
        let color = NSColor(calibratedRed: 0.0, green: 0.0, blue: 0.0, alpha: 0.75)
        //self.window?.backgroundColor = color
        self.window?.isMovableByWindowBackground = true
        self.window?.center()
    }
    
    func clearTextField() {
        otpTextField.stringValue = ""
        tagTextField.stringValue = ""
    }
    
    @IBAction func selectPicClicked(_ sender: NSButton) {
        let openPanel = NSOpenPanel()
        openPanel.allowedFileTypes = NSImage.imageTypes
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.canCreateDirectories = false
        openPanel.canChooseFiles = true
        
        let i = openPanel.runModal()
        if i == NSApplication.ModalResponse.cancel {
            return
        }
        
        guard let fileURL = openPanel.url else {
            showAlert(message: "无法获取选择的文件路径")
            return
        }
        
        guard let ciImage = CIImage(contentsOf: fileURL) else {
            showAlert(message: "无法读取图片文件")
            return
        }
        
        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyLow])
        
        guard let results = detector?.features(in: ciImage), !results.isEmpty else {
            showAlert(message: "图片中未识别到二维码")
            return
        }
        
        guard let qrFeature = results.last as? CIQRCodeFeature else {
            showAlert(message: "二维码特征识别失败")
            return
        }
        
        guard let data = qrFeature.messageString else {
            showAlert(message: "二维码中没有有效数据")
            return
        }
        
        otpTextField.stringValue = data
        
        guard let otpInfo = OTPAuthURLParser(data) else {
            showAlert(message: "无法解析二维码中的 OTPAuth URL")
            return
        }
        
        if let user = otpInfo.user {
            tagTextField.stringValue = user + "@" + otpInfo.host
        } else {
            tagTextField.stringValue = otpInfo.host
        }
    }
    
    private func showAlert(message: String) {
        let alert: NSAlert = NSAlert()
        alert.addButton(withTitle: "确定")
        alert.alertStyle = NSAlert.Style.warning
        alert.messageText = message
        alert.runModal()
    }

    @IBAction func okBtnClicked(_ sender: NSButton) {
        let url = otpTextField.stringValue
        let tag = tagTextField.stringValue
        
        let alert: NSAlert = NSAlert()
        alert.addButton(withTitle: "确定")
        alert.alertStyle = NSAlert.Style.informational
        
        var isValid = false
        if let otpInfo = OTPAuthURLParser(url) {
            isValid = OTPAuthURL.base32Decode(otpInfo.secret) != nil
        }
        
        if isValid {
            DataManager.shared.addOTPAuthURL(tag: tag, url: url)
            
            let notificationCenter = NotificationCenter.default
            notificationCenter.post(name: NSNotification.Name(rawValue: "VerifyKeyAdded"), object: nil)
            self.window?.close()
            
            alert.messageText = "添加成功，请到状态栏菜单查看。"
        } else {
            alert.messageText = "无法解析密钥，请检查OTPAuth URL。"
            alert.alertStyle = NSAlert.Style.warning
        }
        
        alert.runModal()
    }
    
    @IBAction func cancelBtnClicked(_ sender: NSButton) {
        self.window?.close()
    }
}
