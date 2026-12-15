//
//  NetworkManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 17/09/25.
//

import Network

final class NetworkManager {
    static let shared = NetworkManager()

    private init() {
    }

    func initialize(){}
    
    func isConnectedOnlyToCellular() async -> Bool {
        await withCheckedContinuation { continuation in
            let monitor = NWPathMonitor()
            let queue = DispatchQueue(label: "NetworkMonitorQueue")

            monitor.pathUpdateHandler = { path in
                monitor.cancel()
                let isCellularAvailable = path.availableInterfaces.contains { $0.type == .cellular }
                let isWiFiAvailable = path.availableInterfaces.contains { $0.type == .wifi }

                let isConnected = path.status == .satisfied
                // Only cellular, not wifi, and connected
                let result = isConnected && isCellularAvailable && !isWiFiAvailable
                continuation.resume(returning: result)
            }

            monitor.start(queue: queue)
        }
    }
}
