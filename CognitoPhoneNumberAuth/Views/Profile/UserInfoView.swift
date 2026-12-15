//
//  UserInfoView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 14/11/25.
//

import SwiftUI

struct UserInfoView: View {
    @Environment(UserPhoneInfoManager.self) private var userPhoneInfoManager
    @State private var isLoading = false

    var body: some View {
        List {
            Section {
                InfoRow(String(localized: "phone_number"), userPhoneInfoManager.userPhoneInfo.phoneNumber)
                InfoRow(String(localized: "mobile_carrier"), userPhoneInfoManager.userPhoneInfo.mobileCarrier)
            }

            Section(String(localized: "status")) {
                InfoRow(String(localized: "blocked"), userPhoneInfoManager.userPhoneInfo.isBlocked ? String(localized: "yes") : String(localized: "no"))
                InfoRow(String(localized: "blocked_reason"), userPhoneInfoManager.userPhoneInfo.blockedReason.localizedString)
                InfoRow(String(localized: "granted_scope"), userPhoneInfoManager.userPhoneInfo.grantedScope.localizedString)
            }

            Section(String(localized: "open_gateway")) {
                if let verification = userPhoneInfoManager.userPhoneInfo.latestOpenGatewayVerification {
                    InfoRow(String(localized: "latest_verification"), formatDate(verification))
                }
                if let simSwapValid = userPhoneInfoManager.userPhoneInfo.isSimSwapValid {
                    InfoRow(String(localized: "sim_swap_valid"), simSwapValid ? String(localized: "yes") : String(localized: "no"))
                }
                if let simSwapChange = userPhoneInfoManager.userPhoneInfo.latestSimSwapChange {
                    InfoRow(String(localized: "latest_sim_swap"), formatDate(simSwapChange))
                }
                if let deviceSwapValid = userPhoneInfoManager.userPhoneInfo.isDeviceSwapValid {
                    InfoRow(String(localized: "device_swap_valid"), deviceSwapValid ? String(localized: "yes") : String(localized: "no"))
                }
                if let deviceSwap = userPhoneInfoManager.userPhoneInfo.latestDeviceSwap {
                    InfoRow(String(localized: "latest_device_swap"), formatDate(deviceSwap))
                }
                if let numberVerificationValid = userPhoneInfoManager.userPhoneInfo.isNumberVerificationValid {
                    InfoRow(String(localized: "number_verification_valid"), numberVerificationValid ? String(localized: "yes") : String(localized: "no"))
                }
            }

            Section {
                InfoRow(String(localized: "created_at"), formatDate(userPhoneInfoManager.userPhoneInfo.createdAt))
            }
        }
        .navigationTitle(String(localized: "user_info"))
        .overlay {
            if isLoading {
                ProgressView()
            }
        }
        .onAppear {
            Task {
                isLoading = true
                let _ = await userPhoneInfoManager.fetchUserPhoneInfo()
                isLoading = false
            }
        }
    }
}

func InfoRow(_ label: String, _ value: String) -> some View {
    HStack {
        Text(label)
        Spacer()
        Text(value)
            .foregroundColor(.secondary)
    }
}

func formatDate(_ timestamp: Double) -> String {
    let date = Date(timeIntervalSince1970: timestamp / 1000)
    return DateFormatter.localizedString(from: date, dateStyle: .medium, timeStyle: .short)
}

#Preview {
    NavigationStack {
        UserInfoView()
            .environment(AuthenticationManager.shared)
            .environment(UserPhoneInfoManager.shared)
    }
}
