//
//  SampleData.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 12/11/25.
//

import Foundation
import SwiftData


@MainActor
class SampleData {
    static let shared = SampleData()

    let modelContainer: ModelContainer

    var context: ModelContext {
        modelContainer.mainContext
    }

    private init() {
        let schema = Schema([
            SchemaV1.UserPhoneInfoModel.self,
            SchemaV1.KycMatchModel.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)


        do {
            modelContainer = try ModelContainer(for: schema, configurations: [modelConfiguration])
            
            self.insertSampleData()
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }
    
    private func insertSampleData() {
        for userPhoneInfoModel in SchemaV1.UserPhoneInfoModel.sampleData {
            context.insert(userPhoneInfoModel)
        }
        
        /*
        for kycMatchModel in SchemaV1.KycMatchModel.sampleData {
            context.insert(kycMatchModel)
        }
        */
    }
}
