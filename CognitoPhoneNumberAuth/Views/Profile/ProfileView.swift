//
//  ProfileView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import SwiftUI


struct ProfileView: View {
    @State private var signOutDisabled = false
    @State private var deleteAccountDisabled = false
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""

    @State private var showDeleteAccountConfirmation = false
    @State private var showDeleteAccountResult = false
    @State private var deleteAccountSuccess = false
    @State private var deleteAccountResultTitle = ""
    @State private var deleteAccountResultMessage = ""

    @State private var documentationType: DocumentationType?

    @Environment(AuthenticationManager.self) private var authenticationManager

    var body: some View {
        ZStack {
            List {
                Section {
                    NavigationLink(destination: UserInfoView()) {
                        Text(String(localized: "user_info"))
                    }

                    NavigationLink(destination: UserRegistrationView()) {
                        Text(String(localized: "user_registration"))
                    }
                }

                Section {
                    Button(action: { documentationType = .about }) {
                        Text(String(localized: "about"))
                            .underline()
                    }

                    Button(action: { documentationType = .contact }) {
                        Text(String(localized: "contact"))
                            .underline()
                    }

                    Button(action: {
                        if let url = URL(string: AppInfo.privacyPolicyUrl) {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        Text(String(localized: "privacy_policy"))
                            .underline()
                    }

                    Button(action: { documentationType = .marketingSubscription }) {
                        Text(String(localized: "marketing_unsubscribe_link"))
                            .underline()
                    }
                }

                Section {
                    Button(action: { performSignOut() }) {
                        Text(String(localized: "sign_out"))
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(signOutDisabled)
                    .foregroundColor(.red)
                }

                Section {
                    Button(role: .destructive, action: { showDeleteAccountConfirmation = true }) {
                        Text(String(localized: "delete_this_account"))
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(deleteAccountDisabled)
                }
            }
            .navigationTitle(String(localized: "profile"))
            .navigationBarTitleDisplayMode(.inline)

            if isShowingProgressView {
                ProgressViewTitleSpinner(
                    progressViewTitle: progressViewTitle
                )
            }
        }
        .alert(
            String(localized: "delete_account_title"),
            isPresented: $showDeleteAccountConfirmation
        ) {
            Button(String(localized: "cancel"), role: .cancel) {}
            Button(String(localized: "delete_account_confirm"), role: .destructive) {
                performDeleteAccount()
            }
        } message: {
            Text(String(localized: "delete_account_description"))
        }
        .alert(
            deleteAccountResultTitle,
            isPresented: $showDeleteAccountResult
        ) {
            if deleteAccountSuccess {
                Button(String(localized: "go_to_welcome_page")) {
                    Task {
                        let _ = await authenticationManager.signOut()
                    }
                }
            } else {
                Button(String(localized: "ok")) {}
            }
        } message: {
            Text(deleteAccountResultMessage)
        }
        .fullScreenCover(item: $documentationType) { type in
            DocumentationWebView(
                type: type,
                onDismiss: { documentationType = nil }
            )
        }
    }

    private func performSignOut() {
        Task {
            signOutDisabled = true
            progressViewTitle = String(localized: "processing_sign_out")
            isShowingProgressView = true
            let _ = await authenticationManager.signOut()
            isShowingProgressView = false
            signOutDisabled = false
        }
    }

    private func performDeleteAccount() {
        Task {
            deleteAccountDisabled = true
            progressViewTitle = String(localized: "processing_sign_out")
            isShowingProgressView = true
            let result = await authenticationManager.deleteUser()
            isShowingProgressView = false
            deleteAccountDisabled = false

            switch result {
            case .completed:
                deleteAccountSuccess = true
                deleteAccountResultTitle = String(localized: "user_deleted")
                deleteAccountResultMessage = String(localized: "user_deleted_description")
                showDeleteAccountResult = true
            case .notAllowed:
                deleteAccountSuccess = false
                deleteAccountResultTitle = String(localized: "error")
                deleteAccountResultMessage = String(localized: "user_deletion_not_allowed")
                showDeleteAccountResult = true
            case .failed:
                deleteAccountSuccess = false
                deleteAccountResultTitle = String(localized: "error")
                deleteAccountResultMessage = String(localized: "user_deletion_failed")
                showDeleteAccountResult = true
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProfileView()
            .environment(AuthenticationManager.shared)
    }
}
