//
//  SignUpView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 16/09/25.
//

import SwiftUI

struct SignUpView: View {
    @State private var phoneNumber = ""
    @State private var isValid = false

    @State private var isShowingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""

    @State private var signUpDisabled = false
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""

    @State private var userSignedUp = false
    @State private var noMobileConnection = false

    @Environment(AuthenticationManager.self) private var authenticationManager

    var body: some View {
        VStack {
            VStack(spacing: 20) {
                Text("Sign Up")
                    .font(.title)

                TextField("35999999888", text: $phoneNumber)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.phonePad)
                    .onChange(of: phoneNumber) { _, newValue in
                        isValid = isValidPhoneNumber(newValue)
                    }

                Button("Sign Up") {
                    Task {
                        let sanitizedPhoneNumber = sanitizePhoneNumber(phoneNumber)
                        let formattedPhoneNumber = formatPhoneNumberForBackend(sanitizedPhoneNumber)
                        progressViewTitle = "Processing your sign up..."
                        isShowingProgressView = true
                        signUpDisabled = true
                        let result = await authenticationManager.signUp(
                            phoneNumber: formattedPhoneNumber
                        )
                        signUpDisabled = false
                        isShowingProgressView = false
                        progressViewTitle = ""
                        userSignedUp = false
                        switch result {
                        case .error(let title, let description):
                            alertTitle = title
                            alertMessage = description
                            isShowingAlert = true
                        case .ok:
                            phoneNumber = ""
                            userSignedUp = true
                            alertTitle = "Sign up completed"
                            alertMessage = "Proceed to sign in page"
                            isShowingAlert = true
                        case .noMobileConnection(let title, let description):
                            noMobileConnection = true
                            alertTitle = title
                            alertMessage = description
                            isShowingAlert = true
                        case _:
                            alertTitle = "Error"
                            alertMessage = "Unknown error occurred."
                            isShowingAlert = true
                            return
                        }
                    }
                }
                .disabled(!isValid || signUpDisabled)
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity)
            .alert(isPresented: $isShowingAlert) {
                if noMobileConnection {
                    return Alert(
                        title: Text(alertTitle),
                        message: Text(buildOpenSettingsMessage(alertMessage: alertMessage)),
                        primaryButton: .default(Text("Go to Settings")) {
                            openAppSettings()
                        },
                        secondaryButton: .cancel()
                    )
                } else {
                    return Alert(
                        title: Text(alertTitle),
                        message: Text(alertMessage),
                        dismissButton: .default(Text("OK")) {
                            if userSignedUp {
                                authenticationManager.showSignIn()
                                userSignedUp = false
                            }
                        }
                    )
                }
            }
            .padding()

            Spacer()

            VStack(spacing: 0) {
                Text("Already have an account?")
                Button(action: {
                    authenticationManager.showSignIn()
                }) {
                    Text("Sign In.")
                        .bold()
                        .foregroundColor(.black)
                }
                .padding()
            }
        }
        .overlay {
            if isShowingProgressView {
                ProgressViewTitleSpinner(
                    progressViewTitle: progressViewTitle
                )
            }
        }
    }

    func openAppSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

#Preview {
    SignUpView()
        .environment(AuthenticationManager.shared)
}
