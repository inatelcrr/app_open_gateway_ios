//
//  RideSharingManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 13/07/26.
//

import Foundation
import OSLog

// MARK: - DTOs

enum RideSharingErrorStatus: String, Codable {
    case none = "NONE"
    case transactionNotFound = "TRANSACTION_NOT_FOUND"
    case wrongFlowType = "WRONG_FLOW_TYPE"
    case wrongPhoneNumber = "WRONG_PHONE_NUMBER"
    case noAuthorizationCode = "NO_AUTHORIZATION_CODE"
    case rideNotFound = "RIDE_NOT_FOUND"
    case passengerRegistrationNotFound = "PASSENGER_REGISTRATION_NOT_FOUND"
    case passengerNameNotMatch = "PASSENGER_NAME_NOT_MATCH"
    case passengerDocumentNotMatch = "PASSENGER_DOCUMENT_NOT_MATCH"
    case passengerVerificationsFailed = "PASSENGER_VERIFICATIONS_FAILED"
    case missingDriverPhoneNumber = "MISSING_DRIVER_PHONE_NUMBER"
    case failedToSendSmsCodeVerification = "FAILED_TO_SEND_SMS_CODE_VERIFICATION"
    case driverPhoneNumberSmsCodeVerificationFailed = "DRIVER_PHONE_NUMBER_SMS_CODE_VERIFICATION_FAILED"
    case invalidRequestBody = "INVALID_REQUEST_BODY"
    case userBlocked = "USER_BLOCKED"
    case failedResolvingDriverCarrier = "FAILED_RESOLVING_DRIVER_CARRIER"
    case missingSmsVerificationCode = "MISSING_SMS_VERIFICATION_CODE"

    var localizedDescription: String {
        switch self {
        case .none: return ""
        case .transactionNotFound: return String(localized: "ride_error_transaction_not_found")
        case .wrongFlowType: return String(localized: "ride_error_wrong_flow")
        case .wrongPhoneNumber: return String(localized: "ride_error_wrong_phone")
        case .noAuthorizationCode: return String(localized: "ride_error_no_auth_code")
        case .rideNotFound: return String(localized: "ride_error_not_found")
        case .passengerRegistrationNotFound: return String(localized: "ride_error_registration_not_found")
        case .passengerNameNotMatch: return String(localized: "ride_error_name_not_match")
        case .passengerDocumentNotMatch: return String(localized: "ride_error_document_not_match")
        case .passengerVerificationsFailed: return String(localized: "ride_error_verifications_failed")
        case .missingDriverPhoneNumber: return String(localized: "ride_error_missing_driver_phone")
        case .failedToSendSmsCodeVerification: return String(localized: "ride_error_sms_send_failed")
        case .driverPhoneNumberSmsCodeVerificationFailed: return String(localized: "ride_error_sms_validation_failed")
        case .invalidRequestBody: return String(localized: "ride_error_invalid_request")
        case .userBlocked: return String(localized: "ride_error_user_blocked")
        case .failedResolvingDriverCarrier: return String(localized: "ride_error_carrier_resolve_failed")
        case .missingSmsVerificationCode: return String(localized: "ride_error_missing_sms_code")
        }
    }
}

struct DriverValidationRequest: Codable {
    let phoneNumber: String?
    let smsVerificationCode: String?
}

struct RideSharingApiRequest: Codable {
    let rideId: String
    let transactionId: String
    let step: Int
    let stepTicket: String
    let driverValidationRequest: DriverValidationRequest?
}

struct RideSharingApiRequestWrapper: Codable {
    let data: RideSharingApiRequest
}

struct RideSharingApiResponse: Codable {
    let rideId: String
    let passengerVerifications: PassengerVerifications?
    let driverVerifications: DriverVerifications?
    let nextStepTicket: String?
    let errorStatus: RideSharingErrorStatus
}

struct PassengerVerifications: Codable {
    let phoneNumberVerified: Bool?
    let simSwapValid: Bool?
    let deviceSwapValid: Bool?
    let userRegistrationValid: Bool?
    let approved: Bool?
}

struct DriverVerifications: Codable {
    let simSwaped: Bool?
    let deviceSwaped: Bool?
    let callInProgress: Bool?
    let inboundCall: Bool?
    let callDuration: Int?
    let callStartTime: Int?
}

// MARK: - Result Types

enum RideStepResult {
    case success(RideSharingApiResponse)
    case tooManyRequests
    case noMobileConnection(title: String, description: String)
    case failure(String)
}

enum RideOperationResult {
    case ok(RideSharingApiResponse, transactionId: String)
    case error(title: String, description: String)
    case noMobileConnection(title: String, description: String)
    case tooManyRequests
}

// MARK: - Manager

final class RideSharingManager {
    static let shared = RideSharingManager()

    private let configurationManager = ConfigurationManager.shared
    private let authenticationManager = AuthenticationManager.shared
    private let networkManager = NetworkManager.shared
    private let rateLimitManager = RateLimitManager.shared
    private let tipsManager = TipsManager.shared

