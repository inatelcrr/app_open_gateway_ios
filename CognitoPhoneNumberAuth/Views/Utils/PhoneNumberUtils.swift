//
//  PhoneNumberUtils.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 13/07/26.
//

import Foundation

/// Validates that a phone number contains only digits and has 10-11 characters
/// (Brazilian phone numbers without the country code).
func isValidPhoneNumber(_ number: String) -> Bool {
    let pattern = #"^[0-9]{10,11}$"#
    return number.range(of: pattern, options: .regularExpression) != nil
}

/// Formats a local phone number for the backend by prepending +55 (Brazil country code).
func formatPhoneNumberForBackend(_ number: String) -> String {
    let digitsOnly = number.filter { $0.isNumber }
    return "+55\(digitsOnly)"
}

/// Sanitizes a phone number by trimming whitespace and removing any non-digit characters.
func sanitizePhoneNumber(_ number: String) -> String {
    let trimmed = number.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.filter { $0.isNumber }
}
