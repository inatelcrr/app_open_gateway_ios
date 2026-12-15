//
//  UserPhoneInfoManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import Foundation
import OSLog
import SwiftData

enum UserPhoneInfoBlockedReason: String, CaseIterable, Codable {
    case NONE = "NONE"
    case TOO_MANY_ATTEMPTS = "TOO_MANY_ATTEMPTS"

    var localizedString: String {
        switch self {
        case .NONE: return String(localized: "blocked_reason_none")
        case .TOO_MANY_ATTEMPTS: return String(localized: "blocked_reason_too_many_attempts")
        }
    }
}

enum UserPhoneInfoGrantedScope: String, CaseIterable, Codable {
    case READ = "READ"
    case READ_WRITE = "READ_WRITE"

    var localizedString: String {
        switch self {
        case .READ: return String(localized: "granted_scope_read")
        case .READ_WRITE: return String(localized: "granted_scope_read_write")
        }
    }
}

struct UserPhoneInfoApiResponse: Codable {
    let id: String
    let phoneNumber: String
    let group: String
    let mobileCarrier: String
    let isBlocked: Bool
    let blockedReason: UserPhoneInfoBlockedReason
    let createdAt: Double
    let grantedScope: UserPhoneInfoGrantedScope
    let latestOpenGatewayVerification: Double?
    let isSimSwapValid: Bool?
    let latestSimSwapChange: Double?
    let isDeviceSwapValid: Bool?
    let latestDeviceSwap: Double?
    let isNumberVerificationValid: Bool?
}


@Observable
final class UserPhoneInfoManager {
    static let shared = UserPhoneInfoManager()

    @ObservationIgnored
    private let configurationManager = ConfigurationManager.shared

    @ObservationIgnored
    private let authenticationManager = AuthenticationManager.shared

    @ObservationIgnored
    private let rateLimitManager = RateLimitManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "UserPhoneInfoManager",
        category: "UserPhoneInfoManager"
    )

    @ObservationIgnored
    private var modelContext: ModelContext?

    private(set) var userPhoneInfo = SchemaV1.UserPhoneInfoModel.empty
    
    private init() {
    }
    
    func initialize(container: ModelContainer) {
        self.modelContext = container.mainContext
        guard let userPhoneInfo = self.getUserPhoneInfo(userName: self.authenticationManager.userName) else {
            return
        }
        self.userPhoneInfo = userPhoneInfo
    }
        
    func fetchUserPhoneInfo() async -> UserPhoneInfoApiResponse? {
        guard let accessToken = await authenticationManager.getAccessToken(),
              let url = URL(string: "\(configurationManager.appConfig.mobileBaseUrl)userphonesinfo")
        else {
            return nil
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.httpMethod = "GET"

        guard
            let (data, response) = try? await SecureURLSession.shared.data(
                for: request
            )
        else {
            logger.error("Error...")
            return nil
        }

        if await rateLimitManager.handleResponse(data: data, response: response) {
            return nil
        }

        guard let httpResponse = response as? HTTPURLResponse,
            httpResponse.statusCode == 200,
            let userPhoneInfoApiResponse = try? JSONDecoder().decode(
                UserPhoneInfoApiResponse.self,
                from: data
            )
        else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            logger.error("Error - response code: \(statusCode)")
            return nil
        }

        self.userPhoneInfo.id = userPhoneInfoApiResponse.id
        self.userPhoneInfo.phoneNumber = userPhoneInfoApiResponse.phoneNumber
        self.userPhoneInfo.mobileCarrier = userPhoneInfoApiResponse.mobileCarrier
        self.userPhoneInfo.isBlocked = userPhoneInfoApiResponse.isBlocked
        self.userPhoneInfo.blockedReason = userPhoneInfoApiResponse.blockedReason
        self.userPhoneInfo.createdAt = userPhoneInfoApiResponse.createdAt
        self.userPhoneInfo.grantedScope = userPhoneInfoApiResponse.grantedScope
        self.userPhoneInfo.latestOpenGatewayVerification = userPhoneInfoApiResponse.latestOpenGatewayVerification
        self.userPhoneInfo.isSimSwapValid = userPhoneInfoApiResponse.isSimSwapValid
        self.userPhoneInfo.latestSimSwapChange = userPhoneInfoApiResponse.latestSimSwapChange
        self.userPhoneInfo.isDeviceSwapValid = userPhoneInfoApiResponse.isDeviceSwapValid
        self.userPhoneInfo.latestDeviceSwap = userPhoneInfoApiResponse.latestDeviceSwap
        self.userPhoneInfo.isNumberVerificationValid = userPhoneInfoApiResponse.isNumberVerificationValid
        
        self.saveUserPhoneInfo()
                
        return userPhoneInfoApiResponse
    }
    
    func getUserPhoneInfo(userName: String) -> SchemaV1.UserPhoneInfoModel? {
        guard let context = self.modelContext else { return nil }
        
        guard let userPhoneInfo = try? context.fetch(FetchDescriptor<SchemaV1.UserPhoneInfoModel>(
            predicate: #Predicate { $0.id == userName }
        )).first else {
            return nil
        }
        return userPhoneInfo
    }
    
    func saveUserPhoneInfo() {
        guard let context = self.modelContext else { return }

        context.insert(self.userPhoneInfo)
        do {
            try context.save()
            logger.info("User phone info persisted")
        } catch {
            logger.error("Error: \(error)")
        }
    }
    
    func deleteUserPhoneInfo() {
        guard let context = self.modelContext else { return }

        context.delete(userPhoneInfo)
        do {
            try context.save()
            logger.info("User phone info deleted")
        } catch {
            logger.error("Error: \(error)")
        }
    }
}
