# Sample application demonstrating the use of Open Gateway for iOS

🇧🇷 [Leia em português](README.md)

Sample iOS app showing how to use the **Open Gateway** (CAMARA) APIs from a mobile client. It authenticates the user by phone number, validates their identity with operator records, secures a simulated ride-sharing flow, and lists all Open Gateway operations triggered by the app. For it to work, you need the [backend](https://github.com/inatelcrr/app_open_gateway_backend) project, which must be hosted on AWS.

· Developed by xGMobile - EMBRAPII Inatel Competence Center in 5G and 6G Networks.

📖 Do you want to know more about Open Gateway? Discover our **online training courses**:
- [Training in Open Gateway - Android](https://online.inatel.br/curso/capacitacao-em-open-gateway-android/)
- [Training in Open Gateway - iOS](https://online.inatel.br/curso/capacitacao-em-open-gateway-ios/)

Also discover the project for Android, which can be found in the following repository:
- [Android App](https://github.com/inatelcrr/curso_open_gateway_android)

· Tags: Open Gateway, iOS, Swift, SwiftUI, Observable, SwiftData, Keychain, URLSession, AWS Cognito

## Features

- **Phone-number sign up and sign in.** Combines three Open Gateway APIs: Number Verification, SIM Swap and Device Swap. The app starts a Custom Auth Challenge on AWS Cognito. Access is full, read-only (device swap detected) or denied (number not verified or SIM swap detected).
- **User registration (KYC Match).** The user enters personal data (name, ID document, email, birthdate, address, etc.). The backend compares it with the operator's records and returns per-field match results and a score. The result is stored locally with SwiftData.
- **Ride sharing with security validations.** A simulated ride goes through a multi-step verification: passenger KYC Match lookup, Number Verification, SIM Swap and Device Swap, carrier lookup of the driver, SMS 2FA (send and validate code) and Scam Signal.
- **Operations screen.** Lists the Open Gateway operations (and their logs) executed on behalf of the user, with a detail view.
- **Profile.** Shows user info and registration data. Also allows sign out.
- **Embedded documentation.** WebView pointing to the Open Gateway docs.
- **Device integrity checks.** Jailbreak detection and screen lock verification.
- **Rate limit handling.** A `429` response is handled by `RateLimitManager`, which informs the user.
- **Localization.** English, Brazilian Portuguese (`pt-BR`) and Spanish (`es`), all in `Localizable.xcstrings`.

## Cellular-only network requests

Number Verification must run over the operator's mobile data, not Wi-Fi. `NetworkManager` uses `NWPathMonitor` (Network framework) and only accepts the connection when it is satisfied, cellular is available and Wi-Fi is not. Otherwise the app asks the user to disable Wi-Fi and offers a shortcut to the system settings.

## Architecture

Single-target SwiftUI app written in Swift 6, using `@Observable` managers injected through `@Environment`.

| Layer | Location | Notes |
|---|---|---|
| UI | `CognitoPhoneNumberAuth/Views/` | SwiftUI. Folders: `Launch`, `Welcome`, `Login`, `Home`, `Ride`, `Operations`, `Profile`, `Transactions`, `Shop`, `Notifications`, `Docs`, `Navigation`, `Utils`. Tabs: Home, Ride, Operations. |
| Managers | `CognitoPhoneNumberAuth/Services/` | `AuthenticationManager`, `ConfigurationManager`, `KycMatchManager`, `RideSharingManager`, `OperationsManager`, `UserPhoneInfoManager`, `RateLimitManager`, `DeviceIntegrityManager`, `TipsManager`, `KeychainManager`, `NetworkManager`, `SecureURLSession`. |
| Persistence | `CognitoPhoneNumberAuth/Models/` | SwiftData with versioned schemas (`AppSchema`, `AppMigrationPlan`). Models: user phone info, KYC match, operation, operation log. The store uses `NSFileProtectionComplete`. |
| Secrets | `KeychainManager` | Tokens are stored in the Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`. |
| Network | `SecureURLSession` | `URLSession` wrapper that rejects user-installed CAs. |

Startup: `CognitoPhoneNumberAuthApp` creates the SwiftData `ModelContainer`, loads the environment configuration through `ConfigurationManager` and runs the app initialization.

## Tech stack

Swift 6 (strict concurrency), SwiftUI, SwiftData, Network framework, OSLog, AWS SDK for Swift (`AWSCognitoIdentityProvider`, 1.7.x) and JWTDecode 3.3, both through Swift Package Manager. Exact versions are in `CognitoPhoneNumberAuth.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.

- iOS deployment target 18.5
- Xcode 26

## Build configurations

Each environment has a `Debug-<ENV>` and a `Release-<ENV>` configuration. `OGW_ENV` sets the compilation flag `ENV_<ENV>`, the bundle ID suffix and the config file name.

| Environment | Scheme | Bundle ID | Config file |
|---|---|---|---|
| DEV | `DEV_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth.dev` | `config-dev.json` |
| QA | `QA_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth.qa` | `config-qa.json` |
| STAGING | `STAGING_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth.staging` | `config-staging.json` |
| PROD | `PROD_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth` | `config-prod.json` |

## Getting started

### Requirements

- A Mac with Xcode 26 (iOS 18.5 SDK)
- A physical iPhone with a SIM card from a supported operator and mobile data enabled (the Open Gateway flows do not work on the simulator or over Wi-Fi)
- Access to the backend for your environment
- An Apple developer team configured for signing

### Environment configuration

`ConfigurationManager` loads `config-<env>.json` from the app bundle and stops with a fatal error if the file is missing or invalid. The `Config/` folder is empty in the repository. Create one file per environment, for example `Config/config-dev.json`:

```json
{
  "awsRegion": "<aws-region>",
  "cognitoClientId": "<cognito-app-client-id>",
  "environmentName": "dev",
  "mobileBaseUrl": "https://<mobile-api-host>/",
  "authorizationCodeBaseUrl": "https://<authorization-code-api-host>/",
  "amplifyAppBaseUrl": "https://<amplify-app-host>/",
  "openGatewayConfig": [
    {
      "mobileCarrierName": "<carrier>",
      "openGatewayBaseUrl": "https://<open-gateway-host>/",
      "openGatewayClientId": "<client-id>"
    }
  ]
}
```

### Build and run

1. Clone the repository: `git clone <repository-url>`.
2. Create `Config/config-<env>.json` as described above and make sure it is included in the app target (Xcode > target > Build Phases > Copy Bundle Resources).
3. Open `CognitoPhoneNumberAuth.xcodeproj` in Xcode. Swift Package Manager resolves the dependencies on first open (File > Packages > Resolve Package Versions if it does not).
4. In Signing & Capabilities, select your own development team and, if needed, change the bundle ID.
5. Select the scheme for your environment (for example `DEV_CognitoPhoneNumberAuth`) and your physical iPhone.
6. Run (`⌘R`).

From the command line:

```bash
xcodebuild -project CognitoPhoneNumberAuth.xcodeproj \
  -scheme DEV_CognitoPhoneNumberAuth \
  -destination 'generic/platform=iOS' build
```

## Project layout

```
.
├── CognitoPhoneNumberAuth/
│   ├── CognitoPhoneNumberAuthApp.swift   App entry point (SwiftData container, managers)
│   ├── Info.plist
│   ├── Models/                           SwiftData schemas and models
│   ├── Services/                         Managers, network layer, Keychain
│   └── Views/                            SwiftUI screens
├── CognitoPhoneNumberAuthTests/          Unit tests
├── CognitoPhoneNumberAuthUITests/        UI tests
├── Config/                               Per-environment config files (not committed)
├── Localizable.xcstrings                 en, pt-BR and es strings
└── CognitoPhoneNumberAuth.xctestplan
```

## Security notes

- Tokens are stored in the Keychain, accessible only when the device is unlocked and never migrated to another device.
- The local SwiftData store uses `NSFileProtectionComplete`.
- `SecureURLSession` rejects user-installed CAs to mitigate MITM through proxies or MDM profiles.
- `DeviceIntegrityManager` checks for jailbreak (suspicious files, sandbox violation, URL schemes, injected dylibs) and missing screen lock.
- Never commit the `config-*.json` values.

## Tests

The `CognitoPhoneNumberAuthTests` and `CognitoPhoneNumberAuthUITests` targets contain only the Xcode template tests so far. Run them from Xcode (`⌘U`) with the `CognitoPhoneNumberAuth` test plan.
