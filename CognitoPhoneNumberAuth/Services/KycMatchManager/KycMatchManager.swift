//
//  KycMatchManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 14/11/25.
//

import Foundation
import OSLog
import SwiftData

enum KycMatchOperationResult {
    case ok(SchemaV1.KycMatchModel)
    case error(title: String, description: String)
    case noMobileConnection(title: String, description: String)
}

struct KycMatchApiRequest: Codable {
    var transactionId: String
    let name: String?
    let givenName: String?
    let birthdate: String?
    let idDocument: String?
    let email: String?
    let gender: String?
    let country: String?
    let region: String?
    let locality: String?
    let postalCode: String?
    let streetName: String?
    let streetNumber: String?
    let houseNumberExtension: String?
    let address: String?
    let familyNameAtBirth: String?
    let familyName: String?
    let middleNames: String?
    let nameKanaZenkaku: String?
    let nameKanaHankaku: String?
}

struct KycMatchDataValidationApiResponse: Codable {
    let content: String
    let match: Bool
    let matchScore: Int
    let isApproved: Bool
    let isChecked: Bool
    let isAvailable: Bool
}

struct KycMatchApiResponse: Codable {
    let validatedAt: Double
    let idDocument: KycMatchDataValidationApiResponse?
    let name: KycMatchDataValidationApiResponse?
    let givenName: KycMatchDataValidationApiResponse?
    let address: KycMatchDataValidationApiResponse?
    let streetName: KycMatchDataValidationApiResponse?
    let streetNumber: KycMatchDataValidationApiResponse?
    let postalCode: KycMatchDataValidationApiResponse?
    let region: KycMatchDataValidationApiResponse?
    let locality: KycMatchDataValidationApiResponse?
    let country: KycMatchDataValidationApiResponse?
    let email: KycMatchDataValidationApiResponse?
    let birthdate: KycMatchDataValidationApiResponse?
    let gender: KycMatchDataValidationApiResponse?
    let houseNumberExtension: KycMatchDataValidationApiResponse?
    let familyName: KycMatchDataValidationApiResponse?
    let nameKanaHankaku: KycMatchDataValidationApiResponse?
    let nameKanaZenkaku: KycMatchDataValidationApiResponse?
    let middleNames: KycMatchDataValidationApiResponse?
    let familyNameAtBirth: KycMatchDataValidationApiResponse?
}

@Observable
final class KycMatchManager {
    static let shared = KycMatchManager()
    
    private(set) var kycMatchModel = SchemaV1.KycMatchModel.empty

    @ObservationIgnored
    private let configurationManager = ConfigurationManager.shared

    @ObservationIgnored
    private let authenticationManager = AuthenticationManager.shared

    @ObservationIgnored
    private let networkManager = NetworkManager.shared

