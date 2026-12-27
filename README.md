# 🖨️ Impressione 2.0

> **Servidor e Cliente de Impressão em Rede Local baseado no Protocolo LocalSend**  
> *Transforme qualquer impressora USB ou de sistema em uma impressora de rede moderna, segura e com descoberta automática instantânea.*

---

## 📖 Visão Geral

O **Impressione** é uma solução unificada (Cliente + Servidor) em **Flutter (Dart)** para compartilhamento e envio de impressões em redes locais sem a necessidade de drivers de rede complicados, compartilhamentos SMB instáveis ou configurações manuais de IP.

Ele adota nativamente o **Protocolo LocalSend v2**, permitindo que:
1. **Qualquer smartphone ou tablet** (usando o app oficial do LocalSend no Android ou iOS) encontre o computador com o Impressione aberto e envie arquivos PDF, imagens ou notas para impressão direta.
2. **Qualquer computador ou dispositivo na rede** (Windows, Linux, macOS ou Android) com o Impressione instalado envie impressões remotas para outra estação de trabalho onde a impressora física esteja conectada.

---

## ✨ Principais Funcionalidades

- **📡 Descoberta Instantânea (Zero-Config):**
  - Descoberta automática via **Multicast UDP** (`224.0.0.167:53317`) compatível com o ecossistema LocalSend.
  - Modo alternativo de **Varredura Ativa de Sub-rede (/24)** caso o roteador/switch possua isolamento de multicast.
- **🖨️ Impressão Física Multiplataforma:**
  - Motor de impressão nativo usando o pacote oficial `printing` (compatível com Windows Spooler, Linux/macOS CUPS, Android e iOS), com suporte a PDFs, imagens e textos.
  - Detecta a orientação de PDFs e imagens, respeitando paisagem/retrato; a opção **Impressão Direta** pode ser desativada para abrir a pré-visualização e as opções da impressora.
  - Na aba **Enviar**, o remetente define intervalo de páginas, tamanho do papel, orientação e ajuste; essas opções acompanham o envio e são aplicadas no destino. Inclui bobinas térmicas de 58 mm e 80 mm, além de largura personalizada com comprimento calculado pelo conteúdo.
- **🎨 Interface Responsiva (Compose Samples Style):**
  - Layout adaptativo em Flutter com `NavigationRail` no Desktop e `NavigationBar` no Mobile, tema escuro moderno, bordas tonais sutis e chips de status.
- **🌐 Idiomas:** Interface em português e inglês, selecionados automaticamente pelo idioma do sistema; outros idiomas usam português como padrão.
- **🔐 Privacidade:** Política em português e inglês disponível em Configurações → Sobre e Licenças. O app não usa conta, anúncios ou analytics; arquivos são trocados diretamente na rede local. Leia [a política em português](PRIVACY_POLICY.md) e [em inglês](PRIVACY_POLICY_EN.md).
- **🌟 Apoio ao projeto no Android:** compra única opcional via Google Play Billing que desbloqueia o ícone dourado. O SKU é `gold_icon_support`; configure-o como produto não consumível por R$ 5,00 no Play Console. O app mostra o preço fornecido pela Play Store.
- **🔄 Modo Duplo & Fila de Recebimento:**
  - **Servidor:** Aguarda conexões na rede local, recebe arquivos na aba *Recebidos* e despacha documentos para a impressora selecionada quando a impressão automática está ativa.
  - **Cliente:** Seleciona arquivos locais, consulta impressoras da máquina remota e dispara jobs de impressão com acompanhamento em tempo real.
  - **Avisos de recebimento:** Exibe um mini popup dentro do app com o nome do arquivo e remetente, sem restaurar uma janela minimizada; avisos pendentes aparecem quando o app volta a ficar ativo.
- **🚀 Inicialização do sistema:** Opção para abrir o Impressione ao iniciar a sessão do Windows, Linux ou macOS.
- **📤 Compartilhamento no Android:** Receba documentos de outros aplicativos pelo menu **Compartilhar com**; os arquivos aparecem na lista da aba **Enviar** para escolher o destino na rede.
- **🖨️ Serviços de impressão:** A seleção é feita pelo sistema no Android; no Windows, Linux e macOS, as configurações nativas de impressoras podem ser abertas pela aba Configurações.
- **Impressão a partir de outros aplicativos (Windows):** A fila IPP local aceita trabalhos PDF e pode ser registrada no cartão da impressora. Os trabalhos recebidos seguem as configurações de impressão automática e impressora padrão do Impressione; o app precisa estar aberto para recebê-los.

---

## 📁 Estrutura do Repositório

```text
Impressione/
├── impressione/          # Aplicação principal multiplataforma (Flutter / Dart)
├── scripts/              # Automação, instalação e launchers
│   ├── bootstrap.py      # Diagnóstico e instalador do ambiente Flutter
│   ├── dev-setup.py      # Preparação do ambiente de desenvolvimento
│   ├── build.py          # Compilação Flutter (Desktop e Android)
│   ├── install-flutter.bat
│   ├── install-flutter.ps1
│   ├── run-windows.py
│   ├── run-windows.bat
│   ├── run-linux.py
│   ├── run-linux.sh
│   └── visual-sdk
├── .github/workflows/build.yml # Testes e builds Android, Linux, macOS e Windows
├── AGENTS.md             # Diretrizes técnicas e arquiteturais para agentes de IA
├── tests/                # Testes rápidos e smoke tests dos artefatos
├── LICENSE               # Texto oficial da Apache License, Version 2.0
├── NOTICE                # Avisos de atribuição (incluindo LocalSend - Apache 2.0)
├── PRIVACY_POLICY.md     # Política de privacidade (português)
├── PRIVACY_POLICY_EN.md  # Política de privacidade (inglês)
├── estrutura.txt         # Mapa detalhado de arquivos do repositório
└── README.md             # Esta documentação
```

