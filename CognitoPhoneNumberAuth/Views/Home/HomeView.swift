//
//  HomeView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 12/09/25.
//

import SwiftUI

enum HomeDestination: Hashable {
    case userInfo
    case userRegistration
    case ride
    case operations
    case profile
}

struct HomeView: View {
    @State private var documentationType: DocumentationType?
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 8) {
                        Text(String(localized: "home_title"))
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(.tint)
                            .multilineTextAlignment(.center)

                        Text(String(localized: "home_subtitle"))
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)
                    .padding(.horizontal, 16)

                    Text(String(localized: "home_features_header"))
                        .font(.headline)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 24)
                        .padding(.horizontal, 16)

                    VStack(spacing: 12) {
                        HomeFeatureCard(
                            icon: "iphone",
                            title: String(localized: "home_feature_signin_title"),
                            description: String(localized: "home_feature_signin_description"),
                            docLinks: [
                                (String(localized: "number_verification"), DocumentationType.numberVerification),
                                (String(localized: "sim_swap"), DocumentationType.simSwap),
                                (String(localized: "device_swap"), DocumentationType.deviceSwap),
                            ],
                            onDocClick: { type in documentationType = type }
                        )

                        HomeFeatureCard(
                            icon: "checkmark.shield",
                            title: String(localized: "home_feature_signin_status_title"),
                            description: String(localized: "home_feature_signin_status_description"),
                            docLinks: [
                                (String(localized: "number_verification"), DocumentationType.numberVerification),
                                (String(localized: "sim_swap"), DocumentationType.simSwap),
                                (String(localized: "device_swap"), DocumentationType.deviceSwap),
                            ],
                            onDocClick: { type in documentationType = type },
                            actionLabel: String(localized: "home_go_to_profile"),
                            actionDestination: .userInfo
                        )

                        HomeFeatureCard(
                            icon: "person.badge.shield.checkmark",
                            title: String(localized: "home_feature_registration_title"),
                            description: String(localized: "home_feature_registration_description"),
                            docLinks: [
                                (String(localized: "kyc_match"), DocumentationType.kycMatch),
                            ],
                            onDocClick: { type in documentationType = type },
                            actionLabel: String(localized: "home_go_to_registration"),
                            actionDestination: .userRegistration
                        )

                        HomeFeatureCard(
                            icon: "car.fill",
                            title: String(localized: "home_feature_ridesharing_title"),
                            description: String(localized: "home_feature_ridesharing_description"),
                            docLinks: [
                                (String(localized: "number_verification"), DocumentationType.numberVerification),
                                (String(localized: "sim_swap"), DocumentationType.simSwap),
                                (String(localized: "device_swap"), DocumentationType.deviceSwap),
                                (String(localized: "welcome_feature_sms_2fa"), DocumentationType.sms2FA),
                                (String(localized: "welcome_feature_scam_signal"), DocumentationType.scamSignal),
                            ],
                            onDocClick: { type in documentationType = type },
                            actionLabel: String(localized: "home_go_to_ride"),
                            actionDestination: .ride
                        )

                        HomeFeatureCard(
                            icon: "doc.text",
                            title: String(localized: "home_feature_operations_title"),
                            description: String(localized: "home_feature_operations_description"),
                            docLinks: [],
                            onDocClick: { _ in },
                            actionLabel: String(localized: "go_to_the_operations"),
                            actionDestination: .operations
                        )
                    }
                    .padding(.top, 12)
                    .padding(.horizontal, 16)

                    VStack(spacing: 12) {
                        Button(action: { documentationType = .about }) {
                            Text(String(localized: "about"))
                                .font(.footnote)
                                .underline()
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }

                        Button(action: { documentationType = .accountDeletion }) {
                            Text(String(localized: "welcome_account_deletion"))
                                .font(.footnote)
                                .underline()
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }

                        Button(action: { documentationType = .contact }) {
                            Text(String(localized: "contact"))
                                .font(.footnote)
                                .underline()
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }

                        Button(action: {
                            if let url = URL(string: AppInfo.privacyPolicyUrl) {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            Text(String(localized: "welcome_privacy_policy"))
                                .font(.footnote)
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
                    .padding(.top, 24)

                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 160, height: 160)
                        .accessibilityHidden(true)
                        .padding(.top, 16)
                        .padding(.bottom, 32)
                }
            }
            .navigationTitle(String(localized: "home"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button(action: { path.append(HomeDestination.profile) }) {
                        Label(String(localized: "profile"), systemImage: "person")
                    }
                }
            }
            .fullScreenCover(item: $documentationType) { type in
                DocumentationWebView(
                    type: type,
                    onDismiss: { documentationType = nil }
                )
            }
            .navigationDestination(for: HomeDestination.self) { destination in
                switch destination {
                case .userInfo:
                    UserInfoView()
                case .userRegistration:
                    UserRegistrationView()
                case .ride:
                    RideContentView()
                case .operations:
                    OperationsContentView()
                case .profile:
                    ProfileView()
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

private struct HomeFeatureCard: View {
    let icon: String
    let title: String
    let description: String
    let docLinks: [(String, DocumentationType)]
    let onDocClick: (DocumentationType) -> Void
    var actionLabel: String? = nil
    var actionDestination: HomeDestination? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if !docLinks.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(docLinks, id: \.0) { label, type in
                            Button(action: { onDocClick(type) }) {
                                Text(label)
                                    .font(.caption)
                                    .underline()
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                            }
                        }
                    }
                    .padding(.top, 4)
                }

                if let actionLabel = actionLabel {
                    if let destination = actionDestination {
                        NavigationLink(value: destination) {
                            Text(actionLabel)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .padding(.top, 8)
                    } else {
                        Button(action: {}) {
                            Text(actionLabel)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .padding(.top, 8)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            let position = result.positions[index]
            subview.place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (positions: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            totalWidth = max(totalWidth, x - spacing)
            totalHeight = y + rowHeight
        }

        return (positions, CGSize(width: totalWidth, height: totalHeight))
    }
}

#Preview {
    HomeView()
        .environment(AuthenticationManager.shared)
}
