//
//  TipsManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 13/07/26.
//

import Foundation
import OSLog

@MainActor
@Observable
final class TipsManager {
    static let shared = TipsManager()

    private(set) var newOperations: Int = 0
    private(set) var newSignIn: Bool = false

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "TipsManager",
        category: "Tips"
    )

    private init() {}

    func incrementNewOperations(_ count: Int = 1) {
        guard count > 0 else { return }
        newOperations += count
        logger.info("New operations incremented by \(count). Total: \(self.newOperations)")

        Task {
            try? await Task.sleep(for: .seconds(5))
            await OperationsManager.shared.fetchOperationsAndSave()
        }
    }

    func clearNewOperations() {
        newOperations = 0
    }

    func setNewSignIn() {
        newSignIn = true
    }

    func clearSignIn() {
        newSignIn = false
    }
}
