//
//  KeychainManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 15/09/25.
//

import Foundation
import Security

enum KeychainManagerKeys: String, CaseIterable {
    case idToken = "idToken"
    case accessToken = "accessToken"
    case refreshToken = "refreshToken"
    case phoneNumber = "phoneNumber"
    case tempPhoneNumber = "tempPhoneNumber"
    case authenticatedPhoneNumber = "authenticatedPhoneNumber"
}

final class KeychainManager: @unchecked Sendable {
    static let shared = KeychainManager()

    enum KeychainResult: Error {
        case success
        case duplicatedEntry
        case entryNotFound
        case unknown(OSStatus)
        case dataConversionError
    }
    
    private init(){
    }
    
    func saveOrUpdateValue(value: String, forKey key: KeychainManagerKeys) -> KeychainResult {
        if self.getValue(forKey: key) == nil {
            return self.saveValue(value: value, forKey: key)
        }
        return self.updateValue(value: value, forKey: key)
    }
    
    func saveValue(value: String, forKey key: KeychainManagerKeys) -> KeychainResult {
        guard let data = value.data(using: .utf8) else {
            return .dataConversionError
        }

        let attributes: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: AppInfo.basePackage + "." + key.rawValue,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
               
        let status = SecItemAdd(attributes as CFDictionary, nil)
        
        if status == errSecSuccess {
            return .success
        }
        if status == errSecDuplicateItem {
            return .duplicatedEntry
        }
        return .unknown(status)
    }
    
    func updateValue(value: String, forKey key: KeychainManagerKeys) -> KeychainResult {
        guard let data = value.data(using: .utf8) else {
            return .dataConversionError
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: AppInfo.basePackage + "." + key.rawValue,
        ]
        let attributes: [String: Any] = [kSecValueData as String: data]
                
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecSuccess {
            return .success
        }
        if status == errSecDuplicateItem {
            return .duplicatedEntry
        }
        if status == errSecItemNotFound {
            return .entryNotFound
        }
        return .unknown(status)
    }
    
    func deleteValue(forKey key: KeychainManagerKeys) -> KeychainResult {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: AppInfo.basePackage + "." + key.rawValue,
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status == errSecSuccess {
            return .success
        }
        if status == errSecItemNotFound {
            return .entryNotFound
        }
        return .unknown(status)
    }

    func getValue(forKey key: KeychainManagerKeys) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: AppInfo.basePackage + "." + key.rawValue,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecReturnAttributes as String: true,
            kSecReturnData as String: true,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecSuccess {
            guard let existingItem = item as? [String : Any],
                  let valueData = existingItem[kSecValueData as String] as? Data,
                  let value = String(data: valueData, encoding: String.Encoding.utf8) else {
                return nil
            }
            return value
        }
        return nil
    }
    
    func clearKeychainStore() {
        let _ = self.deleteValue(forKey: .idToken)
        let _ = self.deleteValue(forKey: .accessToken)
        let _ = self.deleteValue(forKey: .refreshToken)
    }
}
