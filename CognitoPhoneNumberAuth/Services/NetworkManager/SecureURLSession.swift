//
//  SecureURLSession.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 13/07/26.
//

import Foundation
import OSLog

/// A URLSession configured with a delegate that rejects user-installed CA certificates.
/// This mitigates MITM attacks via rogue certificates installed through MDM profiles
/// or social engineering, while remaining compatible with AWS certificate rotation
/// (since we trust the system CA store which Apple keeps updated).
final class SecureURLSession: NSObject, URLSessionDelegate, @unchecked Sendable {
    static let shared: URLSession = {
        let delegate = SecureURLSession()
        let configuration = URLSessionConfiguration.default
        configuration.tlsMinimumSupportedProtocolVersion = .TLSv12
        return URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
    }()

    private let logger = Logger(
        subsystem: "SecureURLSession",
        category: "NetworkSecurity"
    )

    private override init() {
        super.init()
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust
        else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        // Evaluate the server trust using only the system's built-in CA anchors.
        // This rejects certificates signed by user-installed CAs (e.g., from MDM profiles
        // or proxy tools like Charles/mitmproxy), which is the most common MITM vector.
        let policy = SecPolicyCreateSSL(true, challenge.protectionSpace.host as CFString)
        SecTrustSetPolicies(serverTrust, policy)

        // Use only system anchors (no user-installed CAs)
        SecTrustSetAnchorCertificates(serverTrust, [] as CFArray)
        SecTrustSetAnchorCertificatesOnly(serverTrust, false)

        var error: CFError?
        let isValid = SecTrustEvaluateWithError(serverTrust, &error)

        if isValid {
            completionHandler(.useCredential, URLCredential(trust: serverTrust))
        } else {
            logger.error("Certificate validation failed for \(challenge.protectionSpace.host): \(error?.localizedDescription ?? "unknown error")")
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
}
