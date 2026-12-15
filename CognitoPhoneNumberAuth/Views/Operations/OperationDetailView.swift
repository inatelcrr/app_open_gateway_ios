//
//  OperationDetailView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 09/07/26.
//

import SwiftUI

struct OperationLogInfo: Identifiable, Codable {
    var id: String { "\(type)-\(timestamp)" }
    let type: String
    let timestamp: Double
    let cost: Double
    let data: OperationLogData?

    var formattedType: String {
        switch type.uppercased() {
        case "NUMBER_VERIFICATION": return String(localized: "log_type_number_verification")
        case "SIM_SWAP", "SIM_SWAP_CHECK": return String(localized: "log_type_sim_swap")
        case "DEVICE_SWAP", "DEVICE_SWAP_CHECK": return String(localized: "log_type_device_swap")
        case "KYC_MATCH": return String(localized: "log_type_kyc_match")
        case "DEVICE_LOCATION_CHECK": return String(localized: "log_type_device_location")
        case "SMS_2FA": return String(localized: "log_type_sms_2fa")
        case "SMS_2FA_SEND": return String(localized: "log_type_sms_2fa_send")
        case "SMS_2FA_VALIDATE": return String(localized: "log_type_sms_2fa_validate")
        case "SCAM_SIGNAL": return String(localized: "log_type_scam_signal")
        case "TENURE": return String(localized: "log_type_tenure")
        case "MOST_FREQUENT_LOCATION": return String(localized: "log_type_most_frequent_location")
        case "DEVICE_CONNECTIVITY_STATUS": return String(localized: "log_type_device_connectivity")
        case "DEVICE_ROAMING_STATUS": return String(localized: "log_type_device_roaming")
        case "TELCO_INDEX": return String(localized: "log_type_telco_index")
        case "AGE_VERIFICATION": return String(localized: "log_type_age_verification")
        default: return type
        }
    }

    var documentationType: DocumentationType {
        switch type.uppercased() {
        case "NUMBER_VERIFICATION": return .numberVerification
        case "SIM_SWAP", "SIM_SWAP_CHECK": return .simSwap
        case "DEVICE_SWAP", "DEVICE_SWAP_CHECK": return .deviceSwap
        case "KYC_MATCH": return .kycMatch
        case "DEVICE_LOCATION_CHECK": return .deviceLocationVerification
        case "TENURE": return .tenure
        case "SCAM_SIGNAL": return .scamSignal
        case "TELCO_INDEX": return .telcoIndex
        case "MOST_FREQUENT_LOCATION": return .mostFrequentLocation
        case "DEVICE_CONNECTIVITY_STATUS": return .deviceConnectivityStatus
        case "DEVICE_ROAMING_STATUS": return .deviceRoamingStatus
        case "SMS_2FA", "SMS_2FA_SEND", "SMS_2FA_VALIDATE": return .sms2FA
        case "AGE_VERIFICATION": return .ageVerification
        default: return .numberVerification
        }
    }
}

struct OperationLogData: Codable {
    let isValid: Bool?
    let latestChange: Double?
    let swapped: Bool?
    let nameMatchScore: Int?
    let isIdDocumentValid: Bool?
    let verificationResult: Bool?
    let score: Int?
    let roaming: Bool?
    let countryCode: Int?
    let callInProgress: Bool?
    let inboundCall: Bool?
    let ageCheck: Bool?
    let scoringValue: String?
    let contractType: String?
}

struct OperationDetailView: View {
    let operation: OperationInfo

    @State private var logs: [OperationLogInfo] = []
    @State private var documentationType: DocumentationType?

    private let operationsManager = OperationsManager.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(String(localized: "operation_details"))
                    .font(.title2)
                    .foregroundStyle(.tint)

                VStack(alignment: .leading, spacing: 12) {
                    DetailRow(label: String(localized: "operation_type"), value: operation.formattedType)
                    DetailRow(label: String(localized: "operation_status"), value: operation.formattedStatus)
                    DetailRow(label: String(localized: "operation_transaction_id"), value: operation.transactionId)
                    DetailRow(label: String(localized: "operation_total_cost"), value: formatCurrency(operation.totalCost))
                    DetailRow(label: String(localized: "operation_date"), value: formatDetailDate(operation.createdAt))
                    DetailRow(label: String(localized: "operation_mobile_carrier"), value: operation.mobileCarrier)
                    DetailRow(label: String(localized: "operation_phone_number"), value: operation.phoneNumber)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                if !logs.isEmpty {
                    Text(String(localized: "operation_logs"))
                        .font(.headline)

                    ForEach(logs) { log in
                        LogCardView(log: log, onDocClick: { type in
                            documentationType = type
                        })
                    }
                }
            }
            .padding(16)
        }
        .navigationTitle(String(localized: "operation_details"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            parseLogs()
        }
        .fullScreenCover(item: $documentationType) { type in
            DocumentationWebView(
                type: type,
                onDismiss: { documentationType = nil }
            )
        }
    }

    private func parseLogs() {
        let logModels = operationsManager.getOperationLogs(forTransactionId: operation.transactionId)
        logs = logModels.map { logModel in
            let logData: OperationLogData?
            if let jsonData = logModel.data.data(using: .utf8) {
                logData = try? JSONDecoder().decode(OperationLogData.self, from: jsonData)
            } else {
                logData = nil
            }
            return OperationLogInfo(
                type: logModel.type,
                timestamp: logModel.timestamp,
                cost: logModel.cost,
                data: logData
            )
        }
    }

    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale.current
        return formatter.string(from: NSNumber(value: amount)) ?? "$\(amount)"
    }

    private func formatDetailDate(_ timestamp: Double) -> String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        return DateFormatter.localizedString(from: date, dateStyle: .medium, timeStyle: .short)
    }
}

private struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body)
                .foregroundStyle(.primary)
            Divider()
        }
    }
}

private struct LogCardView: View {
    let log: OperationLogInfo
    let onDocClick: (DocumentationType) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(log.formattedType)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundStyle(.tint)
                Spacer()
                Button(action: { onDocClick(log.documentationType) }) {
                    Text(String(localized: "documentation"))
                        .font(.caption)
                        .underline()
                }
            }

            if let data = log.data {
                Text(formatLogData(data: data, type: log.type))
                    .font(.body)
            }

            HStack {
                Text(formatLogDate(log.timestamp))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(localized: "operation_cost \(formatLogCurrency(log.cost))"))
                    .font(.caption)
                    .fontWeight(.medium)
            }
        }
        .padding(12)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(.separator), lineWidth: 1)
        )
    }

    
    private func formatLogData(data: OperationLogData, type: String) -> String {
        switch type.uppercased() {
        case "NUMBER_VERIFICATION":
            let valid = data.isValid == true ? String(localized: "log_data_valida") : String(localized: "log_data_invalida")
            return String(localized: "log_data_number_verification \(valid)")
        case "SIM_SWAP":
            let valid = data.isValid == true ? String(localized: "log_data_valid") : String(localized: "log_data_invalid")
            return String(localized: "log_data_sim_swap_status \(valid)")
        case "SIM_SWAP_CHECK":
            let swapped = data.swapped == true ? String(localized: "yes") : String(localized: "no")
            return String(localized: "log_data_sim_swapped \(swapped)")
        case "DEVICE_SWAP":
            let valid = data.isValid == true ? String(localized: "log_data_valid") : String(localized: "log_data_invalid")
            return String(localized: "log_data_device_swap_status \(valid)")
        case "DEVICE_SWAP_CHECK":
            let swapped = data.swapped == true ? String(localized: "yes") : String(localized: "no")
            return String(localized: "log_data_device_swapped \(swapped)")
        case "KYC_MATCH":
            let score = data.nameMatchScore ?? 0
            let idValid = data.isIdDocumentValid == true ? String(localized: "log_data_valid") : String(localized: "log_data_invalid")
            return String(localized: "log_data_kyc_match \(score) \(idValid)")
        case "DEVICE_LOCATION_CHECK":
            let result = data.verificationResult == true ? String(localized: "log_data_within") : String(localized: "log_data_outside")
            return String(localized: "log_data_device_location \(result)")
        case "SCAM_SIGNAL":
            if data.callInProgress == true {
                let inbound = data.inboundCall == true ? String(localized: "yes") : String(localized: "no")
                return String(localized: "log_data_scam_signal_call \(inbound)")
            } else {
                return String(localized: "log_data_scam_signal_no_call")
            }
        case "MOST_FREQUENT_LOCATION":
            let score = data.score ?? 0
            return String(localized: "log_data_score \(score)")
        case "DEVICE_ROAMING_STATUS":
            let roaming = data.roaming == true ? String(localized: "log_data_roaming") : String(localized: "log_data_home_network")
            let code = data.countryCode ?? 0
            return String(localized: "log_data_roaming_status \(roaming) \(code)")
        case "AGE_VERIFICATION":
            let verified = data.ageCheck == true ? String(localized: "log_data_verified") : String(localized: "log_data_not_verified")
            return String(localized: "log_data_age_verification \(verified)")
        default:
            return ""
        }
    }

    private func formatLogDate(_ timestamp: Double) -> String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        return DateFormatter.localizedString(from: date, dateStyle: .medium, timeStyle: .short)
    }

    private func formatLogCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale.current
        return formatter.string(from: NSNumber(value: amount)) ?? "$\(amount)"
    }
}

#Preview {
    NavigationStack {
        OperationDetailView(
            operation: OperationInfo(
                id: "1",
                transactionId: "txn-123",
                phoneNumber: "+5535999999888",
                mobileCarrier: "VIVO S.A.",
                createdAt: 1720000000000,
                operationType: "SIGNIN",
                status: "SUCCEED",
                totalCost: 0.05
            )
        )
    }
}
