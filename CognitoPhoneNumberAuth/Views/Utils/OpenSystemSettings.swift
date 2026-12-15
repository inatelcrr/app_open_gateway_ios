//
//  OpenSystemSettings.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 17/11/25.
//

import Foundation
import SwiftUI

func openAppSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
    }
}

func buildOpenSettingsMessage(alertMessage: String) -> String {
    return """
    \(alertMessage)
    
    To execute this operation, please enable only the cellular data network which this phone number belongs to. You also need to turn off WiFi connection. 
    
    Please open the Settings app and:
    - Enable Cellular Data under "Cellular"
    - Disable Wi-Fi under "Wi-Fi"
    """
}
