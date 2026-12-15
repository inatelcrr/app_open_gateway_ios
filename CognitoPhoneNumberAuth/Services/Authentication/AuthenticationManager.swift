//
//  AuthenticationManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 15/09/25.
//

import AWSCognitoIdentityProvider
import Foundation
import JWTDecode
import Network
import OSLog
import UIKit

enum AuthOperationResult {
    case ok
    case error(title: String, description: String)
    case noMobileConnection(title: String, description: String)
}

struct AuthCodeTransactionRequest: Codable {
    let phoneNumber: String
    let deviceType: String
    let flowType: AuthorizationCodeFlow
}

struct AuthCodeTransactionResponse: Codable {
    let transactionId: String
    let expiresInSeconds: Int
    let mobileCarrier: String
    let baseUrl: String
    let apiUrl: String
    let clientId: String
    let state: String
    let stepTicket: String?
    let resolvedFlow: ResolvedFlow?
}

enum ResolvedFlow: String, CaseIterable, Codable {
    case FLOW_A = "FLOW_A"
    case FLOW_B = "FLOW_B"
}

enum AuthorizationCodeFlow: String, CaseIterable, Codable {
    case SIGNIN = "SIGNIN"
    case SIGNIN_CD = "SIGNIN_CD"
    case SIGNUP = "SIGNUP"
    case SIGNUP_CD = "SIGNUP_CD"
    case PHONE_NUMBER_VERIFICATION = "PHONE_NUMBER_VERIFICATION"
    case PHONE_NUMBER_ASSOCIATION = "PHONE_NUMBER_ASSOCIATION"
    case DEMO1 = "DEMO1"
    case PIX_TRANSFER = "PIX_TRANSFER"
    case KYC_MATCH = "KYC_MATCH"
    case RIDE_SHARING = "RIDE_SHARING"
    case OTHER = "OTHER"
}

struct SignInAnswerWithAuthorizationCode: Codable {
    let transactionId: String
    let flowType: AuthorizationCodeFlow
    let authorizationCodeCds: String?
    let subscription1: Bool
}

enum AuthorizationCodeTransactionResult {
    case ok(AuthCodeTransactionResponse)
    case unsupportedFlow(title: String, description: String)
    case error(title: String, description: String)
}

enum AuthorizationCodeFlowResult {
    case ok
    case error(title: String, description: String)
}

enum AuthState {
    case welcome
    case signIn
    case signUp
    case loggedIn
}

@MainActor
@Observable final class AuthenticationManager {
    static let shared = AuthenticationManager()

    private(set) var isStarting = true
    private(set) var isLogged: Bool = false
    private(set) var authState: AuthState = .welcome

