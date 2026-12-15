//
//  RideDetailView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 09/07/26.
//

import SwiftUI

struct RideDetailView: View {
    let ride: RideInfo

    @State private var documentationType: DocumentationType?
    @State private var currentStep: RideVerificationStep = .idle
    @State private var driverPhoneNumber = ""
    @State private var smsCode = ""
    @State private var errorMessage: String?
    @State private var errorStatus: RideSharingErrorStatus = .none
    @State private var passengerVerifications: PassengerVerifications?
    @State private var driverVerifications: DriverVerifications?
    @State private var transactionId: String?
    @State private var nextStepTicket: String?

    private let rideSharingManager = RideSharingManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                RideInfoCard(ride: ride)
                SimulationInfoCard()
                OpenGatewayApisCard(onDocClick: { type in documentationType = type })

                switch currentStep {
                case .idle:
                    Button(action: { startVerification() }) {
                        Text(String(localized: "ride_start_verification"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                case .step1Running:
                    ProgressView()
                    Text(String(localized: "ride_verifying_passenger"))
                        .font(.body)
                        .multilineTextAlignment(.center)

                case .step2WaitingPhoneNumber:
                    if let verifications = passengerVerifications {
                        PassengerVerificationsCard(verifications: verifications)
                    }

                    DriverPhoneNumberInput(onSend: { phoneNumber in
                        driverPhoneNumber = phoneNumber
                        sendDriverSmsCode()
                    })

                case .step2Running:
                    if let verifications = passengerVerifications {
                        PassengerVerificationsCard(verifications: verifications)
                    }
                    Text(String(localized: "ride_driver_phone_label \(driverPhoneNumber)"))
                        .font(.body)
                        .foregroundStyle(.secondary)
                    ProgressView()
                    Text(String(localized: "ride_sending_sms_code"))
                        .font(.body)
                        .multilineTextAlignment(.center)

                case .step3WaitingSmsCode:
                    if let verifications = passengerVerifications {
                        PassengerVerificationsCard(verifications: verifications)
                    }
                    Text(String(localized: "ride_driver_phone_label \(driverPhoneNumber)"))
                        .font(.body)
                        .foregroundStyle(.secondary)
                    SmsCodeInput(onValidate: { code in
                        smsCode = code
                        validateDriverSmsCode()
                    })

                case .step3Running:
                    if let verifications = passengerVerifications {
                        PassengerVerificationsCard(verifications: verifications)
                    }
                    Text(String(localized: "ride_driver_phone_label \(driverPhoneNumber)"))
                        .font(.body)
                        .foregroundStyle(.secondary)
                    ProgressView()
                    Text(String(localized: "ride_validating_driver"))
                        .font(.body)
                        .multilineTextAlignment(.center)

                case .completed:
                    if let verifications = passengerVerifications {
                        PassengerVerificationsCard(verifications: verifications)
                    }
                    if !driverPhoneNumber.isEmpty {
                        Text(String(localized: "ride_driver_phone_label \(driverPhoneNumber)"))
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    if let driverV = driverVerifications {
                        DriverVerificationsCard(verifications: driverV)
                    }
                    Text(String(localized: "ride_verification_completed"))
                        .font(.title3)
                        .foregroundStyle(.tint)
                        .multilineTextAlignment(.center)

                    Button(action: { clearState() }) {
                        Text(String(localized: "ride_verify_again"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                case .failed:
                    if let verifications = passengerVerifications {
                        PassengerVerificationsCard(verifications: verifications)
                    }
                    if errorStatus != .none {
                        ErrorStatusCard(errorStatus: errorStatus)
                    }
                    if errorStatus == .passengerRegistrationNotFound || errorStatus == .passengerDocumentNotMatch || errorStatus == .passengerNameNotMatch {
                        NavigationLink(value: RideNavDestination.userRegistration) {
                            Label(String(localized: "ride_go_to_user_registration"), systemImage: "person.badge.shield.checkmark")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                    Button(action: { clearState() }) {
                        Text(String(localized: "ride_try_again"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }

                if currentStep != .idle {
                    NavigationLink(value: RideNavDestination.operations) {
                        Label(String(localized: "ride_view_operation_log"), systemImage: "doc.text")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .navigationTitle(String(localized: "ride_details"))
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $documentationType) { type in
            DocumentationWebView(
                type: type,
                onDismiss: { documentationType = nil }
            )
        }
    }

    private func clearState() {
        currentStep = .idle
        errorMessage = nil
        errorStatus = .none
        passengerVerifications = nil
        driverVerifications = nil
        driverPhoneNumber = ""
        smsCode = ""
        transactionId = nil
        nextStepTicket = nil
    }

    private func startVerification() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        currentStep = .step1Running
        Task {
            let result = await rideSharingManager.startRideVerification(rideId: ride.id)

            switch result {
            case .ok(let response, let returnedTransactionId):
                if response.errorStatus != .none {
                    passengerVerifications = response.passengerVerifications
                    errorStatus = response.errorStatus
                    currentStep = .failed
                    errorMessage = response.errorStatus.localizedDescription
                } else {
                    transactionId = returnedTransactionId
                    nextStepTicket = response.nextStepTicket
                    passengerVerifications = response.passengerVerifications
                    currentStep = .step2WaitingPhoneNumber
                }
            case .tooManyRequests:
                currentStep = .failed
                errorMessage = String(localized: "ride_too_many_requests")
            case .noMobileConnection(_, let description):
                currentStep = .failed
                errorMessage = description
            case .error(_, let description):
                currentStep = .failed
                errorMessage = description
            }
        }
    }

    private func sendDriverSmsCode() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        guard let currentStepTicket = nextStepTicket else {
            currentStep = .failed
            errorMessage = String(localized: "ride_verification_failed")
            return
        }

        currentStep = .step2Running
        Task {
            let result = await rideSharingManager.sendDriverSmsCode(
                rideId: ride.id,
                transactionId: transactionId ?? "",
                stepTicket: currentStepTicket,
                driverPhoneNumber: formatPhoneNumberForBackend(driverPhoneNumber)
            )

            switch result {
            case .ok(let response, _):
                if response.errorStatus != .none {
                    errorStatus = response.errorStatus
                    currentStep = .failed
                    errorMessage = response.errorStatus.localizedDescription
                } else {
                    nextStepTicket = response.nextStepTicket
                    currentStep = .step3WaitingSmsCode
                }
            case .tooManyRequests:
                currentStep = .failed
                errorMessage = String(localized: "ride_too_many_requests")
            case .noMobileConnection(_, let description):
                currentStep = .failed
                errorMessage = description
            case .error(_, let description):
                currentStep = .failed
                errorMessage = description
            }
        }
    }

    private func validateDriverSmsCode() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        guard let currentStepTicket = nextStepTicket else {
            currentStep = .failed
            errorMessage = String(localized: "ride_verification_failed")
            return
        }

        currentStep = .step3Running
        Task {
            let result = await rideSharingManager.validateDriverSmsCode(
                rideId: ride.id,
                transactionId: transactionId ?? "",
                stepTicket: currentStepTicket,
                smsCode: smsCode
            )

            switch result {
            case .ok(let response, _):
                if response.errorStatus != .none {
                    errorStatus = response.errorStatus
                    currentStep = .failed
                    errorMessage = response.errorStatus.localizedDescription
                } else {
                    driverVerifications = response.driverVerifications
                    currentStep = .completed
                }
            case .tooManyRequests:
                currentStep = .failed
                errorMessage = String(localized: "ride_too_many_requests")
            case .noMobileConnection(_, let description):
                currentStep = .failed
                errorMessage = description
            case .error(_, let description):
                currentStep = .failed
                errorMessage = description
            }
        }
    }
}

// MARK: - Verification Step Enum

enum RideVerificationStep {
    case idle
    case step1Running
    case step2WaitingPhoneNumber
    case step2Running
    case step3WaitingSmsCode
    case step3Running
    case completed
    case failed
}

// MARK: - Subviews

private struct RideInfoCard: View {
    let ride: RideInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "ride_details"))
                .font(.title2)
                .fontWeight(.bold)
            Divider()
            Text(String(localized: "ride_car \(ride.car)"))
                .font(.body)
            Text(String(localized: "ride_driver_name \(ride.driver)"))
                .font(.body)
            Text(String(localized: "ride_origin \(ride.origin)"))
                .font(.body)
            Text(String(localized: "ride_destination \(ride.destination)"))
                .font(.body)
            Text("ID: \(ride.id)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct SimulationInfoCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "ride_simulation_title"))
                .font(.headline)
                .fontWeight(.bold)
            Text(String(localized: "ride_simulation_description"))
                .font(.caption)
            Text(String(localized: "ride_simulation_driver_phone_info"))
                .font(.caption)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemOrange).opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct OpenGatewayApisCard: View {
    let onDocClick: (DocumentationType) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "ride_apis_used_title"))
                .font(.headline)
            Text(String(localized: "ride_apis_used_description"))
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                DocButton(title: String(localized: "number_verification"), action: { onDocClick(.numberVerification) })
                DocButton(title: String(localized: "sim_swap"), action: { onDocClick(.simSwap) })
                DocButton(title: String(localized: "device_swap"), action: { onDocClick(.deviceSwap) })
                DocButton(title: String(localized: "welcome_feature_sms_2fa"), action: { onDocClick(.sms2FA) })
                DocButton(title: String(localized: "welcome_feature_scam_signal"), action: { onDocClick(.scamSignal) })
                DocButton(title: String(localized: "authorization_code_flow"), action: { onDocClick(.authorizationCodeFlow) })
                DocButton(title: String(localized: "ciba_flow"), action: { onDocClick(.cibaFlow) })
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct DocButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.regular)
    }
}

private struct DriverPhoneNumberInput: View {
    let onSend: (String) -> Void
    @State private var phoneNumber = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "ride_driver_phone_title"))
                .font(.headline)
            Text(String(localized: "ride_driver_phone_description"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(String(localized: "ride_driver_phone_warning"))
                .font(.caption)
                .foregroundStyle(.red)
            TextField(String(localized: "ride_driver_phone_hint"), text: $phoneNumber)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.phonePad)
            Button(action: { onSend(phoneNumber) }) {
                Text(String(localized: "ride_send_sms_code"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(phoneNumber.isEmpty)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct SmsCodeInput: View {
    let onValidate: (String) -> Void
    @State private var code = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "ride_sms_code_title"))
                .font(.headline)
            Text(String(localized: "ride_sms_code_description"))
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(String(localized: "ride_sms_code_hint"), text: $code)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
            Button(action: { onValidate(code) }) {
                Text(String(localized: "ride_validate_code"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(code.isEmpty)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct PassengerVerificationsCard: View {
    let verifications: PassengerVerifications

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "ride_passenger_verifications"))
                .font(.headline)
            if let v = verifications.phoneNumberVerified {
                Text(String(localized: "ride_phone_verified \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let v = verifications.simSwapValid {
                Text(String(localized: "ride_sim_swap_valid \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let v = verifications.deviceSwapValid {
                Text(String(localized: "ride_device_swap_valid \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let v = verifications.userRegistrationValid {
                Text(String(localized: "ride_registration_valid \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let approved = verifications.approved {
                Text(String(localized: "ride_passenger_approved \(approved ? String(localized: "yes") : String(localized: "no"))"))
                    .fontWeight(.bold)
                    .foregroundStyle(approved ? .green : .red)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct DriverVerificationsCard: View {
    let verifications: DriverVerifications

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "ride_driver_verifications"))
                .font(.headline)
            if let v = verifications.simSwaped {
                Text(String(localized: "ride_driver_sim_swapped \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let v = verifications.deviceSwaped {
                Text(String(localized: "ride_driver_device_swapped \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let v = verifications.callInProgress {
                Text(String(localized: "ride_driver_call_in_progress \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let v = verifications.inboundCall {
                Text(String(localized: "ride_driver_inbound_call \(v ? String(localized: "yes") : String(localized: "no"))"))
            }
            if let duration = verifications.callDuration {
                Text(String(localized: "ride_driver_call_duration \(formatDuration(duration))"))
            }
            if let startTime = verifications.callStartTime {
                Text(String(localized: "ride_driver_call_start_time \(formatTimestamp(startTime))"))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, secs)
    }

    private func formatTimestamp(_ milliseconds: Int) -> String {
        let date = Date(timeIntervalSince1970: Double(milliseconds) / 1000)
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .medium
        formatter.timeZone = .current
        return formatter.string(from: date)
    }
}

private struct ErrorStatusCard: View {
    let errorStatus: RideSharingErrorStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "ride_error_status"))
                .font(.headline)
                .foregroundStyle(.red)
            Text(errorStatus.localizedDescription)
                .font(.body)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    NavigationStack {
        RideDetailView(ride: RideInfo(
            id: "123",
            origin: "São Paulo",
            destination: "Campinas",
            car: "Honda Civic 2023",
            driver: "João Silva"
        ))
    }
}
