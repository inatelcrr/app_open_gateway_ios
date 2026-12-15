//
//  Shop.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import SwiftUI

struct ShopView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    Spacer()
                    Text("Shop")
                    Spacer()
                }
            }
            .padding()
            .navigationTitle("Shop")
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
    ShopView()
}
