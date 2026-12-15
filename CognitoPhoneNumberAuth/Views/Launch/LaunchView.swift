//
//  LaunchView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 16/09/25.
//

import SwiftUI

struct LaunchView: View {
    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 160, height: 160)
                .clipShape(RoundedRectangle(cornerRadius: 32))

            Text(String(localized: "app_name"))
                .font(.title2)
                .fontWeight(.semibold)

            Spacer()

            ProgressView()
                .padding(.bottom, 8)

            Text("v\(AppInfo.version)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 32)
    }
}

#Preview {
    LaunchView()
}