---

## 🚀 Como Configurar e Executar

### Pré-requisitos
- **Python 3.10+** (utilizado pelos scripts de automação e compilação na raiz).
- **Git** instalado no sistema (para instalação automática do Flutter SDK, caso ainda não esteja instalado).
- **Flutter SDK 3.19.0+** (instalado automaticamente pelos scripts abaixo, se ausente).

### ⚡ 1. Preparação do Ambiente

- **Instalação rápida do Flutter SDK (Windows):**
  Execute [`scripts/install-flutter.bat`](scripts/install-flutter.bat) ou via PowerShell:
  ```powershell
  .\install-flutter.ps1
  ```

- **Preparação completa e diagnóstico (Windows / Linux / macOS):**
  ```bash
  python scripts/dev-setup.py           # Instala/detecta Flutter SDK, runners nativos e baixa pacotes (pub get)
  python scripts/dev-setup.py --doctor  # Verifica Git, Flutter SDK e compiladores nativos (C++ / GTK / Xcode)
  ```

### ▶️ 2. Executar em Modo de Desenvolvimento

- **Windows:** dê um duplo clique em [`scripts/run-windows.bat`](scripts/run-windows.bat) ou execute:
  ```powershell
  python scripts/run-windows.py
  ```
- **Linux:**
  ```bash
  ./scripts/run-linux.sh
  # ou: python3 scripts/run-linux.py
  ```
- **Qualquer plataforma via Flutter CLI:**
  ```bash
  cd impressione
  flutter pub get
  flutter run -d windows   # ou linux, macos, android
  ```

### 📦 3. Compilar Executável / Pacote de Produção

Use o script [`scripts/build.py`](scripts/build.py):

```bash
python scripts/build.py              # Compila em release para a plataforma desktop atual
python scripts/build.py windows      # Compila executável nativo para Windows
python scripts/build.py linux        # Compila bundle nativo para Linux
python scripts/build.py apk          # Gera APK Android de release
python scripts/build.py --clean apk  # Limpa cache de build antes de compilar
```

### Builds no GitHub Actions

Execute **Actions → Build Impressione → Run workflow** ou envie uma tag `v*`.
O workflow valida o app e gera `impressione-android` (APK + AAB),
`impressione-linux` (DEB), `impressione-macos` (DMG) e `impressione-windows`
(instalador EXE), disponíveis por 7 dias. Ao enviar uma tag `v*`, os quatro
pacotes também são anexados à GitHub Release.
O Android usa a configuração de assinatura atual do projeto (chave debug).

### 🛠️ Diagnóstico e Utilitários (`bootstrap.py`)

```bash
python scripts/bootstrap.py doctor                 # Diagnostica Git, Flutter e compiladores C++ nativos
python scripts/bootstrap.py setup                  # Executa a preparação completa das ferramentas
python scripts/bootstrap.py install-flutter        # Baixa ou atualiza o SDK do Flutter em .local-tools/flutter
python scripts/bootstrap.py install-flutter --global # Instala em C:\src\flutter (ou ~/flutter) e adiciona ao PATH
python scripts/bootstrap.py run                    # Executa a aplicação Flutter
```

---

## 🎯 Compatibilidade com o LocalSend Oficial

1. Abra o **Impressione** no computador conectado à impressora.
2. Certifique-se de que o servidor local esteja ativo e configure a impressora padrão e a opção de impressão automática na aba *Configurações*.
3. No smartphone ou outro PC (na mesma rede Wi-Fi/LAN), abra o **LocalSend** oficial ou outro nó **Impressione**.
4. Selecione o dispositivo **"Impressione - [NomeDaMáquina]"** e envie o documento ou imagem.

Consulte também o [README do Flutter](impressione/README.md) e o manual técnico em [AGENTS.md](AGENTS.md).

---

## 📄 Licença e Créditos

Este projeto (Copyright 2026 [Geovane-Random](https://github.com/Geovane-Random)) é distribuído sob a **[Apache License, Version 2.0](LICENSE)**. Consulte o arquivo [NOTICE](NOTICE) para os avisos completos de atribuição.

- **Créditos ao LocalSend:** A camada de rede, descoberta via Multicast UDP e compatibilidade com o protocolo v2 é inspirada/adaptada do projeto [LocalSend](https://github.com/localsend/localsend) (Apache License 2.0), adaptada pelo **Impressione** para fluxos de impressão em rede local (portas/multicast isolados, metadados de impressoras e despacho manual/automático).
- **Licenças de dependências:** Dentro do aplicativo Flutter, acesse **Configurações → Sobre e Licenças → Ver Licenças e Avisos** para consultar a licença do Impressione, a atribuição ao LocalSend e todas as licenças das dependências Dart/Flutter. No terminal, você também pode inspecionar a árvore de dependências com `cd impressione && dart pub deps`.

### Publicação na Google Play

- O repositório está público e as políticas estão acessíveis para cadastro na ficha da loja. URL em português: `https://github.com/Geovane-Random/Impressione/blob/main/PRIVACY_POLICY.md`; política em inglês: `https://github.com/Geovane-Random/Impressione/blob/main/PRIVACY_POLICY_EN.md`.
- No Play Console, crie e ative o produto único não consumível `gold_icon_support` com preço base de R$ 5,00. O valor exibido no app vem da Play Store e pode ser localizado por região.
- Revise a seção Segurança dos dados no Play Console e mantenha a política atualizada se integrações ou práticas de dados mudarem.
