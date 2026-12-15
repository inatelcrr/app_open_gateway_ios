//
//  ConfigurationManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 15/09/25.
//

import Foundation
import OSLog
import SwiftData

struct AppInfo {
    static let version: String = "1.0.0"
    static let basePackage: String = "br.inatel.CognitoPhoneNumberAuth"
    static let privacyPolicyUrl: String = "https://inatel.br/politica-privacidade/"
}

struct OpenGatewayConfig: Codable {
    let mobileCarrierName: String
    let openGatewayBaseUrl: String
    let openGatewayClientId: String
}

struct AppConfig: Codable {
    let awsRegion: String
    let cognitoClientId: String
    let environmentName: String
    let mobileBaseUrl: String
    let authorizationCodeBaseUrl: String
    let amplifyAppBaseUrl: String
    let openGatewayConfig: [OpenGatewayConfig]
}

enum ConfigurationType {
    case appStartup
}

final class ConfigurationManager {
    static let shared = ConfigurationManager()
    
    private var isConfigurationLoaded: Bool = false

    let appConfig: AppConfig
    
    private let logger = Logger(
        subsystem: "ConfigurationManager",
        category: "Configuration"
    )

    private init() {
        var configFilename = ""
#if ENV_DEV
        configFilename = "config-dev"
#elseif ENV_QA
        configFilename = "config-qa"
#elseif ENV_STAGING
        configFilename = "config-staging"
#elseif ENV_PROD
        configFilename = "config-prod"
#endif

        guard let url = Bundle.main.url(forResource: configFilename, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            fatalError("Configuration file not found")
        }
        
        guard let appConfig = try? JSONDecoder().decode(AppConfig.self, from: data) else {
            fatalError("Unable to parse the configuration file")
        }
        self.appConfig = appConfig
                
        logger.info("Configuration file loaded")
        self.isConfigurationLoaded = true
    }

    func initializeApp(type: ConfigurationType, modelContainer: ModelContainer) {
        if isConfigurationLoaded {
            switch type {
            case .appStartup:
                Task {
                    await DeviceIntegrityManager.shared.performIntegrityChecks()
                    NetworkManager.shared.initialize()
                    await AuthenticationManager.shared.initialize()
                    UserPhoneInfoManager.shared.initialize(container: modelContainer)
                    KycMatchManager.shared.initialize(container: modelContainer)
                    OperationsManager.shared.initialize(container: modelContainer)
                }
            }
        } else {
            fatalError("Configuration not loaded")
        }
    }
    
    func openGatewayConfigByMobileCarrier(mobileCarrier: String) -> OpenGatewayConfig? {
        return appConfig.openGatewayConfig.first { $0.mobileCarrierName == mobileCarrier }
    }
}
