// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Impressione - Servidor de Impressão sem Fio';

  @override
  String get appName => 'Impressione';

  @override
  String get appVersionShort => '2.1 • Flutter';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get active => 'Ativo';

  @override
  String get stopped => 'Parado';

  @override
  String get isolated => 'Isolado';

  @override
  String get hybrid => 'Híbrido';

  @override
  String get navSend => 'Enviar';

  @override
  String get navReceive => 'Receber';

  @override
  String get navSettings => 'Configurações';

  @override
  String get navLogs => 'Logs';

  @override
  String get receivedNoticeTitle => 'Arquivo recebido';

  @override
  String get view => 'VER';

  @override
  String get autoPrintTag => 'Impressão Automática';

  @override
  String get logsTitle => 'Auditoria e Logs de Atividade';

  @override
  String get logsSubtitle =>
      'Monitoramento em tempo real do protocolo Impressione e da fila de impressão.';

  @override
  String get copy => 'Copiar';

  @override
  String get clear => 'Limpar';

  @override
  String get logsCopied => 'Logs copiados para a área de transferência.';

  @override
  String get waitingForEvents => 'Aguardando eventos do sistema...';

  @override
  String get sendTitle => 'Enviar Documentos';

  @override
  String get sendSubtitle =>
      'Selecione arquivos e um nó de destino na rede local.';

  @override
  String get refreshNetwork => 'Atualizar Rede';

  @override
  String get printOptionsTitle => 'Opções de Impressão para o Destino';

  @override
  String get printOptionsDescription =>
      'Defina páginas, papel e layout. O destino aplica essas opções ao imprimir; o intervalo de páginas se aplica a PDFs.';

  @override
  String get thermalOptionsDescription =>
      'O comprimento do rolo é calculado pelo conteúdo. A largura da bobina térmica é fixa; a orientação não se aplica.';

  @override
  String get pages => 'Páginas';

  @override
  String get pagesHint => 'todas ou 1-3,5';

  @override
  String get pagesHelper => 'Use números de página a partir de 1.';

  @override
  String get paper => 'Papel';

  @override
  String get originalPaper => 'Original / A4 para imagens';

  @override
  String get a4 => 'A4';

  @override
  String get letter => 'Carta';

  @override
  String get legal => 'Ofício (Legal)';

  @override
  String get thermal58 => 'Térmico 58 mm';

  @override
  String get thermal80 => 'Térmico 80 mm';

  @override
  String get customThermal => 'Térmico personalizado';

  @override
  String get rollWidth => 'Largura do rolo (mm)';

  @override
  String get rollWidthRange => '20–200 mm';

  @override
  String get invalidRollWidth => 'Informe uma largura válida.';

  @override
  String get orientation => 'Orientação';

  @override
  String get automatic => 'Automática';

  @override
  String get portrait => 'Retrato';

  @override
  String get landscape => 'Paisagem';

  @override
  String get scaling => 'Ajuste';

  @override
  String get fit => 'Ajustar (sem corte)';

  @override
  String get fill => 'Preencher (cortar)';

  @override
  String filesToSend(Object count) {
    return 'Arquivos para Envio ($count)';
  }

  @override
  String get clearFiles => 'Limpar';

  @override
  String get addFiles => 'Adicionar Arquivos';

  @override
  String get dropFilesHere => 'Solte os arquivos aqui.';

  @override
  String get dragDropFiles =>
      'Arraste arquivos para cá ou clique em Adicionar Arquivos.';

  @override
  String get pagesUnavailable => 'Páginas: indisponível';

  @override
  String get countingPages => 'Contando páginas...';

  @override
  String pageCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '$count página',
    );
    return '$_temp0';
  }

  @override
  String discoveredDevices(Object count) {
    return 'Dispositivos Descobertos na Rede ($count)';
  }

  @override
  String get manualIp => 'Digitar IP Manual';

  @override
  String get searchingDevices =>
      'Buscando dispositivos Impressione na rede local...';

  @override
  String get ensureNetwork =>
      'Verifique se o outro dispositivo está ativo na mesma rede Wi-Fi/Ethernet.';

  @override
  String get sending => 'Transferindo...';

  @override
  String get transferStarting => 'Iniciando transferência...';

  @override
  String get awaitingApproval => 'Aguardando aprovação do handshake...';

  @override
  String get handshakeFailed => 'Falha no handshake';

  @override
  String get transferFailed => 'Falha na transferência';

  @override
  String get invalidPageRange => 'Intervalo de páginas inválido.';

  @override
  String sendingFile(Object fileName, Object percent) {
    return 'Enviando $fileName ($percent%)';
  }

  @override
  String get transferComplete => 'Envio concluído com sucesso!';

  @override
  String get selectDeviceToSend =>
      'Selecione um dispositivo de destino para enviar';

  @override
  String sendToDevice(Object device) {
    return 'Enviar para $device';
  }

  @override
  String get connectManualIp => 'Conectar via IP Manual';

  @override
  String get ipAddressExample => 'Endereço IP (ex: 192.168.1.50)';

  @override
  String get port => 'Porta';

  @override
  String get cancel => 'Cancelar';

  @override
  String get connect => 'Conectar';

  @override
  String manualNode(Object ip) {
    return 'Nó Manual ($ip)';
  }

  @override
  String get receiveTitle => 'Receber e Imprimir';

  @override
  String get receiveSubtitle =>
      'Gerencie arquivos recebidos pela rede e a impressora de destino.';

  @override
  String get openReceivedFolder => 'Abrir Pasta de Recebidos';

  @override
  String get receiveServerActive => 'SERVIDOR DE RECEBIMENTO ATIVO';

  @override
  String get receiveServerStopped => 'SERVIDOR DE RECEBIMENTO PARADO';

  @override
  String get isolatedFromLocalSend => 'Isolado do LocalSend';

  @override
  String get hybridMode => 'Modo Híbrido';

  @override
  String get destinationPrinter => 'Impressora de Destino';

  @override
  String get noPrintersFound =>
      'Nenhuma impressora encontrada no sistema operacional.';

  @override
  String get selectedPrinter => 'Impressora Selecionada';

  @override
  String get autoPrintOnReceive => 'Impressão Automática ao Receber';

  @override
  String get autoPrintOnReceiveDescription =>
      'Imprime na impressora selecionada assim que o documento chegar.';

  @override
  String receivedQueue(Object count) {
    return 'Fila de Documentos Recebidos ($count)';
  }

  @override
  String get noReceivedDocuments => 'Nenhum documento recebido ainda.';

  @override
  String get receivedEmptyHint =>
      'Arquivos enviados por outro dispositivo Impressione aparecerão aqui automaticamente.';

  @override
  String receivedFileInfo(Object sender, Object size, Object time) {
    return '$size KB • $time • De: $sender';
  }

  @override
  String printedOn(Object printer) {
    return 'Impresso em $printer';
  }

  @override
  String get savedToDisk => 'Salvo em disco';

  @override
  String get openFile => 'Abrir Arquivo';

  @override
  String get reprint => 'Reimprimir';

  @override
  String get print => 'Imprimir';

  @override
  String get printDocument => 'Imprimir Documento';

  @override
  String fileName(Object fileName) {
    return 'Arquivo: $fileName';
  }

  @override
  String get choosePrinter => 'Escolha a impressora:';

  @override
  String get dispatch => 'Despachar';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsSubtitle =>
      'Ajuste o isolamento de rede, o servidor e as preferências de impressão.';

  @override
  String get networkIsolation => 'Isolamento de Rede';

  @override
  String get isolateOfficialLocalSend => 'Isolar do LocalSend Oficial';

  @override
  String get isolateDescription =>
      'Opera em porta e canal Multicast próprios do Impressione (53388 / 224.0.0.188). Impede que instâncias oficiais do LocalSend interfiram na rede ou causem conflitos de porta.';

  @override
  String get networkServer => 'Servidor de Rede';

  @override
  String get enableReceiveServer => 'Ativar Servidor de Recebimento';

  @override
  String get enableReceiveServerDescription =>
      'Permite que outros dispositivos na rede enviem arquivos para impressão.';

  @override
  String get localIpAddress => 'Endereço IP Local';

  @override
  String get activePort => 'Porta Ativa';

  @override
  String get printerConfiguration => 'Configuração da Impressora';

  @override
  String get noPhysicalPrinters =>
      'Nenhuma impressora física detectada no sistema operacional.';

  @override
  String get defaultPrinterForReceiving =>
      'Impressora Padrão para Recebimento:';

  @override
  String get defaultFromOs => '(Padrão do SO)';

  @override
  String get androidPrinterNote =>
      'As impressoras são detectadas e selecionadas pelo diálogo nativo do Android.';

  @override
  String get manageAndroidPrintServices => 'Gerenciar serviços de impressão';

  @override
  String get manageSystemPrinters => 'Gerenciar impressoras do sistema';

  @override
  String get windowsPrinterTitle => 'Disponibilizar como impressora no Windows';

  @override
  String get windowsPrinterDescription =>
      'Registra uma fila IPP do Impressione. O Windows pode pedir confirmação administrativa; o app precisa estar aberto ou iniciar com o Windows.';

  @override
  String windowsPrinterUpdateError(Object error) {
    return 'Não foi possível atualizar a fila do Windows: $error';
  }

  @override
  String get autoPrintSettingsDescription =>
      'Imprime documentos e imagens no spooler assim que o envio do arquivo termina.';

  @override
  String get directPrint => 'Impressão Direta';

  @override
  String get directPrintDescription =>
      'Envia direto para a impressora. Desative para abrir a pré-visualização e ajustar a impressão.';

  @override
  String get deleteTemporaryFile => 'Excluir Arquivo Temporário Após Impressão';

  @override
  String get deleteTemporaryFileDescription =>
      'Remove o arquivo da pasta temporária após o envio bem-sucedido para a fila de impressão.';

  @override
  String get testPrint => 'Imprimir Página de Teste';

  @override
  String get startupConfiguration => 'Inicialização do Sistema';

  @override
  String get launchAtStartup => 'Iniciar com o sistema';

  @override
  String get launchAtStartupDescription =>
      'Abre o Impressione ao entrar na sua sessão do Windows, Linux ou macOS.';

  @override
  String launchAtStartupError(Object error) {
    return 'Não foi possível alterar a inicialização automática: $error';
  }

  @override
  String get networkDeviceName => 'Nome do Dispositivo na Rede (Alias)';

  @override
  String get enterNodeName => 'Digite o nome do dispositivo';

  @override
  String get save => 'Salvar';

  @override
  String get deviceNameUpdated => 'Nome do dispositivo atualizado com sucesso.';

  @override
  String get aboutLicenses => 'Sobre e Licenças';

  @override
  String get privacyPolicyTitle => 'Política de Privacidade';

  @override
  String get privacyPolicyAction => 'Política de Privacidade';

  @override
  String get privacyPolicyLoadError =>
      'Não foi possível carregar a política de privacidade.';

  @override
  String get supportProjectTitle => 'Apoie o Impressione';

  @override
  String get supportProjectDescription =>
      'Se quiser contribuir com o projeto, faça uma compra única do ícone dourado. O preço é definido e exibido pela Google Play.';

  @override
  String goldIconPurchaseButton(String price) {
    return 'Apoiar por $price';
  }

  @override
  String get goldIconProductLoading => 'Consultando a Google Play...';

  @override
  String get goldIconStoreUnavailable =>
      'A Google Play não está disponível no momento.';

  @override
  String get goldIconProductUnavailable =>
      'Produto de apoio indisponível. Tente novamente mais tarde.';

  @override
  String goldIconPurchaseError(String error) {
    return 'Não foi possível concluir a compra: $error';
  }

  @override
  String get goldIconPurchasePending => 'Aguardando confirmação da compra...';

  @override
  String get goldIconUnlocked => 'Ícone dourado desbloqueado';

  @override
  String get goldIconEnable => 'Usar ícone dourado';

  @override
  String get restorePurchases => 'Restaurar compras';

  @override
  String get goldIconRestoring => 'Restaurando...';

  @override
  String goldIconRestoreError(String error) {
    return 'Não foi possível restaurar a compra: $error';
  }

  @override
  String goldIconChangeError(String error) {
    return 'Não foi possível alterar o ícone: $error';
  }

  @override
  String get versionDisplay => 'Impressione 2.1 (2.1.0+4)';

  @override
  String get aboutDescription =>
      'Distribuído sob a Apache License, Version 2.0.\nCamada de rede e descoberta adaptada do LocalSend (Apache 2.0) para impressão em rede local.';

  @override
  String get aboutApp => 'Sobre o App';

  @override
  String get viewLicenses => 'Ver Licenças e Avisos';

  @override
  String openPrintSettingsError(Object error) {
    return 'Não foi possível abrir as configurações de impressão: $error';
  }

  @override
  String openPrinterSettingsError(Object error) {
    return 'Não foi possível abrir as configurações de impressoras: $error';
  }

  @override
  String get printSettingsUnavailable =>
      'Configurações de impressão não disponíveis neste Android.';

  @override
  String get noPrintersDetected =>
      'Nenhuma impressora física detectada no sistema operacional.';

  @override
  String get applicationVersion => '2.1 (2.1.0+4)';

  @override
  String get applicationLegalese =>
      'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\nLicenciado sob a Apache License, Version 2.0.\nCamada de rede e descoberta atribuída ao LocalSend (Apache 2.0) e adaptada para impressão em rede local.';

  @override
  String get licensePageLegalese =>
      'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\nLicenciado sob a Apache License, Version 2.0.\nConsulte LICENSE e NOTICE na raiz do repositório para os termos completos e a atribuição ao LocalSend (Apache 2.0).';
}
