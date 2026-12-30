# Aplicativo de exemplo de utilização do Open Gateway para iOS

🇺🇸 [Read in English](README.en.md)

Aplicativo para iOS de exemplo, que mostra como usar as APIs **Open Gateway** (CAMARA) a partir de um cliente móvel. Ele autentica o usuário pelo número de telefone, valida sua identidade com os registros da operadora, protege um fluxo simulado de carona compartilhada e lista todas as operações do Open Gateway disparadas pelo app. Para que ele funcione, é necessário o projeto de [backend](https://github.com/inatelcrr/app_open_gateway_backend), que deve ser hospedado na AWS.

· Desenvolvido pelo xGMobile - Centro de Competência EMBRAPII Inatel em Redes 5G e 6G.

📖 Deseja conhecer mais sobre Open Gateway? Conheça nossos **cursos de capacitação online**:
- [Capacitação em Open Gateway - Android](https://online.inatel.br/curso/capacitacao-em-open-gateway-android/)
- [Capacitação em Open Gateway - iOS](https://online.inatel.br/curso/capacitacao-em-open-gateway-ios/)

Conheça também o projeto para Android, que se encontra no seguinte repositório:
- [Aplicativo Android](https://github.com/inatelcrr/app_open_gateway_android-)

· Tags: Open Gateway, iOS, Swift, SwiftUI, Observable, SwiftData, Keychain, URLSession, AWS Cognito

## Funcionalidades

- **Cadastro e login por número de telefone.** Combina três APIs do Open Gateway: Number Verification, SIM Swap e Device Swap. O app inicia um Custom Auth Challenge no AWS Cognito. O acesso é completo, somente leitura (device swap detectado) ou negado (número não verificado ou SIM swap detectado).
- **Registro do usuário (KYC Match).** O usuário informa dados pessoais (nome, documento, e-mail, data de nascimento, endereço etc.). O backend compara com os registros da operadora e retorna o resultado por campo e uma pontuação. O resultado é salvo localmente com SwiftData.
- **Carona compartilhada com validações de segurança.** Uma corrida simulada passa por uma verificação em várias etapas: consulta do KYC Match do passageiro, Number Verification, SIM Swap e Device Swap, carrier lookup do motorista, SMS 2FA (envio e validação de código) e Scam Signal.
- **Tela de operações.** Lista as operações do Open Gateway (e seus logs) executadas em nome do usuário, com tela de detalhes.
- **Perfil.** Mostra dados do usuário e do cadastro. Também permite sair da conta.
- **Documentação embutida.** WebView apontando para a documentação do Open Gateway.
- **Verificações de integridade do dispositivo.** Detecção de jailbreak e verificação de bloqueio de tela.
- **Tratamento de rate limit.** Uma resposta `429` é tratada pelo `RateLimitManager`, que avisa o usuário.
- **Idiomas.** Inglês, Português do Brasil (`pt-BR`) e Espanhol (`es`), todos no `Localizable.xcstrings`.

## Requisições apenas por rede celular

Number Verification precisa trafegar pelos dados móveis da operadora, não pelo Wi-Fi. O `NetworkManager` usa o `NWPathMonitor` (framework Network) e só aceita a conexão quando ela está ativa, a rede celular está disponível e o Wi-Fi não. Caso contrário, o app orienta o usuário a desligar o Wi-Fi e oferece um atalho para os ajustes do sistema.

## Arquitetura

App SwiftUI de target único escrito em Swift 6, com managers `@Observable` injetados via `@Environment`.

| Camada | Local | Observações |
|---|---|---|
| UI | `CognitoPhoneNumberAuth/Views/` | SwiftUI. Pastas: `Launch`, `Welcome`, `Login`, `Home`, `Ride`, `Operations`, `Profile`, `Transactions`, `Shop`, `Notifications`, `Docs`, `Navigation`, `Utils`. Abas: Home, Ride, Operations. |
| Managers | `CognitoPhoneNumberAuth/Services/` | `AuthenticationManager`, `ConfigurationManager`, `KycMatchManager`, `RideSharingManager`, `OperationsManager`, `UserPhoneInfoManager`, `RateLimitManager`, `DeviceIntegrityManager`, `TipsManager`, `KeychainManager`, `NetworkManager`, `SecureURLSession`. |
| Persistência | `CognitoPhoneNumberAuth/Models/` | SwiftData com schemas versionados (`AppSchema`, `AppMigrationPlan`). Modelos: dados do telefone do usuário, KYC Match, operação e log de operação. O armazenamento usa `NSFileProtectionComplete`. |
| Segredos | `KeychainManager` | Tokens ficam no Keychain com `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`. |
| Rede | `SecureURLSession` | Wrapper de `URLSession` que rejeita CAs instaladas pelo usuário. |

Inicialização: `CognitoPhoneNumberAuthApp` cria o `ModelContainer` do SwiftData, carrega a configuração do ambiente pelo `ConfigurationManager` e executa a inicialização do app.

## Tecnologias

Swift 6 (strict concurrency), SwiftUI, SwiftData, framework Network, OSLog, AWS SDK for Swift (`AWSCognitoIdentityProvider`, 1.7.x) e JWTDecode 3.3, ambos via Swift Package Manager. As versões exatas estão em `CognitoPhoneNumberAuth.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.

- iOS deployment target 18.5
- Xcode 26

## Configurações de build

Cada ambiente tem uma configuração `Debug-<ENV>` e uma `Release-<ENV>`. O `OGW_ENV` define a flag de compilação `ENV_<ENV>`, o sufixo do bundle ID e o nome do arquivo de configuração.

| Ambiente | Scheme | Bundle ID | Arquivo de config |
|---|---|---|---|
| DEV | `DEV_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth.dev` | `config-dev.json` |
| QA | `QA_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth.qa` | `config-qa.json` |
| STAGING | `STAGING_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth.staging` | `config-staging.json` |
| PROD | `PROD_CognitoPhoneNumberAuth` | `br.inatel.CognitoPhoneNumberAuth` | `config-prod.json` |

## Primeiros passos

### Requisitos

- Um Mac com Xcode 26 (SDK do iOS 18.5)
- Um iPhone físico com chip de uma operadora compatível e dados móveis ativos (os fluxos do Open Gateway não funcionam no simulador nem via Wi-Fi)
- Acesso ao backend do seu ambiente
- Um time de desenvolvedor Apple configurado para assinatura

### Configuração do ambiente

O `ConfigurationManager` carrega `config-<env>.json` do bundle do app e encerra com erro fatal se o arquivo não existir ou for inválido. A pasta `Config/` está vazia no repositório. Crie um arquivo por ambiente, por exemplo `Config/config-dev.json`:

```json
{
  "awsRegion": "<regiao-aws>",
  "cognitoClientId": "<cognito-app-client-id>",
  "environmentName": "dev",
  "mobileBaseUrl": "https://<host-da-api-mobile>/",
  "authorizationCodeBaseUrl": "https://<host-da-api-authorization-code>/",
  "amplifyAppBaseUrl": "https://<host-do-amplify>/",
  "openGatewayConfig": [
    {
      "mobileCarrierName": "<operadora>",
      "openGatewayBaseUrl": "https://<host-do-open-gateway>/",
      "openGatewayClientId": "<client-id>"
    }
  ]
}
```

### Compilar e executar

1. Clone o repositório: `git clone <url-do-repositorio>`.
2. Crie `Config/config-<env>.json` conforme descrito acima e confirme que ele está incluído no target do app (Xcode > target > Build Phases > Copy Bundle Resources).
3. Abra `CognitoPhoneNumberAuth.xcodeproj` no Xcode. O Swift Package Manager resolve as dependências na primeira abertura (File > Packages > Resolve Package Versions, se não resolver).
4. Em Signing & Capabilities, selecione seu próprio time de desenvolvimento e, se necessário, altere o bundle ID.
5. Selecione o scheme do seu ambiente (por exemplo `DEV_CognitoPhoneNumberAuth`) e seu iPhone físico.
6. Execute (`⌘R`).

Pela linha de comando:

```bash
xcodebuild -project CognitoPhoneNumberAuth.xcodeproj \
  -scheme DEV_CognitoPhoneNumberAuth \
  -destination 'generic/platform=iOS' build
```

## Estrutura do projeto

```
.
├── CognitoPhoneNumberAuth/
│   ├── CognitoPhoneNumberAuthApp.swift   Ponto de entrada (container SwiftData, managers)
│   ├── Info.plist
│   ├── Models/                           Schemas e modelos SwiftData
│   ├── Services/                         Managers, camada de rede, Keychain
│   └── Views/                            Telas SwiftUI
├── CognitoPhoneNumberAuthTests/          Testes unitários
├── CognitoPhoneNumberAuthUITests/        Testes de UI
├── Config/                               Configuração por ambiente (não versionada)
├── Localizable.xcstrings                 Textos em en, pt-BR e es
└── CognitoPhoneNumberAuth.xctestplan
```

## Notas de segurança

- Os tokens ficam no Keychain, acessíveis apenas com o dispositivo desbloqueado e sem migração para outro aparelho.
- O armazenamento local do SwiftData usa `NSFileProtectionComplete`.
- O `SecureURLSession` rejeita CAs instaladas pelo usuário para mitigar MITM por proxies ou perfis MDM.
- O `DeviceIntegrityManager` verifica jailbreak (arquivos suspeitos, violação de sandbox, URL schemes, dylibs injetadas) e ausência de bloqueio de tela.
- Nunca versione os valores dos `config-*.json`.

## Testes

Os targets `CognitoPhoneNumberAuthTests` e `CognitoPhoneNumberAuthUITests` contêm apenas os testes-modelo do Xcode. Execute-os pelo Xcode (`⌘U`) com o test plan `CognitoPhoneNumberAuth`.
