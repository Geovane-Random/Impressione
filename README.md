# 🖨️ Impressione 1.0 LTS

> **Servidor e Cliente de Impressão em Rede Local baseado no Protocolo LocalSend**  
> *Transforme qualquer impressora USB ou de sistema em uma impressora de rede moderna, segura e com descoberta automática instantânea.*

---

## 📖 Visão Geral

O **Impressione** é uma solução unificada (Cliente + Servidor) para compartilhamento e envio de impressões em redes locais sem a necessidade de drivers de rede complicados, compartilhamentos SMB instáveis ou configurações manuais de IP.

Ele adota nativamente o **Protocolo LocalSend v2**, permitindo que:
1. **Qualquer smartphone ou tablet** (usando o app oficial do LocalSend no Android ou iOS) encontre o computador com o Impressione aberto e envie arquivos PDF, imagens ou notas para impressão direta.
2. **Qualquer computador na rede** (Windows, Linux ou macOS) com o Impressione instalado envie impressões remotas para outra estação de trabalho onde a impressora física esteja conectada via USB.

---

## ✨ Principais Funcionalidades

- **📡 Descoberta Instantânea (Zero-Config):**
  - Descoberta automática via **Multicast UDP** (`224.0.0.167:53317`) compatível com o ecossistema LocalSend.
  - Modo alternativo de **Varredura Ativa de Sub-rede (/24)** caso o roteador/switch possua isolamento de multicast (IGMP snooping desativado).
- **🔒 TLS / HTTPS Autoassinado:**
  - Gera credenciais criptográficas em memória (RSA-2048 com hash SHA-256) compatíveis com as exigências de segurança do protocolo LocalSend v2.
  - Fallback automático para HTTP transparente quando necessário.
- **🖨️ Impressão Física Nativa:**
  - **Windows:** Renderização rasterizada de alta definição via **PyMuPDF (fitz)** a 300 DPI direto no Device Context da impressora (`win32ui` / `win32print`), impressão de imagens com rotação inteligente via **Pillow**, e fallback para ShellExecute (`os.startfile(..., "print")`).
  - **Linux & macOS:** Integração direta com subsistemas de impressão **CUPS** via comandos nativos `lp` e `lpr`.
- **⚡ Interface Não-Bloqueante (PySide6 / Qt):**
  - Todas as transferências de arquivos, varreduras de rede e consultas de impressoras remotas são executadas em threads dedicadas (`QThread`), garantindo resposta visual imediata sem travamentos (*"Não está respondendo"*).
- **⚙️ Automação e Fila Inteligente:**
  - Impressão automática configurável ao receber arquivos.
  - Limpeza automática de arquivos temporários pós-impressão (`temp_print/`).
  - Suporte a inicialização automática com o sistema operacional (Registro do Windows, `autostart.desktop` no Linux e `LaunchAgents` no macOS).
- **🔄 Modo Duplo:**
  - **Servidor:** Aguarda conexões na rede local e despacha documentos para a impressora física selecionada.
  - **Cliente:** Seleciona arquivos locais, lista impressoras da máquina remota e dispara jobs de impressão com barra de progresso em tempo real.

---

## 🏛️ Arquitetura Atual (Python / PySide6)

```
┌────────────────────────────────────────────────────────────────┐
│                    Impressione (app.py)                        │
├────────────────────────────────┬───────────────────────────────┤
│       INTERFACE DO USUÁRIO     │        NÚCLEO DE REDE         │
│  • PySide6 (Qt) Modern UI      │  • Flask HTTP/HTTPS Server    │
│  • Abas: Envio, Configs, Logs  │  • LocalSend Protocol v2 APIs │
│  • QThread Workers             │  • Multicast UDP Listener     │
├────────────────────────────────┴───────────────────────────────┤
│                      MOTOR DE IMPRESSÃO                        │
│  • Windows: PyMuPDF (300 DPI) + win32print / win32ui / PIL    │
│  • Linux / macOS: CUPS (lp / lpr)                              │
└────────────────────────────────────────────────────────────────┘
```

---

## 📁 Estrutura do Repositório

```text
Impressione/
├── app.py              # Aplicação unificada (GUI PySide6 + Servidor Flask + Protocolo LocalSend)
├── build.py            # Script automatizado de compilação multiplataforma (PyInstaller)
├── requirements.txt    # Dependências do ecossistema Python
├── .aiignore           # Regras de exclusão para agentes de inteligência artificial
├── .gitignore          # Regras de exclusão do controle de versão Git
├── AGENTS.md           # Diretrizes arquiteturais para agentes e Plano de Migração Flutter
└── README.md           # Esta documentação
```

---

## 🚀 Como Executar Localmente

### Pré-requisitos
- **Python 3.10 ou superior** instalado no sistema.
- Gerenciador de pacotes **pip**.

### 1. Clonar ou Acessar o Diretório
```bash
cd "c:\Users\pichau\Desktop\Impressione 1.0 lts"
```

