//
//  RideView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 09/07/26.
//

import SwiftUI

struct RideInfo: Identifiable, Hashable {
    let id: String
    let origin: String
    let destination: String
    let car: String
    let driver: String
}

enum RideNavDestination: Hashable {
    case operations
    case userRegistration
}

struct RideView: View {
    var body: some View {
        NavigationStack {
            RideContentView()
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        NavigationLink(destination: ProfileView()) {
                            Label(String(localized: "profile"), systemImage: "person")
                        }
                    }
                }
                .navigationDestination(for: RideInfo.self) { ride in
                    RideDetailView(ride: ride)
                }
                .navigationDestination(for: OperationInfo.self) { operation in
                    OperationDetailView(operation: operation)
                }
                .navigationDestination(for: RideNavDestination.self) { destination in
                    switch destination {
                    case .operations:
                        OperationsContentView()
                    case .userRegistration:
                        UserRegistrationView()
                    }
                }
        }
    }
}

/// Embeddable ride content without its own NavigationStack.
/// Use this when pushing from within an existing NavigationStack.
struct RideContentView: View {
    @State private var rides: [RideInfo] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage = errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if rides.isEmpty {
                Text(String(localized: "ride_no_rides_available"))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(rides) { ride in
                    NavigationLink(value: ride) {
                        RideCardView(ride: ride)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(String(localized: "ride"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .secondaryAction) {
                Button(action: { fetchRides() }) {
                    Label(String(localized: "refresh"), systemImage: "arrow.clockwise")
                }
            }
        }
        .onAppear {
            if rides.isEmpty {
                fetchRides()
            }
        }
    }

    private func fetchRides() {
        isLoading = true
        errorMessage = nil

        Task {
            guard let accessToken = await AuthenticationManager.shared.getAccessToken(),
                  let url = URL(string: "\(ConfigurationManager.shared.appConfig.mobileBaseUrl)genericdemo2")
            else {
                isLoading = false
                errorMessage = String(localized: "ride_fetch_failed")
                return
            }

            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 60

            do {
                let (data, response) = try await SecureURLSession.shared.data(for: request)

                if await RateLimitManager.shared.handleResponse(data: data, response: response) {
                    isLoading = false
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse,
                      httpResponse.statusCode == 200
                else {
                    isLoading = false
                    errorMessage = String(localized: "ride_fetch_failed")
                    return
                }

                let decoded = try JSONDecoder().decode([RideApiResponse].self, from: data)
                rides = decoded.map { RideInfo(id: $0.id, origin: $0.origin, destination: $0.destination, car: $0.car, driver: $0.driver) }
                isLoading = false
            } catch {
                isLoading = false
                errorMessage = String(localized: "ride_fetch_failed")
            }
        }
    }
}

private struct RideApiResponse: Codable {
    let id: String
    let origin: String
    let destination: String
    let car: String
    let driver: String
}

private struct RideCardView: View {
    let ride: RideInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(ride.car)
                    .font(.headline)
                    .fontWeight(.bold)
                Spacer()
            }

            Text("ID: \(ride.id)")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Divider()

            HStack(spacing: 8) {
                Image(systemName: "location.fill")
                    .font(.caption)
                    .foregroundStyle(.tint)
                Text(ride.origin)
                    .font(.body)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(String(localized: "ride_origin_label") + ": " + ride.origin)

            HStack(spacing: 8) {
                Image(systemName: "flag.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                Text(ride.destination)
                    .font(.body)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(String(localized: "ride_destination_label") + ": " + ride.destination)

            HStack(spacing: 8) {
                Image(systemName: "person.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(ride.driver)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(String(localized: "ride_driver_label") + ": " + ride.driver)
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    RideView()
        .environment(AuthenticationManager.shared)
}
