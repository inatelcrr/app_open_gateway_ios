//
//  UserRegistrationView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 14/11/25.
//

import SwiftUI

struct UserRegistrationView: View {
    @Environment(KycMatchManager.self) private var kycMatchManager
    @State private var editableKycMatchFields = EditableKycMatchFields()

    @State private var isLoading = false
    @State private var isShowingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    @State private var noMobileConnection = false

    @State private var validateDisabled = false
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""
    @State private var documentationType: DocumentationType?

    var body: some View {
        @Bindable var kycMatchModel = kycMatchManager.kycMatchModel
        Form {
            Section {
                VStack(spacing: 8) {
                    Text(String(localized: "kyc_match_process"))
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)

                    Button(action: { documentationType = .kycMatch }) {
                        Text(String(localized: "kyc_match"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                }

                VStack(spacing: 8) {
                    Text(String(localized: "kyc_match_authorization_code_flow"))
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)

                    Button(action: { documentationType = .authorizationCodeFlow }) {
                        Text(String(localized: "authorization_code_flow"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                }
            }

            Section(String(localized: "personal_information")) {
                KycFieldRow(
                    title: String(localized: "full_name"),
                    data: $kycMatchModel.name,
                    content: $editableKycMatchFields.name
                )
                KycFieldRow(
                    title: String(localized: "id_document"),
                    data: $kycMatchModel.idDocument,
                    content: $editableKycMatchFields.idDocument
                )
            }

            Section(String(localized: "address")) {
                KycFieldRow(
                    title: String(localized: "street_name"),
                    data: $kycMatchModel.streetName,
                    content: $editableKycMatchFields.streetName
                )
                KycFieldRow(
                    title: String(localized: "street_number"),
                    data: $kycMatchModel.streetNumber,
                    content: $editableKycMatchFields.streetNumber
                )
                KycFieldRow(
                    title: String(localized: "postal_code"),
                    data: $kycMatchModel.postalCode,
                    content: $editableKycMatchFields.postalCode
                )
                KycFieldRow(
                    title: String(localized: "locality"),
                    data: $kycMatchModel.locality,
                    content: $editableKycMatchFields.locality
                )
            }

            Section {
                InfoRow(
                    String(localized: "validated_at"),
                    kycMatchModel.validatedAt > 0 ? formatDate(kycMatchModel.validatedAt) : String(localized: "never")
                )
            }

            Section {
                Button(action: { startValidation() }) {
                    Text(String(localized: "validate"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(validateDisabled)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .navigationTitle(String(localized: "user_registration"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { startValidation() }) {
                    Label(String(localized: "validate"), systemImage: "checkmark.shield")
                }
                .disabled(validateDisabled)
            }
        }
        .overlay {
            if isLoading {
                ProgressView()
            } else if isShowingProgressView {
                ProgressViewTitleSpinner(
                    progressViewTitle: progressViewTitle
                )
            }
        }
        .alert(isPresented: $isShowingAlert) {
            if noMobileConnection {
                return Alert(
                    title: Text(alertTitle),
                    message: Text(buildOpenSettingsMessage(alertMessage: alertMessage)),
                    primaryButton: .default(Text(String(localized: "open_settings"))) {
                        openAppSettings()
                    },
                    secondaryButton: .cancel()
                )
            } else {
                return Alert(
                    title: Text(alertTitle),
                    message: Text(alertMessage),
                    dismissButton: .default(Text(String(localized: "ok")))
                )
            }
        }
        .fullScreenCover(item: $documentationType) { type in
            DocumentationWebView(
                type: type,
                onDismiss: { documentationType = nil }
            )
        }
        .onAppear {
            Task {
                isLoading = true
                let _ = await kycMatchManager.fetchKycMatch()
                isLoading = false
            }
        }
    }

    private func startValidation() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        Task {
            validateDisabled = true
            progressViewTitle = String(localized: "validating_your_records")
            isShowingProgressView = true
            noMobileConnection = false
            let result = await validateKycMatch()
            isShowingProgressView = false
            validateDisabled = false
            progressViewTitle = ""
            switch result {
            case .error(let title, let description):
                alertTitle = title
                alertMessage = description
                isShowingAlert = true
            case .ok:
                TipsManager.shared.incrementNewOperations()
                alertTitle = String(localized: "validation_completed")
                alertMessage = String(localized: "personal_records_verified")
                isShowingAlert = true
            case .noMobileConnection(let title, let description):
                noMobileConnection = true
                alertTitle = title
                alertMessage = description
                isShowingAlert = true
            }
        }
    }

    private func validateKycMatch() async -> KycMatchOperationResult {
        return await kycMatchManager.validateKycMatch(editableKycMatchFields: editableKycMatchFields)
    }
}

struct KycFieldRow: View {
    let title: String
    @Binding var data: SchemaV1.KycMatchDataValidationModel
    @Binding var content: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
            }

            TextField(String(localized: "enter \(title.lowercased())"), text: $content)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .onAppear {
                    if content.isEmpty && !data.content.isEmpty {
                        content = data.content
                    }
                }
                .onChange(of: data.content) { _, newValue in
                    if content.isEmpty && !newValue.isEmpty {
                        content = newValue
                    }
                }

            HStack(spacing: 16) {
                StatusIndicator(title: String(localized: "match"), isOn: data.match, color: .green)
                StatusIndicator(title: String(localized: "approved"), isOn: data.isApproved, color: .blue)
                StatusIndicator(title: String(localized: "checked"), isOn: data.isChecked, color: Color(red: 0.8, green: 0.35, blue: 0.0))
                StatusIndicator(title: String(localized: "available"), isOn: data.isAvailable, color: .purple)
            }
        }
        .padding(.vertical, 4)
    }
}

struct StatusIndicator: View {
    let title: String
    let isOn: Bool
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isOn ? color : .secondary)
                .font(.caption)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(isOn ? String(localized: "yes") : String(localized: "no"))")
    }
}

struct EditableKycMatchFields {
    var name = ""
    var givenName = ""
    var idDocument = ""
    var email = ""
    var birthdate = ""
    var gender = ""
    var address = ""
    var streetName = ""
    var streetNumber = ""
    var postalCode = ""
    var region = ""
    var locality = ""
    var country = ""
    var familyName = ""
    var middleNames = ""
    var familyNameAtBirth = ""
    var houseNumberExtension = ""
    var nameKanaHankaku = ""
    var nameKanaZenkaku = ""
}

#Preview {
    NavigationStack {
        UserRegistrationView()
            .environment(KycMatchManager.shared)
    }
}
