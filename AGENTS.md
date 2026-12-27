# 🤖 AGENTS.md - Diretrizes do Repositório Impressione (Flutter)

> **Aviso para Agentes de IA:** Este documento serve como manual técnico, padrão arquitetural e guia de desenvolvimento para o repositório **Impressione**. Siga estas instruções estritamente ao inspecionar, refatorar ou expandir o código.

---

## 📌 1. Visão Geral do Projeto

- **Nome:** Impressione 1.5
- **Licença:** Apache License, Version 2.0 ([`LICENSE`](LICENSE) e [`NOTICE`](NOTICE) na raiz, com atribuição ao LocalSend).
- **Objetivo:** Servidor e cliente de impressão em rede local compatível com o ecossistema **LocalSend (Protocolo v2)**.
- **Arquitetura Atual:** Aplicação nativa multiplataforma em **Flutter (Dart)** localizada em [`impressione/`](impressione/), suportada por scripts de automação em [`scripts/`](scripts/) e compilação na raiz do repositório.
- **Alvos Suportados:** Desktop (Windows, Linux, macOS) e Mobile (Android).

*(Nota: O código legado em Python/PySide6/Flask foi removido, mantendo-se na raiz apenas os scripts de preparação de ambiente, execução e compilação para o projeto Flutter.)*

---

## 🛠️ 2. Arquitetura do Aplicativo (`impressione/`)

```text
impressione/
├── pubspec.yaml
├── l10n.yaml
├── analysis_options.yaml
├── assets/
│   └── privacy/                              # Políticas em português e inglês
└── lib/
    ├── main.dart
    ├── l10n/
    │   ├── app_en.arb / app_pt.arb              # Traduções mantidas em ARB
    │   └── generated/                            # AppLocalizations gerado pelo Flutter
    ├── core/
    │   ├── constants/network_constants.dart # Porta (53317), Multicast (224.0.0.167) e constantes
    │   ├── theme/app_theme.dart               # Design System escuro/claro estilo Compose Samples
    │   └── utils/logger_service.dart          # Stream/histórico de logs em memória para a UI
    ├── data/
    │   └── models/
    │       ├── device_model.dart              # Entidade Device (IP, porta, alias, impressoras)
    │       ├── received_file.dart             # Metadados de arquivos recebidos na sessão
    │       └── transfer_session.dart          # Sessão e tokens de handshake /prepare-upload
    ├── services/
    │   ├── discovery_service.dart             # RawDatagramSocket Multicast UDP + varredura /24
    │   ├── server_service.dart                # Servidor HTTP LocalSend v2 + endpoints Impressione
    │   ├── client_transfer_service.dart       # Upload de arquivos com fallback e consulta de impressoras
    │   ├── print_service.dart                 # Despacho de impressão multiplataforma (package:printing)
    │   └── settings_service.dart              # Persistência local das configurações em JSON
    └── ui/
        ├── view_models/app_view_model.dart    # Estado reativo MVVM (ChangeNotifier)
        ├── widgets/
        │   ├── compose_card.dart
        │   ├── device_card.dart
        │   └── status_chip.dart
        └── views/
            ├── home_screen.dart               # Layout adaptativo (NavigationRail / NavigationBar)
            ├── send_tab_view.dart             # Envio de arquivos e seleção de impressora remota
            ├── receive_tab_view.dart          # Histórico e ação sobre arquivos recebidos
            ├── settings_tab_view.dart         # Controle do servidor, impressora local e automações
            ├── privacy_policy_page.dart       # Política de privacidade localizada
            └── devices_logs_tab_view.dart     # Dispositivos descobertos e logs ao vivo
```

### 2.1. Núcleo de Descoberta de Rede (Multicast UDP & Varredura)
- **Porta padrão:** `53317`
- **Endereço Multicast:** `224.0.0.167`
- **Implementação:** [`discovery_service.dart`](impressione/lib/services/discovery_service.dart) usa `RawDatagramSocket` para ouvir anúncios JSON de nós LocalSend, emite anúncios periódicos e realiza varredura da sub-rede `/24` como fallback.

