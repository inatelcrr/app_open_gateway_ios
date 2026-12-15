//
//  Schema.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 11/11/25.
//

import Foundation
import SwiftData

enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [UserPhoneInfoModel.self, KycMatchModel.self, OperationModel.self, OperationLogModel.self]
    }

    @Model
    final class OperationModel {
        @Attribute(.unique) var transactionId: String
        var phoneNumber: String
        var mobileCarrier: String
        var createdAt: Double
        var operationType: String
        var status: String
        var totalCost: Double

        init(
            transactionId: String,
            phoneNumber: String,
            mobileCarrier: String,
            createdAt: Double,
            operationType: String,
            status: String,
            totalCost: Double
        ) {
            self.transactionId = transactionId
            self.phoneNumber = phoneNumber
            self.mobileCarrier = mobileCarrier
            self.createdAt = createdAt
            self.operationType = operationType
            self.status = status
            self.totalCost = totalCost
        }
    }

    @Model
    final class OperationLogModel {
        @Attribute(.unique) var logId: String
        var operationTransactionId: String
        var type: String
        var timestamp: Double
        var cost: Double
        var data: String

        init(
            logId: String,
            operationTransactionId: String,
            type: String,
            timestamp: Double,
            cost: Double,
            data: String
        ) {
            self.logId = logId
            self.operationTransactionId = operationTransactionId
            self.type = type
            self.timestamp = timestamp
            self.cost = cost
            self.data = data
        }
    }
    
    @Model
    final class UserPhoneInfoModel {
        @Attribute(.unique) var id: String
        var phoneNumber: String
        var mobileCarrier: String
        var isBlocked: Bool
        var blockedReason: UserPhoneInfoBlockedReason
        var createdAt: Double
        var grantedScope: UserPhoneInfoGrantedScope
        var latestOpenGatewayVerification: Double?
        var isSimSwapValid: Bool?
        var latestSimSwapChange: Double?
        var isDeviceSwapValid: Bool?
        var latestDeviceSwap: Double?
        var isNumberVerificationValid: Bool?

        init(id: String, phoneNumber: String, mobileCarrier: String, isBlocked: Bool, blockedReason: UserPhoneInfoBlockedReason, createdAt: Double, grantedScope: UserPhoneInfoGrantedScope, latestOpenGatewayVerification: Double? = nil, isSimSwapValid: Bool? = nil, latestSimSwapChange: Double? = nil, isDeviceSwapValid: Bool? = nil, latestDeviceSwap: Double? = nil, isNumberVerificationValid: Bool? = nil) {
            self.id = id
            self.phoneNumber = phoneNumber
            self.mobileCarrier = mobileCarrier
            self.isBlocked = isBlocked
            self.blockedReason = blockedReason
            self.createdAt = createdAt
            self.grantedScope = grantedScope
            self.latestOpenGatewayVerification = latestOpenGatewayVerification
            self.isSimSwapValid = isSimSwapValid
            self.latestSimSwapChange = latestSimSwapChange
            self.isDeviceSwapValid = isDeviceSwapValid
            self.latestDeviceSwap = latestDeviceSwap
            self.isNumberVerificationValid = isNumberVerificationValid
        }
    }
    
    struct KycMatchDataValidationModel: Codable {
        var content: String
        var match: Bool
        var matchScore: Int
        var isApproved: Bool
        var isChecked: Bool
        var isAvailable: Bool
        
        init(content: String, match: Bool, matchScore: Int, isApproved: Bool, isChecked: Bool, isAvailable: Bool) {
            self.content = content
            self.match = match
            self.matchScore = matchScore
            self.isApproved = isApproved
            self.isChecked = isChecked
            self.isAvailable = isAvailable
        }
    }

    @Model
    final class KycMatchModel {
        @Attribute(.unique) var id: String
        var validatedAt: Double
        var idDocument: KycMatchDataValidationModel
        var name: KycMatchDataValidationModel
        var givenName: KycMatchDataValidationModel
        var address: KycMatchDataValidationModel
        var streetName: KycMatchDataValidationModel
        var streetNumber: KycMatchDataValidationModel
        var postalCode: KycMatchDataValidationModel
        var region: KycMatchDataValidationModel
        var locality: KycMatchDataValidationModel
        var country: KycMatchDataValidationModel
        var email: KycMatchDataValidationModel
        var birthdate: KycMatchDataValidationModel
        var gender: KycMatchDataValidationModel
        var houseNumberExtension: KycMatchDataValidationModel
        var familyName: KycMatchDataValidationModel
        var nameKanaHankaku: KycMatchDataValidationModel
        var nameKanaZenkaku: KycMatchDataValidationModel
        var middleNames: KycMatchDataValidationModel
        var familyNameAtBirth: KycMatchDataValidationModel
        
        init(
            id: String,
            validatedAt: Double,
            idDocument: KycMatchDataValidationModel,
            name: KycMatchDataValidationModel,
            givenName: KycMatchDataValidationModel,
            address: KycMatchDataValidationModel,
            streetName: KycMatchDataValidationModel,
            streetNumber: KycMatchDataValidationModel,
            postalCode: KycMatchDataValidationModel,
            region: KycMatchDataValidationModel,
            locality: KycMatchDataValidationModel,
            country: KycMatchDataValidationModel,
            email: KycMatchDataValidationModel,
            birthdate: KycMatchDataValidationModel,
            gender: KycMatchDataValidationModel,
            houseNumberExtension: KycMatchDataValidationModel,
            familyName: KycMatchDataValidationModel,
            nameKanaHankaku: KycMatchDataValidationModel,
            nameKanaZenkaku: KycMatchDataValidationModel,
            middleNames: KycMatchDataValidationModel,
            familyNameAtBirth: KycMatchDataValidationModel) {
            self.id = id
            self.validatedAt = validatedAt
            self.idDocument = idDocument
            self.name = name
            self.givenName = givenName
            self.address = address
            self.streetName = streetName
            self.streetNumber = streetNumber
            self.postalCode = postalCode
            self.region = region
            self.locality = locality
            self.country = country
            self.email = email
            self.birthdate = birthdate
            self.gender = gender
            self.houseNumberExtension = houseNumberExtension
            self.familyName = familyName
            self.nameKanaHankaku = nameKanaHankaku
            self.nameKanaZenkaku = nameKanaZenkaku
            self.middleNames = middleNames
            self.familyNameAtBirth = familyNameAtBirth
        }
    }
}

/*
enum SchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [UserPhoneInfoModel.self, KycMatchModel.self]
    }
    
    @Model class UserPhoneInfoModel {
    }
}
*/
