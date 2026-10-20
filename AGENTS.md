# 🤖 AGENTS.md - Diretrizes do Repositório Impressione & Plano Flutter

> **Aviso para Agentes de IA:** Este documento serve como manual técnico, padrão arquitetural e guia de desenvolvimento para o repositório **Impressione**. Siga estas instruções estritamente ao inspecionar, refatorar ou expandir o código.

---

## 📌 1. Visão Geral do Projeto

- **Nome:** Impressione 1.0 LTS
- **Objetivo:** Servidor e cliente de impressão em rede local compatível com o ecossistema **LocalSend (Protocolo v2)**.
- **Estado Atual:** Implementado em **Python 3.10+** com interface gráfica em **PySide6 (Qt)** e servidor HTTP em **Flask**.
- **Estado Futuro Planejado:** Migração completa para **Flutter (Dart)** para obter performance nativa, menor pegada de memória e suporte unificado a Desktop (Windows, Linux, macOS) e Mobile (Android, iOS).

---

## 🛠️ 2. Arquitetura Atual (Python / PySide6)

O arquivo central [app.py](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/app.py) contém toda a lógica da aplicação, dividida em quatro pilares fundamentais:

### 2.1. Núcleo de Descoberta de Rede (Multicast UDP & Varredura)
- **Porta padrão:** `53317`
- **Endereço Multicast:** `224.0.0.167`
- **Listener:** Socket UDP com `IP_ADD_MEMBERSHIP`, ouvindo mensagens em formato JSON de outros nós LocalSend.
- **Heartbeat:** Thread que emite anúncios periódicos a cada 25 segundos para manter os nós vivos na lista.
- **Subnet Sweep:** Mecanismo de fallback que varre a sub-rede `/24` disparando requisições HTTP rápidas em paralelo (`ThreadPoolExecutor`) caso o multicast esteja bloqueado pelo roteador.

### 2.2. Servidor HTTP Flask (LocalSend Protocol v2)
- Roda em porta dinâmica (tentando `53317`, `53318`, `53319`, `53320`, `5050`).
- **Rotas principais:**
  - `GET /api/localsend/v2/info` e `GET /api/localsend/v1/info`: Metadados do dispositivo, impressoras disponíveis e flag `is_impressione: true`.
  - `POST /api/localsend/v2/register`: Registro manual de nós na rede.
  - `POST /api/localsend/v2/prepare-upload`: Handshake do LocalSend. Gera `sessionId` e tokens de arquivos individuais.
  - `POST /api/localsend/v2/upload`: Recebimento de binário por streaming ou multipart. Salva em `temp_print/` e dispara impressão física imediata se `AUTO_PRINT_ENABLED` for verdadeiro.
  - `POST /api/localsend/v2/cancel`: Cancelamento de sessão.
  - `POST /print` e `GET /printers`: Endpoints de retrocompatibilidade direta do Impressione.

### 2.3. Motor de Impressão Nativo
- **Windows:**
  - PDFs: Rasterização página por página a 300 DPI utilizando **PyMuPDF (`fitz`)**, desenhando o mapa de bits diretamente no Device Context (`win32ui.CreatePrinterDC`) da impressora selecionada via `win32print`.
  - Imagens: Carregamento via **Pillow**, rotação automática para otimizar orientação de folha (retrato/paisagem) e envio ao DC.
  - Fallback: ShellExecute com verbo `"print"` via `os.startfile`.
- **Linux e macOS:**
  - Utilização do comando nativo `lp` com argumento `-d <impressora>` e fallback para `lpr -P <impressora>`.

### 2.4. Interface Gráfica e Concorrência (PySide6)
- **Regra de Ouro:** **NUNCA execute chamadas de rede ou I/O de impressão na thread principal da interface.**
- Todas as operações pesadas utilizam `QThread` (`TransferWorker`, `PrinterFetchWorker`) comunicando-se com a UI estritamente através de `Signal` do Qt.

---

## 📐 3. Regras para Agentes ao Modificar Código Python

1. **Preservar a retrocompatibilidade:** Ao tocar nas rotas da API, certifique-se de que tanto o aplicativo oficial do LocalSend quanto os nós legados do Impressione continuem funcionando.
2. **Manter estilos consistentes:** A folha de estilo `MODERN_STYLESHEET` deve ser respeitada em novos diálogos e botões.
3. **Tratamento de exceções e logs:** Toda operação deve invocar `add_log(mensagem)` para auditoria na aba de logs e evitar falhas não tratadas que derrubem o servidor Flask.
4. **Limpeza de arquivos:** Sempre respeitar a flag `DELETE_AFTER_PRINT` ao processar itens em `temp_print/`.

---

## 🎯 4. Plano Estratégico de Migração para Flutter

A migração para **Flutter (Dart)** é o objetivo de evolução de longo prazo da aplicação. O próprio **LocalSend oficial** é construído em Flutter, tornando esta transição natural e altamente benéfica.

### 4.1. Vantagens da Migração
| Aspecto | Python / PySide6 (Atual) | Flutter / Dart (Alvo) |
| :--- | :--- | :--- |
| **Consumo de Memória** | ~120 - 180 MB | ~35 - 55 MB |
| **Inicialização** | Lenta (PyInstaller extrai arquivos em `%TEMP%`) | Instantânea (Código de máquina nativo AOT) |
| **Falso Positivo de Antivírus** | Comum com PyInstaller | Praticamente nulo com compilação nativa C++/Dart |
| **Distribuição Mobile** | Inviável | Direto para APK (Android) e IPA (iOS) |
| **Bandeja do Sistema (Tray)** | Requer libs adicionais | Suporte nativo com `tray_manager` e `window_manager` |

---

