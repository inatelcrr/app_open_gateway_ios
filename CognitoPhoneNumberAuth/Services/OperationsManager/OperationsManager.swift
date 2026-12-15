//
//  OperationsManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 13/07/26.
//

import Foundation
import OSLog
import SwiftData

// MARK: - DTOs

struct OperationsPaginatedResponse: Codable {
    let operations: [OperationApiResponse]
    let lastEvaluatedTimestamp: Int?
    let hasMore: Bool
}

struct OperationApiResponse: Codable {
    let phoneNumber: String
    let mobileCarrier: String
    let createdAt: Int
    let transactionId: String
    let operationType: String
    let status: String
    let totalCost: Double
    let openGatewayLogs: [OperationLogApiResponse]?
}

struct OperationLogApiResponse: Codable {
    let type: String
    let timestamp: Int
    let cost: Double
    let data: String
}

// MARK: - Manager

@Observable
final class OperationsManager {
    static let shared = OperationsManager()

    private(set) var operations: [SchemaV1.OperationModel] = []

    @ObservationIgnored
    private let configurationManager = ConfigurationManager.shared

    @ObservationIgnored
    private let authenticationManager = AuthenticationManager.shared

    @ObservationIgnored
    private let rateLimitManager = RateLimitManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "OperationsManager",
        category: "Operations"
    )

    @ObservationIgnored
    private var modelContext: ModelContext?

    private init() {}

    func initialize(container: ModelContainer) {
        self.modelContext = container.mainContext
        self.loadOperationsFromDb()
    }

    // MARK: - Public Methods

    func fetchOperationsAndSave() async {
        let latestTimestamp = getLatestOperationTimestamp()
        await fetchOperationsFromApi(from: latestTimestamp)
        self.loadOperationsFromDb()
    }

    func getAllOperations() -> [SchemaV1.OperationModel] {
        guard let context = self.modelContext else { return [] }

        let descriptor = FetchDescriptor<SchemaV1.OperationModel>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        do {
            return try context.fetch(descriptor)
        } catch {
            logger.error("Failed to fetch operations: \(error.localizedDescription)")
            return []
        }
    }

    func getOperationLogs(forTransactionId transactionId: String) -> [SchemaV1.OperationLogModel] {
        guard let context = self.modelContext else { return [] }

        let descriptor = FetchDescriptor<SchemaV1.OperationLogModel>(
            predicate: #Predicate { $0.operationTransactionId == transactionId },
            sortBy: [SortDescriptor(\.timestamp, order: .forward)]
        )

        do {
            return try context.fetch(descriptor)
        } catch {
            logger.error("Failed to fetch operation logs: \(error.localizedDescription)")
            return []
        }
    }

    func deleteAllOperations() {
        guard let context = self.modelContext else { return }

        do {
            try context.delete(model: SchemaV1.OperationModel.self)
            try context.save()
            self.operations = []
            logger.info("All operations deleted")
        } catch {
            logger.error("Failed to delete operations: \(error.localizedDescription)")
        }
    }

    func deleteAllOperationLogs() {
        guard let context = self.modelContext else { return }

        do {
            try context.delete(model: SchemaV1.OperationLogModel.self)
            try context.save()
            logger.info("All operation logs deleted")
        } catch {
            logger.error("Failed to delete operation logs: \(error.localizedDescription)")
        }
    }

    // MARK: - Private Methods

    private func loadOperationsFromDb() {
        self.operations = getAllOperations()
    }

    private func getLatestOperationTimestamp() -> Int {
        guard let context = self.modelContext else { return 0 }

        var descriptor = FetchDescriptor<SchemaV1.OperationModel>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1

        do {
            let latest = try context.fetch(descriptor).first
            if let latestCreatedAt = latest?.createdAt {
                return Int(latestCreatedAt)
            }
        } catch {
            logger.error("Failed to get latest operation timestamp: \(error.localizedDescription)")
        }
        return 0
    }

    private func fetchOperationsFromApi(
        from: Int,
        lastEvaluatedTimestamp: Int? = nil
    ) async {
        guard let accessToken = await authenticationManager.getAccessToken() else {
            logger.error("No access token available for fetching operations")
            return
        }

        let now = Int(Date().timeIntervalSince1970 * 1000)
        let limit = 5

        var urlString = "\(configurationManager.appConfig.mobileBaseUrl)operations?from=\(from)&to=\(now)&limit=\(limit)"
        if let lastTimestamp = lastEvaluatedTimestamp {
            urlString += "&lastEvaluatedTimestamp=\(lastTimestamp)"
        }

        guard let url = URL(string: urlString) else {
            logger.error("Invalid operations URL")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        do {
            let (data, response) = try await SecureURLSession.shared.data(for: request)

            if await rateLimitManager.handleResponse(data: data, response: response) {
                return
            }

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200
            else {
                logger.error("Operations fetch failed with non-200 status")
                return
            }

            let decoded = try JSONDecoder().decode(OperationsPaginatedResponse.self, from: data)

            if !decoded.operations.isEmpty {
                saveOperationsWithLogs(decoded.operations)
            }

            if decoded.hasMore, let nextTimestamp = decoded.lastEvaluatedTimestamp {
                await fetchOperationsFromApi(from: from, lastEvaluatedTimestamp: nextTimestamp)
            }
        } catch {
            logger.error("Operations fetch failed: \(error.localizedDescription)")
        }
    }

    private func saveOperationsWithLogs(_ apiOperations: [OperationApiResponse]) {
        guard let context = self.modelContext else { return }

        for apiOperation in apiOperations {
            let operation = SchemaV1.OperationModel(
                transactionId: apiOperation.transactionId,
                phoneNumber: apiOperation.phoneNumber,
                mobileCarrier: apiOperation.mobileCarrier,
                createdAt: Double(apiOperation.createdAt),
                operationType: apiOperation.operationType,
                status: apiOperation.status,
                totalCost: apiOperation.totalCost
            )
            context.insert(operation)

            if let logs = apiOperation.openGatewayLogs {
                for log in logs {
                    let logModel = SchemaV1.OperationLogModel(
                        logId: "\(apiOperation.transactionId)-\(log.type)-\(log.timestamp)",
                        operationTransactionId: apiOperation.transactionId,
                        type: log.type,
                        timestamp: Double(log.timestamp),
                        cost: log.cost,
                        data: log.data
                    )
                    context.insert(logModel)
                }
            }
        }

        do {
            try context.save()
            logger.info("Operations and logs persisted: \(apiOperations.count) operations")
        } catch {
            logger.error("Failed to save operations: \(error.localizedDescription)")
        }
    }
}
