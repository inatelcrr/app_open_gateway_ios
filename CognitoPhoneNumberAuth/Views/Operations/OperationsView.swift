//
//  OperationsView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 09/07/26.
//

import SwiftUI

struct OperationInfo: Identifiable, Hashable {
    let id: String
    let transactionId: String
    let phoneNumber: String
    let mobileCarrier: String
    let createdAt: Double
    let operationType: String
    let status: String
    let totalCost: Double

    var formattedType: String {
        switch operationType.uppercased() {
        case "SIGNIN": return String(localized: "operation_type_signin")
        case "SIGNIN_CD": return String(localized: "operation_type_signin_cd")
        case "SIGNUP": return String(localized: "operation_type_signup")
        case "SIGNUP_CD": return String(localized: "operation_type_signup_cd")
        case "PHONE_NUMBER_VERIFICATION": return String(localized: "operation_type_phone_verification")
        case "PHONE_NUMBER_ASSOCIATION": return String(localized: "operation_type_phone_association")
        case "PIX_TRANSFER": return String(localized: "operation_type_pix_transfer")
        case "KYC_MATCH": return String(localized: "operation_type_kyc_match")
        case "RIDE_SHARING": return String(localized: "operation_type_ride_sharing")
        case "DEMO1": return String(localized: "operation_type_demo")
        case "OTHER": return String(localized: "operation_type_other")
        default: return operationType
        }
    }

    var formattedStatus: String {
        switch status.uppercased() {
        case "SUCCEED": return String(localized: "operation_status_succeed")
        case "RESTRICTED": return String(localized: "operation_status_restricted")
        case "FAILED": return String(localized: "operation_status_failed")
        default: return String(localized: "operation_status_unknown")
        }
    }
}

struct OperationsView: View {
    var body: some View {
        NavigationStack {
            OperationsContentView()
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        NavigationLink(destination: ProfileView()) {
                            Label(String(localized: "profile"), systemImage: "person")
                        }
                    }
                }
                .navigationDestination(for: OperationInfo.self) { operation in
                    OperationDetailView(operation: operation)
                }
        }
    }
}

/// Embeddable operations content without its own NavigationStack.
/// Use this when pushing from within an existing NavigationStack.
struct OperationsContentView: View {
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let operationsManager = OperationsManager.shared

    private var operations: [OperationInfo] {
        operationsManager.operations.map { model in
            OperationInfo(
                id: model.transactionId,
                transactionId: model.transactionId,
                phoneNumber: model.phoneNumber,
                mobileCarrier: model.mobileCarrier,
                createdAt: model.createdAt,
                operationType: model.operationType,
                status: model.status,
                totalCost: model.totalCost
            )
        }
    }

    var body: some View {
        Group {
            if isLoading && operations.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage = errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if operations.isEmpty {
                Text(String(localized: "no_operations_available"))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(operations) { operation in
                    NavigationLink(value: operation) {
                        OperationCardView(operation: operation)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(String(localized: "operations"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button(action: { fetchOperations() }) {
                    Label(String(localized: "refresh"), systemImage: "arrow.clockwise")
                }
            }
        }
        .onAppear {
            TipsManager.shared.clearNewOperations()
            if operations.isEmpty {
                fetchOperations()
            }
        }
    }

    private func fetchOperations() {
        isLoading = true
        errorMessage = nil

        Task {
            await operationsManager.fetchOperationsAndSave()
            isLoading = false
        }
    }
}

private struct OperationCardView: View {
    let operation: OperationInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(operation.formattedType)
                        .font(.headline)
                        .fontWeight(.bold)
                    Text(operation.formattedStatus)
                        .font(.caption)
                        .foregroundStyle(operation.status.uppercased() == "SUCCEED" ? .green : .secondary)
                }
                Spacer()
                Text(formatCurrency(operation.totalCost))
                    .font(.title3)
                    .fontWeight(.heavy)
                    .foregroundStyle(.tint)
            }

            Divider()

            HStack(spacing: 8) {
                Image(systemName: "clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formatOperationDate(operation.createdAt))
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(String(localized: "created_at") + ": " + formatOperationDate(operation.createdAt))

            Text("ID: \(operation.transactionId)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
    }

    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale.current
        return formatter.string(from: NSNumber(value: amount)) ?? "$\(amount)"
    }

    private func formatOperationDate(_ timestamp: Double) -> String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        return DateFormatter.localizedString(from: date, dateStyle: .medium, timeStyle: .short)
    }
}

#Preview {
    OperationsView()
        .environment(AuthenticationManager.shared)
}
