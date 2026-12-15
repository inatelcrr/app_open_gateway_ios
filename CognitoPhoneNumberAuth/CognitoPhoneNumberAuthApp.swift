//
//  CognitoPhoneNumberAuthApp.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 12/09/25.
//

import OSLog
import SwiftUI
import SwiftData

@main
struct CognitoPhoneNumberAuthApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    private var configurationManager = ConfigurationManager.shared
    @State private var authenticationManager = AuthenticationManager.shared
    @State private var rateLimitManager = RateLimitManager.shared
    @State private var deviceIntegrityManager = DeviceIntegrityManager.shared
    private var userPhoneInfoManager = UserPhoneInfoManager.shared
    private var kycMatchManager = KycMatchManager.shared

    let modelContainer: ModelContainer

    private let logger = Logger(
        subsystem: "CognitoPhoneNumberAuthApp",
        category: "Startup"
    )

    init() {
        do {
            let schema = Schema([
                SchemaV1.UserPhoneInfoModel.self,
                SchemaV1.KycMatchModel.self,
                SchemaV1.OperationModel.self,
                SchemaV1.OperationLogModel.self
            ])

            let storeURL = URL.applicationSupportDirectory
                .appending(path: "default.store")

            let configuration = ModelConfiguration(
                url: storeURL
            )

            modelContainer = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )

            Self.applyFileProtection(to: storeURL)
        } catch {
            fatalError("Failed to initialize ModelContainer: \(error)")
        }
    }

    /// Applies NSFileProtectionComplete to the SwiftData store files,
    /// ensuring data-at-rest encryption when the device is locked.
    private static func applyFileProtection(to storeURL: URL) {
        let fileManager = FileManager.default
        let storeDirectory = storeURL.deletingLastPathComponent()

        let protectionAttributes: [FileAttributeKey: Any] = [
            .protectionKey: FileProtectionType.complete
        ]

        // Apply protection to the store directory
        try? fileManager.setAttributes(protectionAttributes, ofItemAtPath: storeDirectory.path())

        // Apply protection to all store-related files (main store, WAL, SHM)
        let storeFiles = [
            storeURL,
            storeURL.appendingPathExtension("wal"),
            storeURL.appendingPathExtension("shm")
        ]

        for file in storeFiles {
            if fileManager.fileExists(atPath: file.path()) {
                try? fileManager.setAttributes(protectionAttributes, ofItemAtPath: file.path())
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            Group {
                if authenticationManager
                    .isStarting
                {
                    LaunchView()
                        .onAppear {
                            Task {
                                self.configurationManager
                                    .initializeApp(
                                        type: .appStartup,
                                        modelContainer: modelContainer
                                    )
                            }
                        }
                } else {
                    switch authenticationManager.authState {
                    case .welcome:
                        WelcomeView()
                    case .signIn:
                        SignInView()
                    case .signUp:
                        SignInView()
                    case .loggedIn:
                        AppNavigation()
                    }
                }
            }
            .alert(
                rateLimitManager.rateLimitError?.title ?? "",
                isPresented: Binding<Bool>(
                    get: { rateLimitManager.rateLimitError != nil },
                    set: { if !$0 { rateLimitManager.dismissRateLimitError() } }
                )
            ) {
                Button(String(localized: "ok")) {
                    rateLimitManager.dismissRateLimitError()
                }
            } message: {
                Text(rateLimitManager.rateLimitError?.description ?? "")
            }
            .alert(
                String(localized: "device_integrity_warning_title"),
                isPresented: Binding<Bool>(
                    get: { deviceIntegrityManager.isCompromised },
                    set: { _ in }
                )
            ) {
                Button(String(localized: "ok")) {}
            } message: {
                Text(String(localized: "device_integrity_warning_message"))
            }
            .alert(
                String(localized: "device_unprotected_warning_title"),
                isPresented: Binding<Bool>(
                    get: { deviceIntegrityManager.isDeviceUnprotected },
                    set: { _ in }
                )
            ) {
                Button(String(localized: "open_settings")) {
                    openAppSettings()
                }
                Button(String(localized: "ok"), role: .cancel) {}
            } message: {
                Text(String(localized: "device_unprotected_warning_message"))
            }
            .onChange(of: authenticationManager.authState) { _, newState in
                handleAuthStateChange(newState)
            }
        }
        .modelContainer(modelContainer)
        .environment(authenticationManager)
        .environment(rateLimitManager)
        .environment(userPhoneInfoManager)
        .environment(kycMatchManager)
    }

    private func handleAuthStateChange(_ newState: AuthState) {
        let keychainManager = KeychainManager.shared
        let operationsManager = OperationsManager.shared

        if newState == .loggedIn {
            let currentPhoneNumber = authenticationManager.phoneNumber
            guard !currentPhoneNumber.isEmpty else { return }

            let storedPhoneNumber = keychainManager.getValue(forKey: .authenticatedPhoneNumber)

            if storedPhoneNumber == nil || storedPhoneNumber != currentPhoneNumber {
                operationsManager.deleteAllOperations()
                operationsManager.deleteAllOperationLogs()
                let _ = keychainManager.saveOrUpdateValue(
                    value: currentPhoneNumber,
                    forKey: .authenticatedPhoneNumber
                )
            }
        } else if newState == .welcome {
            UserPhoneInfoManager.shared.deleteUserPhoneInfo()
            KycMatchManager.shared.deleteKycMatch()
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate, Observable {
    private let logger = Logger(
        subsystem: "CognitoPhoneNumberAuthApp",
        category: "AppDelegate"
    )

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication
            .LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        return true
    }
}