    @ObservationIgnored
    private(set) var phoneNumber: String = ""
    @ObservationIgnored
    private(set) var userName: String = ""
    @ObservationIgnored
    private let keychainManager = KeychainManager.shared
    @ObservationIgnored
    private let networkManager = NetworkManager.shared
    @ObservationIgnored
    private let configurationManager = ConfigurationManager.shared
    @ObservationIgnored
    private let rateLimitManager = RateLimitManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "AuthenticationManager",
        category: "Authentication"
    )

    private init() {
    }

    func initialize() async {
        // On app open, force a token refresh when the access token has expired instead of
        // signing the user out. With the shorter 15-min access token (R12), reopening the app
        // after expiry must renew via the refresh token (same behavior as the Android client).
        await self.fetchAuthUser(forceRefresh: true)
        self.isStarting = false
    }

    private func setUserLoggedIn(
        phoneNumber: String,
        userName: String
    ) {
        self.phoneNumber = phoneNumber
        self.userName = userName
        self.authState = .loggedIn
        self.isLogged = true
    }

    func showWelcome() {
        self.authState = .welcome
    }

    func showSignUp() {
        self.authState = .signUp
    }

    func showSignIn() {
        self.authState = .signIn
    }

    private func clearUserAuthenticationInfo() {
        self.keychainManager.clearKeychainStore()
        self.isLogged = false
        self.phoneNumber = ""
        self.userName = ""
        self.authState = .welcome
    }

    func fetchAuthUser(forceRefresh: Bool = false) async {
        guard let accessToken = keychainManager.getValue(forKey: .accessToken),
            let idToken = keychainManager.getValue(forKey: .idToken)
        else {
            await self.setUserLoggedOut()
            return
        }

        do {
            let decodedIdToken = try decode(jwt: idToken)
            let decodedAccessToken = try decode(jwt: accessToken)

            guard let userName = decodedIdToken["cognito:username"].string,
                let phoneNumber = decodedIdToken["phone_number"].string,
                let accessTokenExpiresAt = decodedAccessToken.expiresAt
            else {
                await self.setUserLoggedOut()
                return
            }

            if accessTokenExpiresAt < .now.addingTimeInterval(.minutes(1)) {
                if forceRefresh {
                    guard
                        let refreshToken = keychainManager.getValue(
                            forKey: .refreshToken
                        )
                    else {
                        await self.setUserLoggedOut()
                        return
                    }

                    if case .ok = await self.refreshToken(
                        refreshToken: refreshToken
                    ) {
                        await self.fetchAuthUser(forceRefresh: false)
                    } else {
                        await self.setUserLoggedOut()
                        return
                    }
                } else {
                    await self.setUserLoggedOut()
                    return
                }
            } else {
                self.setUserLoggedIn(
                    phoneNumber: phoneNumber,
                    userName: userName
                )
            }
        } catch {
            logger.error("Failed to decode tokens or fetch auth user: \(error.localizedDescription)")
            await self.setUserLoggedOut()
            return
        }
    }

    private func refreshToken(refreshToken: String) async -> AuthOperationResult
    {
        do {
            let cognitoClient =
                try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                    region: configurationManager.appConfig.awsRegion
                )

            let input = InitiateAuthInput(
                authFlow: .refreshTokenAuth,
                authParameters: ["REFRESH_TOKEN": refreshToken],
                clientId: configurationManager.appConfig.cognitoClientId
            )

            let response = try await cognitoClient.initiateAuth(input: input)

            if let authResult = response.authenticationResult {
                if let newAccessToken = authResult.accessToken {
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: newAccessToken,
                        forKey: .accessToken
                    )
                } else {
                    let _ = self.keychainManager.deleteValue(
                        forKey: .accessToken
                    )
                }

                if let newIdToken = authResult.idToken {
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: newIdToken,
                        forKey: .idToken
                    )
                } else {
                    let _ = self.keychainManager.deleteValue(forKey: .idToken)
                }

                if let newRefreshToken = authResult.refreshToken {
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: newRefreshToken,
                        forKey: .refreshToken
                    )
                }
                return .ok
            } else {
                logger.error("Refresh token failed: AuthenticationResult is null")
                return .error(
                    title: String(localized: "operation_failed"),
                    description: String(localized: "failed_refresh_token")
                )
            }
        } catch _ as NotAuthorizedException {
            logger.error("Refresh token failed - Not Authorized")
            return .error(
                title: String(localized: "session_expired"),
                description: String(localized: "session_expired_sign_in_again")
            )
        } catch _ as InvalidParameterException {
            logger.error("Refresh token failed - Invalid Parameter")
            return .error(
                title: String(localized: "session_expired"),
                description: String(localized: "failed_refresh_token_invalid_parameter")
            )
        } catch _ as TooManyRequestsException {
            logger.error("Refresh token failed - Too Many Requests")
            return .error(
                title: String(localized: "session_expired"),
                description: String(localized: "too_many_requests_try_again_later")
            )
        } catch {
            logger.error("Refresh token failed: \(error.localizedDescription)")
            return .error(
                title: String(localized: "session_expired"),
                description: String(localized: "unexpected_error_refreshing_token")
            )
        }
    }

    func signOut() async -> AuthOperationResult {
        guard
            let accessToken = self.keychainManager.getValue(
                forKey: .accessToken
            )
        else {
            await self.setUserLoggedOut()
            logger.error("Sign out - Access token not found")
            return .ok
        }

        do {
            let cognitoClient =
                try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                    region: configurationManager.appConfig.awsRegion
                )

            let input = GlobalSignOutInput(accessToken: accessToken)
            let _ = try await cognitoClient.globalSignOut(input: input)
            await self.setUserLoggedOut()
            return .ok
        } catch _ as NotAuthorizedException {
            await self.setUserLoggedOut()
            logger.error("Global sign out failed - Not Authorized")
            return .ok
        } catch _ as InvalidParameterException {
            await self.setUserLoggedOut()
            logger.error("Global sign out failed - Invalid Parameter")
            return .error(
                title: String(localized: "sign_out_failed"),
                description: String(localized: "internal_error_invalid_parameter")
            )
        } catch _ as TooManyRequestsException {
            await self.setUserLoggedOut()
            logger.error("Global sign out failed - Too Many Requests")
            return .error(
                title: String(localized: "sign_out_failed"),
                description: String(localized: "too_many_requests_try_again_later")
            )
        } catch {
            await self.setUserLoggedOut()
            logger.error("Global sign out failed: \(error.localizedDescription)")
            return .error(
                title: String(localized: "sign_out_failed"),
                description: String(localized: "unexpected_error_occurred")
            )
        }
    }

    private func setUserLoggedOut() async {
        if case .loggedIn = self.authState {
            UserPhoneInfoManager.shared.deleteUserPhoneInfo()
            KycMatchManager.shared.deleteKycMatch()
            
            self.clearUserAuthenticationInfo()
        }
    }

    func getAccessToken() async -> String? {
        guard let accessToken = keychainManager.getValue(forKey: .accessToken) else {
            await fetchAuthUser(forceRefresh: true)
            return keychainManager.getValue(forKey: .accessToken)
        }

        do {
            let decodedToken = try decode(jwt: accessToken)
            if let expiresAt = decodedToken.expiresAt,
               expiresAt < .now.addingTimeInterval(.minutes(1))
            {
                await fetchAuthUser(forceRefresh: true)
                return keychainManager.getValue(forKey: .accessToken)
            }
            return accessToken
        } catch {
            await fetchAuthUser(forceRefresh: true)
            return keychainManager.getValue(forKey: .accessToken)
        }
    }

    private static func generateSecureRandomPassword() -> String {
        let chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@#$%&*"
        var password = ""
        for _ in 0..<32 {
            let randomIndex = Int.random(in: 0..<chars.count)
            password.append(chars[chars.index(chars.startIndex, offsetBy: randomIndex)])
        }
        return password
    }

    func signIn(phoneNumber: String, subscription1: Bool) async -> AuthOperationResult {
        logger.info("Signing in the user - starting the authorization code flow")
        let transactionResult = await self.startAuthorizationCodeFlow(
            phoneNumber: phoneNumber,
            authorizationCodeFlow: .SIGNIN
        )
        logger.info("User signin - authorization code transaction finished")

        switch transactionResult {
        case .ok(let transactionResponse):
            // R05: the server decides whether this phone number requires signup or signin
            // (no anonymous user-existence lookup from the client). When the backend resolves
            // the flow to SIGNUP, perform the Cognito sign up step first, then continue with
            // the sign in challenge.
            var signInTransactionId = transactionResponse.transactionId

            if transactionResponse.resolvedFlow == .FLOW_A {
                logger.info("Server resolved the flow to sign-up (FLOW_A) - signing up the user before sign in")
                let signUpResult = await self.performCognitoSignUp(
                    phoneNumber: phoneNumber,
                    transactionId: signInTransactionId
                )
                switch signUpResult {
                case .ok:
                    logger.info("Sign up step completed - continuing with sign in")
                case .error(let title, let description):
                    // The standalone signUp() surfaces an existing user as an error with this
                    // description; in the sign in flow it just means we can proceed to sign in.
                    if description == String(localized: "user_already_exists") {
                        logger.info("User already exists - continuing with sign in")
                    } else {
                        return .error(title: title, description: description)
                    }
                case .noMobileConnection(let title, let description):
                    return .noMobileConnection(title: title, description: description)
                }

                // The sign up step consumes (and the backend deletes) the authorization code
                // transaction created above, so a fresh SIGNIN transaction is needed for the
                // sign in challenge. This mirrors the web client, where signup and signin are
                // separate transactions.
                logger.info("Starting a new SIGNIN authorization code transaction after sign up")
                let signInTransactionResult = await self.startAuthorizationCodeFlow(
                    phoneNumber: phoneNumber,
                    authorizationCodeFlow: .SIGNIN
                )
                switch signInTransactionResult {
                case .ok(let signInTransactionResponse):
                    signInTransactionId = signInTransactionResponse.transactionId
                case .error(let title, let description):
                    return .error(title: title, description: description)
                case .unsupportedFlow(let title, let description):
                    return .error(title: title, description: description)
                }
            }

            do {
                let cognitoClient =
                    try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                        region: configurationManager.appConfig.awsRegion
                    )

                logger.info("Initiating the authentication process")
                let initRequest = InitiateAuthInput(
                    authFlow: .customAuth,
                    authParameters: ["USERNAME": phoneNumber],
                    clientId: configurationManager.appConfig.cognitoClientId
                )
                let initResponse = try await cognitoClient.initiateAuth(
                    input: initRequest
                )

                logger.info("Responding to the challenge request")
                let answer = SignInAnswerWithAuthorizationCode(
                    transactionId: signInTransactionId,
                    flowType: .SIGNIN,
                    authorizationCodeCds: nil,
                    subscription1: subscription1
                )
                let answerJson = try JSONEncoder().encode(answer)
                let answerString = String(data: answerJson, encoding: .utf8) ?? ""

                let challengeRequest = RespondToAuthChallengeInput(
                    challengeName: .customChallenge,
                    challengeResponses: [
                        "USERNAME": phoneNumber,
                        "ANSWER": answerString,
                    ],
                    clientId: configurationManager.appConfig.cognitoClientId,
                    session: initResponse.session
                )
                let finalResponse = try await cognitoClient.respondToAuthChallenge(
                    input: challengeRequest
                )

                logger.info("Response received")

                if let authenticationResult = finalResponse.authenticationResult,
                    let accessToken = authenticationResult.accessToken,
                    let idToken = authenticationResult.idToken,
                    let refreshToken = authenticationResult.refreshToken
                {
                    logger.info("User authenticated")
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: accessToken,
                        forKey: .accessToken
                    )
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: idToken,
                        forKey: .idToken
                    )
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: refreshToken,
                        forKey: .refreshToken
                    )

                    await self.fetchAuthUser()

                    logger.info("Sign in succeed")
                    return .ok
                } else {
                    logger.error("Sign in failed - No authentication result received")
                    return .error(
                        title: String(localized: "sign_in_failed"),
                        description: String(localized: "no_authentication_result")
                    )
                }
            } catch _ as NotAuthorizedException {
                logger.error("Sign in failed - Invalid credentials or challenge answer")
                return .error(
                    title: String(localized: "sign_in_failed"),
                    description: String(localized: "invalid_credentials_or_challenge")
                )
            } catch _ as CodeMismatchException {
                logger.error("Sign in failed - Wrong verification code")
                return .error(
                    title: String(localized: "sign_in_failed"),
                    description: String(localized: "wrong_verification_code")
                )
            } catch _ as ExpiredCodeException {
                logger.error("Sign in failed - Challenge expired")
                return .error(
                    title: String(localized: "sign_in_failed"),
                    description: String(localized: "challenge_expired")
                )
            } catch _ as TooManyRequestsException {
                logger.error("Sign in failed - Rate limit exceeded")
                return .error(
                    title: String(localized: "sign_in_failed"),
                    description: String(localized: "too_many_requests_try_again_later")
                )
            } catch {
                logger.error("Sign in failed: \(error.localizedDescription)")
                return .error(
                    title: String(localized: "sign_in_failed"),
                    description: String(localized: "failed_sign_in_user")
                )
            }

        case .error(let title, let description):
            logger.error("Sign in failed - \(title) - \(description)")
            return .error(title: title, description: description)

        case .unsupportedFlow(let title, let description):
            logger.error("Unsupported flow")
            return .error(title: title, description: description)
        }
    }

    @discardableResult
    func signUp(phoneNumber: String) async -> AuthOperationResult {
        logger.info("User sign up - starting the authorization code flow")
        let transactionResult = await self.startAuthorizationCodeFlow(
            phoneNumber: phoneNumber,
            authorizationCodeFlow: .SIGNUP
        )
        logger.info("User sign up - authorization code transaction finished")

        switch transactionResult {
        case .ok(let transactionResponse):
            return await self.performCognitoSignUp(
                phoneNumber: phoneNumber,
                transactionId: transactionResponse.transactionId
            )

        case .error(let title, let description):
            logger.error("Sign up failed - \(title) - \(description)")
            return .error(title: title, description: description)

        case .unsupportedFlow(let title, let description):
            logger.error("Unsupported flow")
            return .error(title: title, description: description)
        }
    }

    private func performCognitoSignUp(
        phoneNumber: String,
        transactionId: String
    ) async -> AuthOperationResult {
        do {
            logger.info("Starting the user sign up request")
            let cognitoClient =
                try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                    region: configurationManager.appConfig.awsRegion
                )

            let input = SignUpInput(
                clientId: configurationManager.appConfig.cognitoClientId,
                clientMetadata: ["transactionId": transactionId],
                password: Self.generateSecureRandomPassword(),
                userAttributes: [
                    CognitoIdentityProviderClientTypes.AttributeType(
                        name: "phone_number",
                        value: phoneNumber
                    )
                ],
                username: phoneNumber
            )

            let response = try await cognitoClient.signUp(input: input)
            if response.userConfirmed {
                logger.info("Sign up completed")
                return .ok
            } else {
                logger.error("Sign up failed - User not confirmed")
                return .error(
                    title: String(localized: "sign_up_failed"),
                    description: String(localized: "user_not_confirmed")
                )
            }
        } catch _ as UsernameExistsException {
            logger.info("User already exists")
            return .error(
                title: String(localized: "sign_up_failed"),
                description: String(localized: "user_already_exists")
            )
        } catch _ as InvalidParameterException {
            logger.error("Sign up failed - Invalid phone number format")
            return .error(
                title: String(localized: "sign_up_failed"),
                description: String(localized: "invalid_phone_number_format")
            )
        } catch _ as TooManyRequestsException {
            logger.error("Sign up failed - Rate limit exceeded")
            return .error(
                title: String(localized: "sign_up_failed"),
                description: String(localized: "too_many_requests_try_again_later")
            )
        } catch {
            logger.error("Sign up failed: \(error.localizedDescription)")
            return .error(
                title: String(localized: "sign_up_failed"),
                description: String(localized: "failed_sign_up_user")
            )
        }
    }

    func startAuthorizationCodeFlow(
        phoneNumber: String,
        authorizationCodeFlow: AuthorizationCodeFlow
    ) async -> AuthorizationCodeTransactionResult {
        logger.info("Starting authorization transaction and the authorization code flow")

        let authorizationCodeResult = await self.callAuthCodeTransactionAPI(
            phoneNumber: phoneNumber,
            flowType: authorizationCodeFlow
        )

        switch authorizationCodeResult {
        case .ok(let transactionResponse):
            logger.info("Authorization Code Transaction API call succeeded")
            let flowResult = await self.requestAuthorizationCode(
                authorizationCodeFlow: authorizationCodeFlow,
                authorizationCodeStateRequest: transactionResponse.state,
                mobileCarrier: transactionResponse.mobileCarrier,
                baseUrl: transactionResponse.baseUrl,
                clientId: transactionResponse.clientId
            )
            switch flowResult {
            case .ok:
                logger.info("Authorization Code Flow API call succeeded")
                return .ok(transactionResponse)
            case .error(let title, let description):
                logger.error("Authorization Code Flow API call failed")
                return .error(title: title, description: description)
            }

        case .unsupportedFlow(let title, let description):
            logger.error("Unsupported flow")
            return .unsupportedFlow(title: title, description: description)

        case .error(let title, let description):
            logger.error("Authorization Code Transaction API call failed")
            return .error(title: title, description: description)
        }
    }

    func callAuthCodeTransactionAPI(
        phoneNumber: String,
        flowType: AuthorizationCodeFlow
    ) async -> AuthorizationCodeTransactionResult {
        let request = AuthCodeTransactionRequest(
            phoneNumber: phoneNumber,
            deviceType: "IOS",
            flowType: flowType
        )
        let url = URL(
            string:
                "\(configurationManager.appConfig.authorizationCodeBaseUrl)authorizationcodetransactions"
        )!

        var urlRequest = URLRequest(url: url)
        urlRequest.timeoutInterval = 60
        urlRequest.httpMethod = "POST"
        urlRequest.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
            let (data, response) = try await SecureURLSession.shared.data(for: urlRequest)

            if await rateLimitManager.handleResponse(data: data, response: response) {
                return .error(
                    title: String(localized: "rate_limit_title"),
                    description: String(localized: "rate_limit_try_again_later")
                )
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                return .error(
                    title: String(localized: "api_call_failed"),
                    description: String(localized: "no_http_response")
                )
            }

            if httpResponse.statusCode == 201 {
                logger.info("Authorization Code Transaction API call succeeded")
                let authCodeTransactionResponse = try JSONDecoder().decode(
                    AuthCodeTransactionResponse.self,
                    from: data
                )
                return .ok(authCodeTransactionResponse)
            } else if httpResponse.statusCode == 412 {
                logger.error("Authorization Code Transaction API call failed - Unsupported flow")
                return .unsupportedFlow(
                    title: String(localized: "unsupported_flow"),
                    description: String(localized: "flow_not_supported_by_carrier")
                )
            } else {
                let statusCode = httpResponse.statusCode
                logger.error("Authorization Code Transaction API call failed with status \(statusCode)")
                return .error(
                    title: String(localized: "api_call_failed"),
                    description: String(localized: "api_call_failed_with_status_code")
                )
            }
        } catch {
            logger.error("API call failed: \(error.localizedDescription)")
            return .error(
                title: String(localized: "api_call_failed"),
                description: String(localized: "unexpected_error_occurred")
            )
        }
    }

    func requestAuthorizationCode(
        authorizationCodeFlow: AuthorizationCodeFlow,
        authorizationCodeStateRequest: String,
        mobileCarrier: String,
        baseUrl: String,
        clientId: String
    ) async -> AuthorizationCodeFlowResult {
        logger.info("Starting the request to ask the authorization code")

        let callback = "\(configurationManager.appConfig.authorizationCodeBaseUrl)authorizationcodecallback"

        let scope = switch authorizationCodeFlow {
        case .SIGNUP, .SIGNIN, .KYC_MATCH, .RIDE_SHARING:
            "dpv:FraudPreventionAndDetection#number-verification-verify-read"
        default:
            "dpv:FraudPreventionAndDetection#number-verification-verify-read"
        }

        let authUrl = "\(baseUrl)/authorize"
            + "?response_type=code"
            + "&client_id=\(clientId)"
            + "&scope=\(scope.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!)"
            + "&redirect_uri=\(callback.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!)"
            + "&state=\(authorizationCodeStateRequest)"

        guard let url = URL(string: authUrl) else {
            return .error(
                title: String(localized: "api_call_failed"),
                description: String(localized: "failed_construct_url")
            )
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.setValue("application/json", forHTTPHeaderField: "accept")
        urlRequest.timeoutInterval = 60

        do {
            let (_, response) = try await SecureURLSession.shared.data(for: urlRequest)

            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
                    logger.info("Authorization code request completed successfully")
                    return .ok
                } else if let location = httpResponse.value(forHTTPHeaderField: "Location") {
                    logger.info("Following redirect")
                    return await self.followRedirectRequest(location: location)
                } else {
                    logger.error("Request failed with status \(httpResponse.statusCode)")
                    return .error(
                        title: String(localized: "api_call_failed"),
                        description: String(localized: "api_call_failed_with_status_code")
                    )
                }
            } else {
                return .error(
                    title: String(localized: "api_call_failed"),
                    description: String(localized: "no_http_response")
                )
            }
        } catch {
            logger.error("Cellular request failed: \(error.localizedDescription)")
            return .error(
                title: String(localized: "cellular_request_failed"),
                description: String(localized: "cellular_request_failed_description")
            )
        }
    }

    private func followRedirectRequest(location: String) async -> AuthorizationCodeFlowResult {
        logger.info("Following the redirect")

        guard let url = URL(string: location) else {
            return .error(
                title: String(localized: "api_call_failed"),
                description: String(localized: "failed_construct_url")
            )
        }

        var redirectRequest = URLRequest(url: url)
        redirectRequest.timeoutInterval = 60

        do {
            let (_, response) = try await SecureURLSession.shared.data(for: redirectRequest)

            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
                    logger.info("Redirect request completed successfully")
                    return .ok
                } else if let redirectLocation = httpResponse.value(forHTTPHeaderField: "Location") {
                    logger.info("Second redirect response received")
                    return await self.followRedirectRequest(location: redirectLocation)
                } else {
                    logger.error("Second request failed with status \(httpResponse.statusCode)")
                    return .error(
                        title: String(localized: "api_call_failed"),
                        description: String(localized: "api_call_failed_with_status_code")
                    )
                }
            } else {
                return .error(
                    title: String(localized: "api_call_failed"),
                    description: String(localized: "no_http_response")
                )
            }
        } catch {
            logger.error("Cellular request failed: \(error.localizedDescription)")
            return .error(
                title: String(localized: "cellular_request_failed"),
                description: String(localized: "cellular_request_failed_description")
            )
        }
    }

    enum DeleteUserResult {
        case completed
        case notAllowed
        case failed
    }

    func deleteUser() async -> DeleteUserResult {
        guard let accessToken = await self.getAccessToken(),
              let url = URL(string: "\(configurationManager.appConfig.mobileBaseUrl)deleteuserphone")
        else {
            logger.error("Delete user - No access token or invalid URL")
            await self.setUserLoggedOut()
            return .failed
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 60

        do {
            let (data, response) = try await SecureURLSession.shared.data(for: request)

            if await rateLimitManager.handleResponse(data: data, response: response) {
                return .failed
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                logger.error("Delete user - No HTTP response")
                return .failed
            }

            if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
                logger.info("User deleted successfully")
                await self.setUserLoggedOut()
                return .completed
            } else if httpResponse.statusCode >= 400 && httpResponse.statusCode < 500 {
                logger.error("Delete user - Not allowed (status \(httpResponse.statusCode))")
                return .notAllowed
            } else {
                logger.error("Delete user - Failed (status \(httpResponse.statusCode))")
                return .failed
            }
        } catch {
            logger.error("Delete user failed: \(error.localizedDescription)")
            return .failed
        }
    }
}