### 2.2. Servidor HTTP (LocalSend Protocol v2)
- Implementado em [`server_service.dart`](impressione/lib/services/server_service.dart) com `HttpServer` (`dart:io`), tentando portas disponíveis a partir da `53317`.
- **Rotas principais:**
  - `GET /api/localsend/v2/info` e `GET /api/localsend/v1/info`: Metadados do dispositivo, impressoras disponíveis e flag `is_impressione: true`.
  - `POST /api/localsend/v2/register`: Registro de nós na rede.
  - `POST /api/localsend/v2/prepare-upload`: Handshake do LocalSend, gerando `sessionId` e tokens por arquivo.
  - `POST /api/localsend/v2/upload`: Recebimento de arquivos em diretório temporário, registro na aba de recebidos e impressão automática se habilitada.
  - `POST /api/localsend/v2/cancel`: Cancelamento de sessão.
  - `POST /print` e `GET /printers`: Endpoints diretos do Impressione para retrocompatibilidade com clientes da rede.

### 2.3. Motor de Impressão Multiplataforma
- Implementado em [`print_service.dart`](impressione/lib/services/print_service.dart) utilizando `package:printing` e `package:pdf` para listagem de impressoras e impressão direta de PDFs, imagens e textos.

### 2.4. Localização
- A interface usa `flutter_localizations` e arquivos ARB em `impressione/lib/l10n/`.
- O idioma segue o locale do sistema (português e inglês); para locales não suportados, o padrão é português. As classes Dart são geradas por `flutter gen-l10n`.

### 2.5. Privacidade e apoio
- As políticas em `PRIVACY_POLICY.md` e `PRIVACY_POLICY_EN.md` devem permanecer sincronizadas com as cópias incluídas em `impressione/assets/privacy/`.
- O app troca arquivos por HTTP na rede local, sem TLS; não adicionar analytics ou coleta remota sem atualizar a política e a declaração de Segurança dos dados da Play.
- No Android, `in_app_purchase` usa o produto não consumível `gold_icon_support`; o Play Console precisa cadastrar o item por R$ 5,00. O launcher troca entre aliases Android e os ícones gerados por `tool/generate_icons.py`.

---

## 🔧 3. Scripts de Ambiente, Execução e Compilação (Raiz)

- [`bootstrap.py`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/bootstrap.py): Detecta/instala o Flutter SDK (`.local-tools/flutter` ou global), verifica toolchains nativos (`doctor`), gera runners ausentes e executa `flutter pub get` / `flutter run`.
- [`dev-setup.py`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/dev-setup.py): Prepara e diagnostica o ambiente de desenvolvimento Flutter.
- [`build.py`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/build.py): Script de compilação Flutter (`windows`, `linux`, `macos`, `apk`, `appbundle`).
- [`install-flutter.bat`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/install-flutter.bat) / [`install-flutter.ps1`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/install-flutter.ps1): Instalação automatizada do Flutter SDK no Windows.
- [`run-windows.bat`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/run-windows.bat) / [`run-windows.py`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/run-windows.py): Launcher rápido para Windows.
- [`run-linux.sh`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/run-linux.sh) / [`run-linux.py`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/run-linux.py): Launcher rápido para Linux.
- [`impressione/tool/generate_icons.py`](impressione/tool/generate_icons.py): Regenera os ícones multiplataforma (Android, Windows, Linux, macOS, iOS e Web) a partir de [`app_icon.svg`](impressione/assets/icons/app_icon.svg).
- [`.github/workflows/build.yml`](.github/workflows/build.yml): Testes e geração dos artefatos APK, AAB, DEB, DMG e instalador EXE via GitHub Actions.
- [`tests/test_build_artifacts.py`](tests/test_build_artifacts.py) e [`tests/linux_deb_smoke_test.py`](tests/linux_deb_smoke_test.py): Smoke tests dos pacotes gerados, incluindo inicialização do DEB sob Xvfb.

---

## 📌 4. Checklist para Agentes ao Executar Tarefas

- [ ] Verificar se alterações no servidor ou cliente mantêm compatibilidade com o contrato do protocolo **LocalSend v2**.
- [ ] Confirmar que sockets de rede (`RawDatagramSocket`, `HttpServer`) fecham corretamente no encerramento/dispose.
- [ ] Não bloquear a thread de UI do Flutter com operações síncronas pesadas de I/O ou rede.
- [ ] Executar `flutter analyze` (e testes aplicáveis em `impressione/`) após alterações no código Dart.
- [ ] Atualizar este arquivo, [README.md](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/README.md) e [estrutura.txt](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/estrutura.txt) se novos endpoints, scripts ou arquivos forem adicionados.