### 4.2. Arquitetura Alvo em Flutter

```text
impressione_flutter/
├── lib/
│   ├── main.dart                          # Inicialização do app, tema e injeção de dependências
│   ├── core/
│   │   ├── constants/network_constants.dart # Portas (53317), Multicast (224.0.0.167)
│   │   ├── security/tls_manager.dart        # Geração e parsing de certificados autoassinados
│   │   └── utils/logger_service.dart        # Stream de logs em memória para a UI
│   ├── features/
│   │   ├── discovery/
│   │   │   ├── data/multicast_listener.dart # RawDatagramSocket para ouvir pacotes UDP
│   │   │   ├── data/beacon_broadcaster.dart # Disparo periódico de anúncios UDP
│   │   │   └── domain/device_model.dart     # Entidade Device (IP, Porta, Alias, etc.)
│   │   ├── server/
│   │   │   ├── server_service.dart          # Shelf HTTP/HTTPS Server
│   │   │   └── routes/localsend_routes.dart # Handshake, /upload, /info, /register
│   │   ├── client/
│   │   │   └── client_transfer_service.dart # Upload multipart/stream com Dio/Http
│   │   ├── printing/
│   │   │   ├── printing_service.dart        # Interface abstrata de impressão
│   │   │   ├── windows_spooler.dart         # Implementação Win32 Spooler (package:win32 ou FFI)
│   │   │   └── cups_spooler.dart            # Implementação Linux/macOS via Process.run
│   │   └── ui/
│   │       ├── screens/home_screen.dart     # Abas principais (Envio, Servidor, Logs)
│   │       ├── widgets/device_card.dart     # Card visual de seleção de impressora/dispositivo
│   │       └── state/app_state.dart         # Gerenciamento de estado (Riverpod)
```

---

### 4.3. Pacotes Recomendados do Ecossistema Dart/Flutter

1. **Servidor HTTP e Rede:**
   - `shelf`: Servidor web modular e robusto em Dart puro.
   - `shelf_router`: Roteamento simplificado para endpoints REST.
   - `dio`: Cliente HTTP com suporte a progresso de upload em streams.
   - `dart:io` (`RawDatagramSocket`): Suporte de baixo nível a Multicast UDP e broadcast.
2. **Criptografia e TLS:**
   - `basic_utils` ou `pointycastle`: Geração de chaves RSA e certificados X.509 em memória.
   - `SecurityContext` nativo do `dart:io` para prover HTTPS no servidor `shelf`.
3. **Impressão e Manipulação de Documentos:**
   - `printing`: Pacote oficial e maduro para listagem de impressoras e despacho de PDFs no Windows, Linux, macOS, Android e iOS.
   - `pdf`: Criação e manipulação de documentos PDF em Dart puro.
   - `win32` (Opcional, para automações de baixo nível na fila do Spooler do Windows via FFI).
4. **Gerenciamento de Janela e Sistema:**
   - `window_manager`: Controle de tamanho mínimo, maximização e ocultação de janela.
   - `tray_manager`: Ícone na bandeja do sistema (system tray) para rodar silencioso em background.
   - `launch_at_startup`: Configuração automática de autostart no Windows, Linux e macOS.
5. **Gerenciamento de Estado:**
   - `flutter_riverpod`: Estado reativo, assíncrono e desacoplado.

---

### 4.4. Fases de Execução da Migração

#### 🔹 Fase 1: Scaffold do Projeto e Estrutura Básica
- Criar o projeto Flutter: `flutter create --org com.impressione --platforms=windows,linux,macos,android impressione_app`.
- Configurar dependências essenciais no `pubspec.yaml`.
- Desenhar a interface base com tema claro/escuro moderno em Material 3 / Fluent UI.

#### 🔹 Fase 2: Implementação do Protocolo LocalSend em Dart Puro
- Portar a lógica do `LocalSendDiscovery` para uma classe Dart assíncrona utilizando `RawDatagramSocket`.
- Criar o servidor `shelf` escutando em `53317` e implementar as rotas `/api/localsend/v2/info`, `/register`, `/prepare-upload` e `/upload`.
- Validar a interoperabilidade com um dispositivo executando o app oficial do LocalSend.

#### 🔹 Fase 3: Motor de Impressão Multiplataforma
- Integrar a listagem de impressoras com o plugin `printing` (`Printing.listPrinters()`).
- Implementar o despacho de impressão direto para a impressora padrão ou selecionada (`Printing.directPrintPdf()`).
- Validar suporte a imagens e conversão dinâmica de arquivos de texto.

#### 🔹 Fase 4: Integração Completa da Interface
- Aba de Envio: Seletor de arquivos (`file_picker`), dropdown de dispositivos descobertos e botão de disparo com barra de progresso.
- Aba de Configurações: Seleção de impressora física, switches para ativação de servidor e impressão automática.
- Aba de Logs: Painel com auto-scroll consumindo um `StreamProvider` de eventos do sistema.

#### 🔹 Fase 5: Recursos de Desktop e Background
- Implementar inicialização minimizada na bandeja do sistema (`tray_manager`).
- Integrar inicialização com o sistema via `launch_at_startup`.
- Testar compilação de instalador nativo com Inno Setup para Windows.

---

## 📌 5. Checklist para Agentes ao Executar Tarefas

- [ ] Verificar se as alterações não quebram o contrato do protocolo LocalSend v2.
- [ ] Confirmar que sockets de rede fecham corretamente no encerramento da aplicação.
- [ ] Garantir que caminhos de arquivos temporários (`temp_print/`) usem `os.path.abspath` ou equivalente cross-platform.
- [ ] Atualizar este arquivo e o [README.md](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/README.md) se novos endpoints ou dependências forem adicionados.