### ⚡ Preparação Automática com `dev-setup.py` (Recomendado)
Você pode configurar todo o ambiente (Python e Flutter) com um único comando:

```bash
python dev-setup.py           # Configura Python (requirements.txt) e Flutter automaticamente
python dev-setup.py --doctor  # Verifica o status das bibliotecas e ferramentas instaladas
```

---

### Ou Preparação Manual passo a passo:

#### 1. Criar e Ativar Ambiente Virtual
```bash
# Windows
python -m venv .venv
.venv\Scripts\activate

# Linux / macOS
python3 -m venv .venv
source .venv/bin/activate
```

#### 2. Instalar Dependências Python
```bash
pip install -r requirements.txt
```

#### 3. Iniciar a Aplicação Python (PySide6)
```bash
python app.py
```

---

## 📦 Gerando o Executável Standalone (.exe / binário)

O projeto inclui o script automatizado `build.py`, que detecta o sistema operacional, instala as bibliotecas necessárias e compila um executável único via **PyInstaller** com suporte aos módulos dinâmicos (`fitz`, `PIL`, `flask`, `cryptography`):

```bash
python build.py
```

O binário final será gerado no diretório `dist/`:
- **Windows:** `dist/Impressione.exe`
- **Linux / macOS:** `dist/Impressione`

---

## 🎯 Compatibilidade com o LocalSend Oficial

Você pode usar o aplicativo oficial do LocalSend no seu celular ou outro PC para imprimir:
1. Abra o **Impressione** no computador conectado à impressora.
2. Certifique-se de que o switch **"Manter Servidor Ativo na Rede Local"** e **"Imprimir automaticamente"** estejam ativados na aba *Configurações*.
3. No smartphone (conectado no mesmo Wi-Fi), abra o **LocalSend** oficial.
4. Escolha qualquer documento/imagem e selecione o dispositivo **"Impressione - [NomeDaMáquina]"** na lista de nós encontrados.
5. O documento será enviado, decodificado e impresso na hora!

---

---

## 📱 Nova Versão Multiplataforma em Flutter (Disponível!)

A versão nativa e multiplataforma em **Flutter (Dart)** já está implementada na pasta [`impressione_flutter/`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/impressione_flutter)!

### ✨ Destaques da Versão Flutter:
- **Design Polido (Compose Samples Style):** Interface adaptativa inspirada nos exemplos de referência do Android Jetpack Compose (*Jetsnack*, *Reply*, *Owl*), com tema escuro elegante, bordas tonais sutis, cantos suaves (`22px`), chips de status tipo *pill* com dot luminoso e micro-interações fluidas.
- **Protocolo LocalSend v2 em Dart Puro:** Socket Multicast UDP (`224.0.0.167:53317`), servidor HTTP (`shelf`/`HttpServer`) e handshake de tokens assíncrono.
- **Impressão Multiplataforma:** Motor de impressão nativo utilizando o plugin oficial `printing`, compatível com Windows (Spooler), Linux (CUPS), macOS, Android e iOS.
- **Suporte Desktop & Mobile:** Layout responsivo com `NavigationRail` para telas amplas (Desktop) e `NavigationBar` para celulares.

### ⚡ Automação e Inicialização com 1 Clique (Bootstrap):
O repositório inclui automação completa para configurar o Flutter, runners nativos e dependências automaticamente:

- **No Windows:**
  - **Instalação do Flutter com 1 Clique:**
    - Execute [`install-flutter.bat`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/install-flutter.bat) ou use o PowerShell:
      ```powershell
      .\install-flutter.ps1
      ```
  - **Executar a Aplicação:**
    - Basta dar um duplo clique em [`run-windows.bat`](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/run-windows.bat) ou executar no terminal:
      ```powershell
      python run-windows.py
      ```
  - *O script verifica se o Flutter está instalado; se não estiver, faz o download do canal stable automaticamente, gera os runners ausentes, instala os pacotes com `flutter pub get` e abre a aplicação!*

- **No Linux:**
  ```bash
  ./run-linux.sh
  # ou: python3 run-linux.py
  ```

- **Diagnóstico e Ferramentas (`bootstrap.py`):**
  ```bash
  python bootstrap.py doctor                 # Diagnostica Git, Flutter e compiladores C++ nativos
  python bootstrap.py setup                  # Executa a preparação completa das ferramentas
  python bootstrap.py install-flutter        # Baixa ou atualiza o SDK do Flutter localmente (.local-tools)
  python bootstrap.py install-flutter --global # Instala em C:\src\flutter e adiciona ao PATH de usuário
  python bootstrap.py run                    # Executa a aplicação Flutter
  ```

Consulte também o [README do Flutter](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/impressione_flutter/README.md) e o manual técnico em [AGENTS.md](file:///c:/Users/pichau/Desktop/Impressione%201.0%20lts/AGENTS.md).

---

## 📄 Licença

Desenvolvido para uso pessoal e comercial em automação de impressão em rede local. Distribuído sob a licença MIT.
Créditos ao projeto localsend pelo protocolo de rede.
