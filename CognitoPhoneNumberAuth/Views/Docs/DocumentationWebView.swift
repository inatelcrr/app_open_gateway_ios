//
//  DocumentationWebView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 09/07/26.
//

import SwiftUI
import WebKit

enum DocumentationType: Identifiable {
    case authorizationCodeFlow
    case cibaFlow
    case numberVerification
    case simSwap
    case deviceSwap
    case kycMatch
    case deviceConnectivityStatus
    case deviceLocationVerification
    case sms2FA
    case deviceRoamingStatus
    case mostFrequentLocation
    case telcoIndex
    case scamSignal
    case tenure
    case ageVerification
    case about
    case contact
    case accountDeletion
    case marketingSubscription

    var id: String { path }

    var path: String {
        switch self {
        case .authorizationCodeFlow: return "/pages/docs/authorization-code-flow"
        case .cibaFlow: return "/pages/docs/ciba-flow"
        case .numberVerification: return "/pages/docs/number-verification"
        case .simSwap: return "/pages/docs/sim-swap"
        case .deviceSwap: return "/pages/docs/device-swap"
        case .kycMatch: return "/pages/docs/know-your-customer-match"
        case .deviceConnectivityStatus: return "/pages/docs/device-connectivity-status"
        case .deviceLocationVerification: return "/pages/docs/device-location-verification"
        case .sms2FA: return "/pages/docs/sms-2fa"
        case .deviceRoamingStatus: return "/pages/docs/device-roaming-status"
        case .mostFrequentLocation: return "/pages/docs/most-frequent-location"
        case .telcoIndex: return "/pages/docs/telco-index"
        case .scamSignal: return "/pages/docs/scam-signal"
        case .tenure: return "/pages/docs/tenure"
        case .ageVerification: return "/pages/docs/age-verification"
        case .about: return "/pages/policies/about"
        case .contact: return "/pages/policies/contact"
        case .accountDeletion: return "/pages/policies/account-deletion/ios"
        case .marketingSubscription: return "/pages/demo/subscription"
        }
    }

    var url: String {
        let baseUrl = ConfigurationManager.shared.appConfig.amplifyAppBaseUrl
        return baseUrl + path
    }
}

struct DocumentationWebView: View {
    let type: DocumentationType
    let onDismiss: () -> Void

    @State private var isLoading = true

    private var url: String {
        type.url
    }

    var body: some View {
        NavigationStack {
            ZStack {
                WebView(
                    url: URL(string: url)!,
                    allowedBaseUrl: ConfigurationManager.shared.appConfig.amplifyAppBaseUrl,
                    isLoading: $isLoading
                )

                if isLoading {
                    ProgressView()
                        .scaleEffect(1.5)
                }
            }
            .navigationTitle(String(localized: "documentation"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(String(localized: "close"))
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button(action: {
                            if let url = URL(string: url) {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            Label(String(localized: "open_in_browser"), systemImage: "safari")
                        }

                        ShareLink(item: URL(string: url)!) {
                            Label(String(localized: "share"), systemImage: "square.and.arrow.up")
                        }

                        Button(action: onDismiss) {
                            Label(String(localized: "close"), systemImage: "xmark")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
}

private struct WebView: UIViewRepresentable {
    let url: URL
    let allowedBaseUrl: String
    @Binding var isLoading: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        var parent: WebView

        init(_ parent: WebView) {
            self.parent = parent
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }

            if url.absoluteString.starts(with: parent.allowedBaseUrl) {
                decisionHandler(.allow)
            } else {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
            }
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            parent.isLoading = true
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.isLoading = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            parent.isLoading = false
        }
    }
}

#Preview {
    DocumentationWebView(
        type: .numberVerification,
        onDismiss: {}
    )
}
