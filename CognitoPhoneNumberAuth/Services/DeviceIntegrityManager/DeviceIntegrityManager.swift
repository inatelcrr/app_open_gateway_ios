//
//  DeviceIntegrityManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 13/07/26.
//

import Foundation
import LocalAuthentication
import OSLog
import UIKit

/// Performs runtime device integrity checks to detect jailbroken environments
/// and verifies that the device has screen lock protection enabled.
/// On jailbroken devices, Keychain data can be dumped, SwiftData files are directly
/// accessible, network traffic can be intercepted, and the app binary can be patched.
@MainActor
@Observable
final class DeviceIntegrityManager {
    static let shared = DeviceIntegrityManager()

    private(set) var isCompromised: Bool = false
    private(set) var isDeviceUnprotected: Bool = false

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "DeviceIntegrityManager",
        category: "DeviceIntegrity"
    )

    private init() {}

    /// Runs all integrity checks and updates the `isCompromised` and `isDeviceUnprotected` states.
    /// Call this during app initialization.
    func performIntegrityChecks() {
        let compromised = checkDeviceIntegrity()
        self.isCompromised = compromised

        let unprotected = checkDeviceHasNoScreenLock()
        self.isDeviceUnprotected = unprotected

        if compromised {
            logger.warning("Device integrity check failed - compromised environment detected")
        } else {
            logger.info("Device integrity check passed")
        }

        if unprotected {
            logger.warning("Device has no passcode or biometric protection configured")
        }
    }

    /// Returns `true` if the device appears to be jailbroken.
    private func checkDeviceIntegrity() -> Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        if checkSuspiciousFiles() { return true }
        if checkSandboxViolation() { return true }
        if checkSuspiciousURLSchemes() { return true }
        if checkDynamicLibraries() { return true }
        return false
        #endif
    }

    // MARK: - Check if device has no passcode/biometric lock

    private func checkDeviceHasNoScreenLock() -> Bool {
        let context = LAContext()
        var error: NSError?
        let canEvaluate = context.canEvaluatePolicy(
            .deviceOwnerAuthentication,
            error: &error
        )
        // If canEvaluate is false, the device has no passcode set
        return !canEvaluate
    }

    // MARK: - Check for common jailbreak files and directories

    private func checkSuspiciousFiles() -> Bool {
        let suspiciousPaths = [
            "/Applications/Cydia.app",
            "/Applications/Sileo.app",
            "/Applications/Zebra.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/usr/sbin/sshd",
            "/usr/bin/sshd",
            "/etc/apt",
            "/etc/apt/sources.list.d",
            "/private/var/lib/apt",
            "/private/var/lib/cydia",
            "/private/var/stash",
            "/private/var/mobile/Library/SBSettings/Themes",
            "/usr/libexec/cydia",
            "/usr/lib/TWEAKS",
            "/var/cache/apt",
            "/var/lib/dpkg",
            "/bin/bash",
            "/bin/sh",
            "/usr/bin/ssh",
        ]

        for path in suspiciousPaths {
            if FileManager.default.fileExists(atPath: path) {
                logger.warning("Suspicious file found: \(path)")
                return true
            }
        }

        return false
    }

    // MARK: - Check if app can write outside its sandbox

    private func checkSandboxViolation() -> Bool {
        let testPath = "/private/jailbreak_integrity_test"
        do {
            try "integrity_check".write(
                toFile: testPath,
                atomically: true,
                encoding: .utf8
            )
            // If write succeeded, sandbox is broken
            try? FileManager.default.removeItem(atPath: testPath)
            logger.warning("Sandbox violation detected - write outside sandbox succeeded")
            return true
        } catch {
            // Expected behavior - write should fail
            return false
        }
    }

    // MARK: - Check for suspicious URL schemes (Cydia, Sileo, etc.)

    private func checkSuspiciousURLSchemes() -> Bool {
        let suspiciousSchemes = [
            "cydia://",
            "sileo://",
            "zbra://",
            "undecimus://",
            "filza://",
        ]

        for scheme in suspiciousSchemes {
            if let url = URL(string: scheme),
               UIApplication.shared.canOpenURL(url)
            {
                logger.warning("Suspicious URL scheme available: \(scheme)")
                return true
            }
        }

        return false
    }

    // MARK: - Check for injected dynamic libraries

    private func checkDynamicLibraries() -> Bool {
        let suspiciousLibraries = [
            "SubstrateLoader",
            "SSLKillSwitch",
            "MobileSubstrate",
            "TweakInject",
            "CydiaSubstrate",
            "libhooker",
            "substitute",
            "Shadow",
        ]

        let libraryCount = _dyld_image_count()
        for i in 0..<libraryCount {
            guard let imageName = _dyld_get_image_name(i) else { continue }
            let name = String(cString: imageName)

            for suspicious in suspiciousLibraries {
                if name.lowercased().contains(suspicious.lowercased()) {
                    logger.warning("Suspicious dynamic library loaded: \(name)")
                    return true
                }
            }
        }

        return false
    }
}
