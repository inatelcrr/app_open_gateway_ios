//
//  KycMatchModel.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 14/11/25.
//

extension SchemaV1.KycMatchDataValidationModel {
    @MainActor static let empty = SchemaV1.KycMatchDataValidationModel(
        content: "",
        match: false,
        matchScore: 0,
        isApproved: false,
        isChecked: false,
        isAvailable: false
    )
}

extension SchemaV1.KycMatchModel {
    @MainActor static let empty = SchemaV1.KycMatchModel(
        id: "",
        validatedAt: 0,
        idDocument: .empty,
        name: .empty,
        givenName: .empty,
        address: .empty,
        streetName: .empty,
        streetNumber: .empty,
        postalCode: .empty,
        region: .empty,
        locality: .empty,
        country: .empty,
        email: .empty,
        birthdate: .empty,
        gender: .empty,
        houseNumberExtension: .empty,
        familyName: .empty,
        nameKanaHankaku: .empty,
        nameKanaZenkaku: .empty,
        middleNames: .empty,
        familyNameAtBirth: .empty
    )
    
    /*
    @MainActor static let sampleData = [
        SchemaV1.KycMatchModel(
            id: "sample-1",
            idDocument: SchemaV1.KycMatchDataValidationModel(
                content: "ID123456789",
                match: true,
                matchScore: 95,
                isApproved: true,
                isChecked: true,
                isAvailable: true
            ),
            name: SchemaV1.KycMatchDataValidationModel(
                content: "John Doe",
                match: true,
                matchScore: 98,
                isApproved: true,
                isChecked: true,
                isAvailable: true
            ),
            givenName: SchemaV1.KycMatchDataValidationModel(
                content: "John",
                match: true,
                matchScore: 98,
                isApproved: true,
                isChecked: true,
                isAvailable: true
            ),
            address: SchemaV1.KycMatchDataValidationModel(
                content: "123 Main St",
                match: true,
                matchScore: 92,
                isApproved: true,
                isChecked: true,
                isAvailable: true
            )
        ),

        // Mixed combinations
        SchemaV1.KycMatchModel(
            id: "sample-2",
            idDocument: SchemaV1.KycMatchDataValidationModel(
                content: "ID987654321",
                match: false,
                matchScore: 45,
                isApproved: false,
                isChecked: true,
                isAvailable: true
            ),
            name: SchemaV1.KycMatchDataValidationModel(
                content: "Jane Smith",
                match: true,
                matchScore: 88,
                isApproved: false,
                isChecked: false,
                isAvailable: true
            ),
            givenName: SchemaV1.KycMatchDataValidationModel(
                content: "Jane",
                match: true,
                matchScore: 88,
                isApproved: false,
                isChecked: false,
                isAvailable: true
            ),
            email: SchemaV1.KycMatchDataValidationModel(
                content: "jane@example.com",
                match: true,
                matchScore: 100,
                isApproved: true,
                isChecked: false,
                isAvailable: false
            )
        ),

        // All false combination
        SchemaV1.KycMatchModel(
            id: "sample-3",
            country: SchemaV1.KycMatchDataValidationModel(
                content: "USA",
                match: false,
                matchScore: 60,
                isApproved: false,
                isChecked: false,
                isAvailable: false
            ),
            birthdate: SchemaV1.KycMatchDataValidationModel(
                content: "1990-01-01",
                match: false,
                matchScore: 0,
                isApproved: false,
                isChecked: false,
                isAvailable: false
            ),
            gender: SchemaV1.KycMatchDataValidationModel(
                content: "M",
                match: false,
                matchScore: 25,
                isApproved: false,
                isChecked: false,
                isAvailable: false
            )
        ),

        // Comprehensive example with all fields
        SchemaV1.KycMatchModel(
            id: "sample-4",
            idDocument: SchemaV1.KycMatchDataValidationModel(
                content: "PASS123ABC",
                match: true,
                matchScore: 85,
                isApproved: true,
                isChecked: false,
                isAvailable: true
            ),
            name: SchemaV1.KycMatchDataValidationModel(
                content: "Alice Johnson",
                match: false,
                matchScore: 70,
                isApproved: false,
                isChecked: true,
                isAvailable: false
            ),
            address: SchemaV1.KycMatchDataValidationModel(
                content: "456 Oak Ave",
                match: true,
                matchScore: 90,
                isApproved: false,
                isChecked: false,
                isAvailable: true
            ),
            streetName: SchemaV1.KycMatchDataValidationModel(
                content: "Oak Avenue",
                match: true,
                matchScore: 95,
                isApproved: true,
                isChecked: true,
                isAvailable: false
            ),
            streetNumber: SchemaV1.KycMatchDataValidationModel(
                content: "456",
                match: false,
                matchScore: 80,
                isApproved: false,
                isChecked: true,
                isAvailable: true
            ),
            postalCode: SchemaV1.KycMatchDataValidationModel(
                content: "12345",
                match: true,
                matchScore: 100,
                isApproved: false,
                isChecked: false,
                isAvailable: false
            ),
            region: SchemaV1.KycMatchDataValidationModel(
                content: "California",
                match: false,
                matchScore: 65,
                isApproved: true,
                isChecked: false,
                isAvailable: true
            ),
            locality: SchemaV1.KycMatchDataValidationModel(
                content: "San Francisco",
                match: true,
                matchScore: 88,
                isApproved: true,
                isChecked: true,
                isAvailable: true
            ),
            country: SchemaV1.KycMatchDataValidationModel(
                content: "United States",
                match: false,
                matchScore: 75,
                isApproved: false,
                isChecked: false,
                isAvailable: false
            ),
            email: SchemaV1.KycMatchDataValidationModel(
                content: "alice@test.com",
                match: true,
                matchScore: 92,
                isApproved: true,
                isChecked: false,
                isAvailable: false
            ),
            birthdate: SchemaV1.KycMatchDataValidationModel(
                content: "1985-05-15",
                match: false,
                matchScore: 55,
                isApproved: false,
                isChecked: true,
                isAvailable: true
            ),
            gender: SchemaV1.KycMatchDataValidationModel(
                content: "F",
                match: true,
                matchScore: 100,
                isApproved: false,
                isChecked: false,
                isAvailable: true
            ),
            houseNumberExtension: SchemaV1.KycMatchDataValidationModel(
                content: "Apt 2B",
                match: false,
                matchScore: 40,
                isApproved: true,
                isChecked: true,
                isAvailable: false
            ),
            familyName: SchemaV1.KycMatchDataValidationModel(
                content: "Johnson",
                match: true,
                matchScore: 96,
                isApproved: true,
                isChecked: false,
                isAvailable: true
            ),
            nameKanaHankaku: SchemaV1.KycMatchDataValidationModel(
                content: "ｱﾘｽ",
                match: false,
                matchScore: 30,
                isApproved: false,
                isChecked: true,
                isAvailable: false
            ),
            nameKanaZenkaku: SchemaV1.KycMatchDataValidationModel(
                content: "アリス",
                match: true,
                matchScore: 85,
                isApproved: false,
                isChecked: false,
                isAvailable: true
            ),
            middleNames: SchemaV1.KycMatchDataValidationModel(
                content: "Marie",
                match: false,
                matchScore: 50,
                isApproved: true,
                isChecked: true,
                isAvailable: true
            ),
            familyNameAtBirth: SchemaV1.KycMatchDataValidationModel(
                content: "Williams",
                match: true,
                matchScore: 78,
                isApproved: false,
                isChecked: true,
                isAvailable: false
            )
        ),
    ]
    */
}
