//
//  SignInView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 16/09/25.
//

import SwiftUI

struct SignInView: View {
    @State private var phoneNumber = ""
    @State private var isValid = false

    @State private var isShowingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""

    @State private var signInDisabled = false
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""
    @State private var noMobileConnection = false

    @State private var showConsentDialog = false
    @State private var marketingSubscription = false
    @State private var documentationType: DocumentationType?

    @Environment(AuthenticationManager.self) private var authenticationManager

    private let keychainManager = KeychainManager.shared

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 8) {
                        Text(String(localized: "sign_in"))
                            .font(.title2)
                            .fontWeight(.semibold)

                        Text(String(localized: "enter_your_phone_number"))
                            .font(.body)
                    }
                    .padding(.top, 64)

                    VStack(spacing: 24) {
                        TextField("35999999888", text: $phoneNumber)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.phonePad)
                            .onChange(of: phoneNumber) { _, newValue in
                                isValid = isValidPhoneNumber(newValue)
                            }

                        Button(action: {
                            showConsentDialog = true
                        }) {
                            Text(String(localized: "sign_in"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(!isValid || signInDisabled)
                        .accessibilityHint(String(localized: "sign_in_accessibility_hint"))
                    }
                    .padding(.top, 16)
                    .padding(.horizontal, 16)

                    VStack(spacing: 16) {
                        Text(String(localized: "signin_process"))
                            .font(.body)
                            .multilineTextAlignment(.center)

                        VStack(spacing: 12) {
                            DocOutlinedButton(
                                title: String(localized: "number_verification"),
                                action: { documentationType = .numberVerification }
                            )
                            DocOutlinedButton(
                                title: String(localized: "sim_swap"),
                                action: { documentationType = .simSwap }
                            )
                            DocOutlinedButton(
                                title: String(localized: "device_swap"),
                                action: { documentationType = .deviceSwap }
                            )
                        }
                        .frame(maxWidth: 320)
                    }
                    .padding(.top, 24)
                    .padding(.horizontal, 16)

                    VStack(spacing: 16) {
                        Text(String(localized: "authorization_code_signin"))
                            .font(.body)
                            .multilineTextAlignment(.center)

                        VStack(spacing: 12) {
                            DocOutlinedButton(
                                title: String(localized: "authorization_code_flow"),
                                action: { documentationType = .authorizationCodeFlow }
                            )
                            DocOutlinedButton(
                                title: String(localized: "ciba_flow"),
                                action: { documentationType = .cibaFlow }
                            )
                        }
                        .frame(maxWidth: 320)
                    }
                    .padding(.top, 16)
                    .padding(.horizontal, 16)

                    Spacer(minLength: 24)

                    VStack(spacing: 12) {
                        Button(action: {
                            authenticationManager.showWelcome()
                        }) {
                            Text(String(localized: "welcome"))
                                .font(.body)
                                .underline()
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }

                        Button(action: { documentationType = .marketingSubscription }) {
                            Text(String(localized: "marketing_unsubscribe_link"))
                                .font(.footnote)
                                .underline()
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }
            }

            if isShowingProgressView {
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
        .sheet(isPresented: $showConsentDialog) {
            ConsentDialogView(
                marketingSubscription: $marketingSubscription,
                onAccept: {
                    showConsentDialog = false
                    performSignIn()
                },
                onCancel: {
                    showConsentDialog = false
                }
            )
            .presentationDetents([.medium])
        }
        .fullScreenCover(item: $documentationType) { type in
            DocumentationWebView(
                type: type,
                onDismiss: { documentationType = nil }
            )
        }
        .onAppear {
            if let savedPhoneNumber = keychainManager.getValue(forKey: .tempPhoneNumber) {
                phoneNumber = savedPhoneNumber
                isValid = isValidPhoneNumber(savedPhoneNumber)
            }
        }
    }

    private func performSignIn() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        Task {
            let sanitizedPhoneNumber = sanitizePhoneNumber(phoneNumber)
            let _ = keychainManager.saveOrUpdateValue(value: sanitizedPhoneNumber, forKey: .tempPhoneNumber)
            let formattedPhoneNumber = formatPhoneNumberForBackend(sanitizedPhoneNumber)
            progressViewTitle = String(localized: "processing_sign_in")
            isShowingProgressView = true
            signInDisabled = true
            noMobileConnection = false

            // R05: the client no longer probes Cognito for user existence. The server resolves
            // whether this phone number requires signup or signin during the authorization code
            // transaction, so a single signIn() call handles both the new-user (signup then
            // signin) and existing-user cases.
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)

            let result = await authenticationManager.signIn(
                phoneNumber: formattedPhoneNumber,
                subscription1: marketingSubscription
            )
            signInDisabled = false
            isShowingProgressView = false
            progressViewTitle = ""
            switch result {
            case .ok:
                TipsManager.shared.setNewSignIn()
                TipsManager.shared.incrementNewOperations()
                phoneNumber = ""
            case .error(let title, let description):
                alertTitle = title
                alertMessage = description
                isShowingAlert = true
            case .noMobileConnection(let title, let description):
                noMobileConnection = true
                alertTitle = title
                alertMessage = description
                isShowingAlert = true
            }
        }
    }

}

private struct DocOutlinedButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.regular)
    }
}

#Preview {
    SignInView()
        .environment(AuthenticationManager.shared)
}
