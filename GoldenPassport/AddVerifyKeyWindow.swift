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
        let color = NSColor(calibratedRed: 0.0, green: 0.0, blue: 0.0, alpha: 0.75)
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
            showAlert(message: NSLocalizedString("error_qr_no_file", comment: ""), style: .warning)
            return
        }
        
        guard let ciImage = CIImage(contentsOf: fileURL) else {
            showAlert(message: NSLocalizedString("error_qr_cannot_read", comment: ""), style: .warning)
            return
        }
        
        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyLow])
        
        guard let results = detector?.features(in: ciImage), !results.isEmpty else {
            showAlert(message: NSLocalizedString("error_qr_not_found", comment: ""), style: .warning)
            return
        }
        
        guard let qrFeature = results.last as? CIQRCodeFeature else {
            showAlert(message: NSLocalizedString("error_qr_invalid_feature", comment: ""), style: .warning)
            return
        }
        
        guard let data = qrFeature.messageString else {
            showAlert(message: NSLocalizedString("error_qr_no_data", comment: ""), style: .warning)
            return
        }
        
        otpTextField.stringValue = data
        
        guard let otpInfo = OTPAuthURLParser(data) else {
            showAlert(message: NSLocalizedString("error_qr_parse_failed", comment: ""), style: .warning)
            return
        }
        
        if let user = otpInfo.user {
            tagTextField.stringValue = user + "@" + otpInfo.host
        } else {
            tagTextField.stringValue = otpInfo.host
        }
    }
    
    private func showAlert(message: String, style: NSAlert.Style) {
        let alert: NSAlert = NSAlert()
        alert.addButton(withTitle: NSLocalizedString("button_ok", comment: ""))
        alert.alertStyle = style
        alert.messageText = message
        alert.runModal()
    }
    
    private func showConfirm(title: String, message: String) -> Bool {
        let alert: NSAlert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: NSLocalizedString("button_overwrite", comment: ""))
        alert.addButton(withTitle: NSLocalizedString("button_cancel", comment: ""))
        
        let response = alert.runModal()
        return response == .alertFirstButtonReturn
    }
    
    private enum ValidationError {
        case emptyURL
        case emptyTag
        case invalidScheme
        case parseFailed
        case invalidSecret
    }
    
    private func validateInput(url: String, tag: String) -> ValidationError? {
        if url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .emptyURL
        }
        
        if tag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .emptyTag
        }
        
        if !url.hasPrefix("otpauth://") {
            return .invalidScheme
        }
        
        guard let otpInfo = OTPAuthURLParser(url) else {
            return .parseFailed
        }
        
        if OTPAuthURL.base32Decode(otpInfo.secret) == nil {
            return .invalidSecret
        }
        
        return nil
    }
    
    private func getErrorMessage(for error: ValidationError) -> String {
        switch error {
        case .emptyURL:
            return NSLocalizedString("error_empty_url", comment: "")
        case .emptyTag:
            return NSLocalizedString("error_empty_tag", comment: "")
        case .invalidScheme:
            return NSLocalizedString("error_invalid_url_scheme", comment: "")
        case .parseFailed:
            return NSLocalizedString("error_url_parse_failed", comment: "")
        case .invalidSecret:
            return NSLocalizedString("error_invalid_secret", comment: "")
        }
    }

    @IBAction func okBtnClicked(_ sender: NSButton) {
        let url = otpTextField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let tag = tagTextField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let error = validateInput(url: url, tag: tag) {
            let errorMessage = getErrorMessage(for: error)
            showAlert(message: errorMessage, style: .warning)
            return
        }
        
        if DataManager.shared.hasOTPAuthURL(tag: tag) {
            let title = NSLocalizedString("error_duplicate_tag_title", comment: "")
            let messageFormat = NSLocalizedString("error_duplicate_tag", comment: "")
            let message = String(format: messageFormat, tag)
            
            if !showConfirm(title: title, message: message) {
                return
            }
        }
        
        DataManager.shared.addOTPAuthURL(tag: tag, url: url)
        
        let notificationCenter = NotificationCenter.default
        notificationCenter.post(name: NSNotification.Name(rawValue: "VerifyKeyAdded"), object: nil)
        self.window?.close()
        
        showAlert(message: NSLocalizedString("success_added", comment: ""), style: .informational)
    }
    
    @IBAction func cancelBtnClicked(_ sender: NSButton) {
        self.window?.close()
    }
}
