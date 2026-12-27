# 📱 Impressione

Versão multiplataforma nativa do **Impressione**, compatível com o ecossistema **LocalSend (Protocolo v2)** e projetada com estética moderna inspirada nas amostras do **Jetpack Compose Samples** (Jetsnack, Reply e Owl).

---

## 🚀 Como Executar

### Pré-requisitos
- Flutter SDK (versão 3.19.0 ou superior)
  - *Dica:* Você pode instalar o Flutter SDK automaticamente executando [`install-flutter.bat`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/install-flutter.bat) ou `python bootstrap.py install-flutter` na raiz do projeto.
- Suporte para a plataforma desejada habilitado (`flutter config --enable-windows-desktop`, etc.)

### 1. Obter Dependências
```bash
flutter pub get
```

### 2. Executar em Modo de Desenvolvimento
```bash
# No Windows Desktop
flutter run -d windows

# No Linux Desktop
flutter run -d linux

# No macOS Desktop
flutter run -d macos

# No Android (Emulador ou Dispositivo Físico conectado via USB)
flutter run -d android
```

### 3. Compilar Executável de Produção
```bash
# Windows (Gera executável nativo em build/windows/x64/runner/Release)
flutter build windows

# Android (Gera APK em build/app/outputs/flutter-apk/app-release.apk)
flutter build apk
```

---

## 🏛️ Estrutura de Arquivos

```text
impressione/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── constants/network_constants.dart
│   │   ├── theme/app_theme.dart               # Design System inspirado em Compose Samples
│   │   └── utils/logger_service.dart
│   ├── data/
│   │   └── models/
│   │       ├── device_model.dart             # Modelo de nós LocalSend com pattern matching
│   │       ├── received_file.dart            # Metadados de arquivos recebidos
│   │       └── transfer_session.dart         # Handshake /prepare-upload e tokens
│   ├── services/
│   │   ├── discovery_service.dart            # Multicast UDP 224.0.0.167:53317 e varredura /24
│   │   ├── server_service.dart               # Servidor HTTP LocalSend v2 + rotas Impressione
│   │   ├── client_transfer_service.dart      # Upload streaming com fallback
│   │   ├── print_service.dart                # Despacho de impressão física multiplataforma
│   │   └── settings_service.dart             # Persistência local de preferências (JSON)
│   └── ui/
│       ├── view_models/app_view_model.dart    # Estado reativo MVVM (ChangeNotifier)
│       ├── widgets/
│       │   ├── compose_card.dart              # Card com cantos suaves e bordas tonais
│       │   ├── device_card.dart               # Card de dispositivo descoberto com badges
│       │   └── status_chip.dart               # Pill chip de status com dot animado
│       └── views/
│           ├── home_screen.dart               # Layout adaptativo (Desktop Rail vs Mobile Bar)
│           ├── receive_tab_view.dart          # Fila e ações de arquivos recebidos
│           ├── send_tab_view.dart             # Radar de dispositivos, seleção e disparo
│           ├── settings_tab_view.dart         # Controle do servidor e impressora local
│           └── devices_logs_tab_view.dart     # Terminal de auditoria ao vivo
└── pubspec.yaml
```

---

## 📄 Licença e Créditos

Este aplicativo integra o repositório **Impressione 2.0** e é distribuído sob a **[Apache License, Version 2.0](../LICENSE)**. Veja [NOTICE](../NOTICE) para a atribuição da camada de rede e descoberta ao projeto [LocalSend](https://github.com/localsend/localsend) (Apache 2.0), adaptada para impressão em rede local.

Na interface do aplicativo, acesse **Configurações → Sobre e Licenças** para abrir a tela nativa de licenças do Flutter (`LicensePage`) com o aviso do Impressione, a atribuição ao LocalSend e as licenças de todas as dependências de pacotes.

## 🔐 Privacidade e apoio no Android

A política em português e inglês é exibida em **Configurações → Sobre e Licenças → Política de Privacidade**. As fontes publicáveis são [`PRIVACY_POLICY.md`](../PRIVACY_POLICY.md) e [`PRIVACY_POLICY_EN.md`](../PRIVACY_POLICY_EN.md), disponíveis publicamente para cadastro na ficha do app: [português](https://github.com/Geovane-Random/Impressione/blob/main/PRIVACY_POLICY.md) e [inglês](https://github.com/Geovane-Random/Impressione/blob/main/PRIVACY_POLICY_EN.md).

No Android, a compra única do ícone dourado usa Google Play Billing. Crie no Play Console o produto não consumível `gold_icon_support` por R$ 5,00 e teste a compra em uma faixa interna antes do lançamento. O app exibe o preço localizado retornado pela loja.
