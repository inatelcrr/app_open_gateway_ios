//
//  ProgressViewTitleSpinner.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 18/09/25.
//

import SwiftUI

struct ProgressViewTitleSpinner: View {
    let progressViewTitle: String

    var body: some View {
        ProgressView(progressViewTitle)
            .padding(.all, 15.0)
            .foregroundColor(.primary)
            .background(Color(.systemBackground))
            .cornerRadius(20.0)
            .shadow(radius: 5.0, x: 5, y: 5)
            .opacity(1)
    }
}

#Preview {
    ProgressViewTitleSpinner(progressViewTitle: "Sample title")
}