    private let logger = Logger(
        subsystem: "RideSharingManager",
        category: "RideSharing"
    )

    private init() {}

    // MARK: - Public Methods

    func startRideVerification(rideId: String) async -> RideOperationResult {
        let isConnectedOnlyToCellular = await networkManager.isConnectedOnlyToCellular()
        if !isConnectedOnlyToCellular {
            return .noMobileConnection(
                title: String(localized: "ride_verification_failed"),
                description: String(localized: "ride_no_cellular_connection")
            )
        }

        let phoneNumber = authenticationManager.phoneNumber
        guard !phoneNumber.isEmpty else {
            return .error(
                title: String(localized: "ride_verification_failed"),
                description: String(localized: "ride_verification_failed")
            )
        }

        let authorizationCodeResult = await authenticationManager.startAuthorizationCodeFlow(
            phoneNumber: phoneNumber,
            authorizationCodeFlow: .RIDE_SHARING
        )

        let transactionResponse: AuthCodeTransactionResponse
        switch authorizationCodeResult {
        case .ok(let response):
            transactionResponse = response
        case .unsupportedFlow(let title, let description):
            return .error(title: title, description: description)
        case .error(let title, let description):
            return .error(title: title, description: description)
        }

        let stepResult = await executeStep(
            rideId: rideId,
            step: 1,
            transactionId: transactionResponse.transactionId,
            stepTicket: transactionResponse.stepTicket ?? ""
        )

        switch stepResult {
        case .success(let response):
            await tipsManager.incrementNewOperations()
            return .ok(response, transactionId: transactionResponse.transactionId)
        case .tooManyRequests:
            return .tooManyRequests
        case .noMobileConnection(let title, let description):
            return .noMobileConnection(title: title, description: description)
        case .failure(let message):
            return .error(
                title: String(localized: "ride_verification_failed"),
                description: message
            )
        }
    }

    func sendDriverSmsCode(
        rideId: String,
        transactionId: String,
        stepTicket: String,
        driverPhoneNumber: String
    ) async -> RideOperationResult {
        let stepResult = await executeStep(
            rideId: rideId,
            step: 2,
            transactionId: transactionId,
            stepTicket: stepTicket,
            driverValidationRequest: DriverValidationRequest(
                phoneNumber: driverPhoneNumber,
                smsVerificationCode: nil
            )
        )

        switch stepResult {
        case .success(let response):
            await tipsManager.incrementNewOperations()
            return .ok(response, transactionId: transactionId)
        case .tooManyRequests:
            return .tooManyRequests
        case .noMobileConnection(let title, let description):
            return .noMobileConnection(title: title, description: description)
        case .failure(let message):
            return .error(
                title: String(localized: "ride_verification_failed"),
                description: message
            )
        }
    }

    func validateDriverSmsCode(
        rideId: String,
        transactionId: String,
        stepTicket: String,
        smsCode: String
    ) async -> RideOperationResult {
        let stepResult = await executeStep(
            rideId: rideId,
            step: 3,
            transactionId: transactionId,
            stepTicket: stepTicket,
            driverValidationRequest: DriverValidationRequest(
                phoneNumber: nil,
                smsVerificationCode: smsCode
            )
        )

        switch stepResult {
        case .success(let response):
            await tipsManager.incrementNewOperations()
            return .ok(response, transactionId: transactionId)
        case .tooManyRequests:
            return .tooManyRequests
        case .noMobileConnection(let title, let description):
            return .noMobileConnection(title: title, description: description)
        case .failure(let message):
            return .error(
                title: String(localized: "ride_verification_failed"),
                description: message
            )
        }
    }

    // MARK: - Private Methods

    private func executeStep(
        rideId: String,
        step: Int,
        transactionId: String,
        stepTicket: String,
        driverValidationRequest: DriverValidationRequest? = nil
    ) async -> RideStepResult {
        guard let accessToken = await authenticationManager.getAccessToken(),
              let url = URL(string: "\(configurationManager.appConfig.mobileBaseUrl)genericdemo2")
        else {
            return .failure(String(localized: "ride_verification_failed"))
        }

        let requestBody = RideSharingApiRequestWrapper(
            data: RideSharingApiRequest(
                rideId: rideId,
                transactionId: transactionId,
                step: step,
                stepTicket: stepTicket,
                driverValidationRequest: driverValidationRequest
            )
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
            let (data, response) = try await SecureURLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(String(localized: "ride_verification_failed"))
            }

            if await rateLimitManager.handleResponse(data: data, response: response) {
                return .tooManyRequests
            }

            guard httpResponse.statusCode == 200 || httpResponse.statusCode == 201 else {
                logger.error("Ride step \(step) failed with status \(httpResponse.statusCode)")
                return .failure(String(localized: "ride_verification_failed"))
            }

            let decoded = try JSONDecoder().decode(RideSharingApiResponse.self, from: data)
            return .success(decoded)
        } catch {
            logger.error("Ride step \(step) failed: \(error.localizedDescription)")
            return .failure(String(localized: "ride_verification_failed"))
        }
    }
}
