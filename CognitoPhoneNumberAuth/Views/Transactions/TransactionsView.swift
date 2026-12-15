//
//  TransactionsView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import SwiftUI

struct TransactionsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    Spacer()
                    Text("Transactions")
                    Spacer()
                }
            }
            .padding()
            .navigationTitle("Transactions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    NavigationLink(destination: ProfileView()) {
                        Label("Profile", systemImage: "person")
                    }
                }
            }
        }
    }
}

#Preview {
    TransactionsView()
}
