//
//  UserPhoneInfoModel.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 12/11/25.
//

extension SchemaV1.UserPhoneInfoModel {
    @MainActor static let empty = SchemaV1.UserPhoneInfoModel(
        id: "",
        phoneNumber: "",
        mobileCarrier: "",
        isBlocked: false,
        blockedReason: .NONE,
        createdAt: 0,
        grantedScope: .READ_WRITE,
        latestOpenGatewayVerification: 0,
        isSimSwapValid: false,
        latestSimSwapChange: 0,
        isDeviceSwapValid: false,
        latestDeviceSwap: 0,
        isNumberVerificationValid: false
    )
    
    @MainActor static let sampleData = [
        SchemaV1.UserPhoneInfoModel(
            id: "123",
            phoneNumber: "123",
            mobileCarrier: "VIVO S.A.",
            isBlocked: false,
            blockedReason: .NONE,
            createdAt: 1640995200000,
            grantedScope: .READ_WRITE,
            latestOpenGatewayVerification: 1640995200000,
            isSimSwapValid: true,
            latestSimSwapChange: 1640908800000,
            isDeviceSwapValid: true,
            latestDeviceSwap: 1640908800000,
            isNumberVerificationValid: true
        )
    ]
}