    @ObservationIgnored
    private let rateLimitManager = RateLimitManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "KycMatchManager",
        category: "KycMatchManager"
    )
         
    @ObservationIgnored
    private var modelContext: ModelContext?
    
    private init() {
    }
    
    func initialize(container: ModelContainer) {
        self.modelContext = container.mainContext
        guard let kycMatch = self.getKycMatch() else {
            return
        }
        self.kycMatchModel = kycMatch
    }

    func validateKycMatch(editableKycMatchFields: EditableKycMatchFields) async -> KycMatchOperationResult {
        let isConnectedOnlyToCellular = await networkManager.isConnectedOnlyToCellular()
        if !isConnectedOnlyToCellular {
            return .noMobileConnection(
                title: String(localized: "kyc_match_failed"),
                description: String(localized: "turn_off_wifi_turn_on_mobile")
            )
        }

        do {
            guard let accessToken = await authenticationManager.getAccessToken(),
                  let url = URL(string: "\(configurationManager.appConfig.mobileBaseUrl)kycmatch")
            else {
                return .error(title: String(localized: "kyc_match_failed"), description: String(localized: "no_access_token_available"))
            }

            let transactionResult = await self.authenticationManager.startAuthorizationCodeFlow(
                phoneNumber: authenticationManager.phoneNumber,
                authorizationCodeFlow: .KYC_MATCH
            )

            let transactionResponse: AuthCodeTransactionResponse
            switch transactionResult {
            case .ok(let response):
                transactionResponse = response
            case .unsupportedFlow(let title, let description):
                return .error(title: title, description: description)
            case .error(let title, let description):
                return .error(title: title, description: description)
            }
            
            let kycMatchApiRequest = KycMatchApiRequest(
                transactionId: transactionResponse.transactionId,
                name: !editableKycMatchFields.name.isEmpty ? editableKycMatchFields.name : nil,
                givenName: !editableKycMatchFields.givenName.isEmpty ? editableKycMatchFields.givenName : nil,
                birthdate: !editableKycMatchFields.birthdate.isEmpty ? editableKycMatchFields.birthdate : nil,
                idDocument: !editableKycMatchFields.idDocument.isEmpty ? editableKycMatchFields.idDocument : nil,
                email: !editableKycMatchFields.email.isEmpty ? editableKycMatchFields.email : nil,
                gender: !editableKycMatchFields.gender.isEmpty ? editableKycMatchFields.gender : nil,
                country: !editableKycMatchFields.country.isEmpty ? editableKycMatchFields.country : nil,
                region: !editableKycMatchFields.region.isEmpty ? editableKycMatchFields.region : nil,
                locality: !editableKycMatchFields.locality.isEmpty ? editableKycMatchFields.locality : nil,
                postalCode: !editableKycMatchFields.postalCode.isEmpty ? editableKycMatchFields.postalCode : nil,
                streetName: !editableKycMatchFields.streetName.isEmpty ? editableKycMatchFields.streetName : nil,
                streetNumber: !editableKycMatchFields.streetNumber.isEmpty ? editableKycMatchFields.streetNumber : nil,
                houseNumberExtension: !editableKycMatchFields.houseNumberExtension.isEmpty ? editableKycMatchFields.houseNumberExtension : nil,
                address: !editableKycMatchFields.address.isEmpty ? editableKycMatchFields.address : nil,
                familyNameAtBirth: !editableKycMatchFields.familyNameAtBirth.isEmpty ? editableKycMatchFields.familyNameAtBirth : nil,
                familyName: !editableKycMatchFields.familyName.isEmpty ? editableKycMatchFields.familyName : nil,
                middleNames: !editableKycMatchFields.middleNames.isEmpty ? editableKycMatchFields.middleNames : nil,
                nameKanaZenkaku: !editableKycMatchFields.nameKanaZenkaku.isEmpty ? editableKycMatchFields.nameKanaZenkaku : nil,
                nameKanaHankaku: !editableKycMatchFields.nameKanaHankaku.isEmpty ? editableKycMatchFields.nameKanaHankaku : nil
            )

            var request = URLRequest(url: url)
            request.timeoutInterval = 60
            request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
            request.httpBody = try? JSONEncoder().encode(kycMatchApiRequest)
            request.httpMethod = "POST"
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )

            guard
                let (data, response) = try? await SecureURLSession.shared.data(
                    for: request
                )
            else {
                logger.error("Error...")
                return .error(title: String(localized: "kyc_match_failed"), description: String(localized: "failed_network_request"))
            }

            if await rateLimitManager.handleResponse(data: data, response: response) {
                return .error(
                    title: String(localized: "rate_limit_title"),
                    description: String(localized: "rate_limit_try_again_later")
                )
            }
           
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200,
                  let kycMatchApiResponse = try? JSONDecoder().decode(
                      KycMatchApiResponse.self,
                      from: data
                  )
            else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
                if let responseString = String(data: data, encoding: .utf8) {
                    logger.error("Response body: \(responseString)")
                }
                logger.error("Error - response code: \(statusCode)")
                return .error(title: String(localized: "kyc_match_failed"), description: String(localized: "failed_parse_response"))
            }

            kycMatchApiResponseToKycMatchModel(userName: authenticationManager.userName, kycMatchApiResponse: kycMatchApiResponse)
            
            self.saveKycMatch()
                        
            return .ok(self.kycMatchModel)
        } catch {
            return .error(
                title: String(localized: "kyc_match_failed"),
                description: String(localized: "failed_execute_kyc_match")
            )
        }
    }
        
    func fetchKycMatch() async -> KycMatchApiResponse? {
        guard let accessToken = await authenticationManager.getAccessToken(),
              let url = URL(string: "\(configurationManager.appConfig.mobileBaseUrl)kycmatch")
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
              let kycMatchApiResponse = try? JSONDecoder().decode(
                KycMatchApiResponse.self,
                from: data
              )
        else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            logger.error("Error - response code: \(statusCode)")
            return nil
        }
                
        kycMatchApiResponseToKycMatchModel(userName: authenticationManager.userName, kycMatchApiResponse: kycMatchApiResponse)
        
        self.saveKycMatch()

        return kycMatchApiResponse
    }
    
    private func getKycMatch() -> SchemaV1.KycMatchModel? {
        guard let context = self.modelContext else { return nil }
        let userName = self.authenticationManager.userName
        
        guard let kycMatch = try? context.fetch(FetchDescriptor<SchemaV1.KycMatchModel>(
            predicate: #Predicate { $0.id == userName }
        )).first else {
            return nil
        }
        return kycMatch
    }
    
    func saveKycMatch() {
        guard let context = self.modelContext else { return }

        context.insert(self.kycMatchModel)
        do {
            try context.save()
            logger.info("KYC match persisted")
        } catch {
            logger.error("Error: \(error)")
        }
    }
    
    func deleteKycMatch() {
        guard let context = self.modelContext else { return }

        context.delete(self.kycMatchModel)
        do {
            try context.save()
            logger.info("KYC match deleted")
        } catch {
            logger.error("Error: \(error)")
        }
    }

    private func kycMatchModelToKycMatchApiRequest(kycMatchModel: SchemaV1.KycMatchModel, transactionId: String) -> KycMatchApiRequest {
        return KycMatchApiRequest(
            transactionId: transactionId,
            name: kycMatchModel.name.content,
            givenName: kycMatchModel.givenName.content,
            birthdate: kycMatchModel.birthdate.content,
            idDocument: kycMatchModel.idDocument.content,
            email: kycMatchModel.email.content,
            gender: kycMatchModel.gender.content,
            country: kycMatchModel.country.content,
            region: kycMatchModel.region.content,
            locality: kycMatchModel.locality.content,
            postalCode: kycMatchModel.postalCode.content,
            streetName: kycMatchModel.streetName.content,
            streetNumber: kycMatchModel.streetNumber.content,
            houseNumberExtension: kycMatchModel.houseNumberExtension.content,
            address: kycMatchModel.address.content,
            familyNameAtBirth: kycMatchModel.familyNameAtBirth.content,
            familyName: kycMatchModel.familyName.content,
            middleNames: kycMatchModel.middleNames.content,
            nameKanaZenkaku: kycMatchModel.nameKanaZenkaku.content,
            nameKanaHankaku: kycMatchModel.nameKanaHankaku.content
        )
    }
        
    private func kycMatchApiResponseToKycMatchModel(userName: String, kycMatchApiResponse: KycMatchApiResponse) {
        self.kycMatchModel.id = userName
        self.kycMatchModel.validatedAt = kycMatchApiResponse.validatedAt
        self.kycMatchModel.idDocument = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.idDocument)
        self.kycMatchModel.name = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.name)
        self.kycMatchModel.givenName = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.givenName)
        self.kycMatchModel.address = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.address)
        self.kycMatchModel.streetName = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.streetName)
        self.kycMatchModel.streetNumber = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.streetNumber)
        self.kycMatchModel.postalCode = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.postalCode)
        self.kycMatchModel.region = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.region)
        self.kycMatchModel.locality = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.locality)
        self.kycMatchModel.country = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.country)
        self.kycMatchModel.email = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.email)
        self.kycMatchModel.birthdate = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.birthdate)
        self.kycMatchModel.gender = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.gender)
        self.kycMatchModel.houseNumberExtension = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.houseNumberExtension)
        self.kycMatchModel.familyName = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.familyName)
        self.kycMatchModel.nameKanaHankaku = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.nameKanaHankaku)
        self.kycMatchModel.nameKanaZenkaku = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.nameKanaZenkaku)
        self.kycMatchModel.middleNames = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.middleNames)
        self.kycMatchModel.familyNameAtBirth = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.familyNameAtBirth)
    }
    
    private func kycMatchDataValidationApiResponseToKycMatchDataValidationModel(_ kycMatchDataValidationApiResponse: KycMatchDataValidationApiResponse?) -> SchemaV1.KycMatchDataValidationModel {
        guard let kycMatchData = kycMatchDataValidationApiResponse else {
            return SchemaV1.KycMatchDataValidationModel.empty
        }
        return SchemaV1.KycMatchDataValidationModel(
            content: kycMatchData.content,
            match: kycMatchData.match,
            matchScore: kycMatchData.matchScore,
            isApproved: kycMatchData.isApproved,
            isChecked: kycMatchData.isChecked,
            isAvailable: kycMatchData.isAvailable
        )
    }
}
