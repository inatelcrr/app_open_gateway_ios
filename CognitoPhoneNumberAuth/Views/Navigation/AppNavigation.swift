//
//  AppNavigation.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import SwiftUI

struct AppNavigation: View {
    @Environment(\.horizontalSizeClass) var sizeClass

    private var tipsManager = TipsManager.shared

    var body: some View {
        TabView {
            Tab(String(localized: "home"), systemImage: "house") {
                HomeView()
                    .tag("Home")
            }
            Tab(String(localized: "ride"), systemImage: "car.fill") {
                RideView()
                    .tag("Ride")
            }
            Tab(String(localized: "operations"), systemImage: "doc.text") {
                OperationsView()
                    .tag("Operations")
            }
            .badge(tipsManager.newOperations > 0 ? tipsManager.newOperations : 0)
            .accessibilityValue(tipsManager.newOperations > 0 ?
                "\(tipsManager.newOperations) \(String(localized: "new_operations"))" : "")
        }
        .tabViewStyle(.sidebarAdaptable)
        .tabViewSidebarBottomBar {
            NavigationLink(destination: ProfileView()) {
                Label(String(localized: "profile"), systemImage: "person.crop.circle")
            }
        }
    }
}

#Preview {
    AppNavigation()
        .environment(AuthenticationManager.shared)
}
