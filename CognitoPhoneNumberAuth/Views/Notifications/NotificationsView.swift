//
//  NotificationsView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import SwiftUI

struct NotificationsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    Spacer()
                    Text("Notifications")
                    Spacer()
                }
            }
            .padding()
            .navigationTitle("Notifications")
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
    NotificationsView()
}
