//
//  RateLimitManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 13/07/26.
//

import Foundation
import OSLog

enum BlockageType: String, Codable {
    case ERROR
    case NONE
    case TEMPORARILY
    case PERMANENT
}

struct ThrottlingApiResponse: Codable {
    let message: String
    let blockageType: BlockageType?
}

struct RateLimitError {
    let title: String
    let description: String
}

@Observable
final class RateLimitManager: @unchecked Sendable {
    static let shared = RateLimitManager()

    private(set) var rateLimitError: RateLimitError?

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "RateLimitManager",
        category: "RateLimit"
    )

    private init() {}

    /// Checks an HTTP response for a 429 status code. If detected, parses the blockage type,
    /// signs the user out, and emits a rate limit error for the UI to display.
    /// Returns `true` if rate limited (429), `false` otherwise.
    @discardableResult
    func handleResponse(data: Data, response: URLResponse) async -> Bool {
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 429
        else {
            return false
        }

        let logger = Logger(
            subsystem: "RateLimitManager",
            category: "RateLimit"
        )
        logger.warning("HTTP 429 received - Rate limit exceeded")

        let blockageType: BlockageType? = {
            guard let throttlingResponse = try? JSONDecoder().decode(
                ThrottlingApiResponse.self,
                from: data
            ) else {
                return nil
            }
            return throttlingResponse.blockageType
        }()

        let error: RateLimitError = switch blockageType {
        case .TEMPORARILY:
            RateLimitError(
                title: String(localized: "rate_limit_title"),
                description: String(localized: "rate_limit_temporarily_blocked")
            )
        case .PERMANENT:
            RateLimitError(
                title: String(localized: "rate_limit_title"),
                description: String(localized: "rate_limit_permanently_blocked")
            )
        default:
            RateLimitError(
                title: String(localized: "rate_limit_title"),
                description: String(localized: "rate_limit_try_again_later")
            )
        }

        logger.warning("Blockage type: \(blockageType?.rawValue ?? "unknown") - Signing user out")

        let _ = await AuthenticationManager.shared.signOut()

        await MainActor.run {
            self.rateLimitError = error
        }

        return true
    }

    @MainActor
    func dismissRateLimitError() {
        self.rateLimitError = nil
    }
}
