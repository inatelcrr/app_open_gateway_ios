//
//  ConsentDialogView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 09/07/26.
//

import SwiftUI

struct ConsentDialogView: View {
    @Binding var marketingSubscription: Bool
    let onAccept: () -> Void
    let onCancel: () -> Void

    private let privacyPolicyUrl = AppInfo.privacyPolicyUrl

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(String(localized: "consent_dialog_title"))
                    .font(.title3)
                    .fontWeight(.semibold)

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "consent_dialog_message"))
                        .font(.body)
                    + Text(String(localized: "consent_dialog_privacy_policy_link_text"))
                        .font(.body)
                        .foregroundColor(.accentColor)
                        .underline()
                    + Text(".")
                        .font(.body)
                }
                .onTapGesture {
                    if let url = URL(string: privacyPolicyUrl) {
                        UIApplication.shared.open(url)
                    }
                }

                Toggle(isOn: $marketingSubscription) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "consent_dialog_marketing_checkbox"))
                            .font(.body)
                        + Text(String(localized: "consent_dialog_marketing_checkbox_link_text"))
                            .font(.body)
                            .foregroundColor(.accentColor)
                            .underline()
                    }
                }
                .toggleStyle(.switch)

                Spacer()

                HStack {
                    Button(action: onCancel) {
                        Text(String(localized: "cancel"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button(action: onAccept) {
                        Text(String(localized: "ok"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
            .padding(24)
        }
    }
}

#Preview {
    ConsentDialogView(
        marketingSubscription: .constant(false),
        onAccept: {},
        onCancel: {}
    )
}
