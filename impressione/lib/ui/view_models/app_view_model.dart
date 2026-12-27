import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:open_filex/open_filex.dart';
import 'package:printing/printing.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import '../../core/constants/network_constants.dart';
import '../../core/utils/logger_service.dart';
import '../../data/models/device_model.dart';
import '../../data/models/received_file.dart';
import '../../data/models/print_job_options.dart';
import '../../services/client_transfer_service.dart';
import '../../services/discovery_service.dart';
import '../../services/ipp_server_service.dart';
import '../../services/print_service.dart';
import '../../services/server_service.dart';
import '../../services/settings_service.dart';
import '../../services/startup_service.dart';
import '../../services/windows_printer_registration_service.dart';

enum GoldIconStoreStatus {
  notStarted,
  loading,
  unavailable,
  productNotFound,
  ready,
  error,
}

class AppViewModel extends ChangeNotifier {
  static const _goldIconProductId = 'gold_icon_support';
  static const _goldIconChannel =
      MethodChannel('com.impressione.app/gold_icon');

  final LoggerService _logger = LoggerService();
  final ServerService _serverService = ServerService();
  final DiscoveryService _discoveryService = DiscoveryService();
  final PrintService _printService = PrintService();
  final ClientTransferService _clientService = ClientTransferService();
  final SettingsService _settingsService;
  final StartupService _startupService = StartupService();
  final IppServerService _ippServerService = IppServerService();
  final WindowsPrinterRegistrationService _windowsPrinterService =
      WindowsPrinterRegistrationService();
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;

  AppViewModel({SettingsService? settingsService})
      : _settingsService = settingsService ?? SettingsService();

  StreamSubscription? _devicesSub;
  StreamSubscription? _receivedSub;
  StreamSubscription<List<SharedMediaFile>>? _shareIntentSub;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  final Set<String> _processedSharePaths = {};

  String _alias = 'Impressione';
  String _fingerprint = '';
  String _localIp = '127.0.0.1';
  bool _isServerRunning = false;
  bool _serverEnabled = true;
  bool _launchAtStartup = false;
  bool _windowsPrinterEnabled = false;
  int _serverPort = NetworkConstants.impressionePort;
  bool _isolateFromLocalSend = true;

  List<Printer> _printers = [];
  String _selectedPrinter = '';
  bool _autoPrint = true;
  bool _directPrint = true;
  bool _deleteAfterPrint = false; // Manter arquivos recebidos por padrão

  List<DeviceModel> _discoveredDevices = [];
  DeviceModel? _selectedDevice;

  final List<File> _selectedFiles = [];
  final Map<String, Future<int?>> _pageCountTasks = {};
  bool _isSending = false;
  double _transferProgress = 0.0;
  String _transferStatus = '';

  List<ReceivedFile> _receivedFiles = [];
  GoldIconStoreStatus _goldIconStoreStatus = GoldIconStoreStatus.notStarted;
  ProductDetails? _goldIconProduct;
  bool _goldIconStoreAvailable = false;
  bool _goldIconPurchased = false;
  bool _goldIconEnabled = false;
  bool _isGoldIconPurchasePending = false;
  bool _isRestoringGoldIcon = false;
  String? _goldIconPurchaseError;
  String? _goldIconRestoreError;
  String? _goldIconChangeError;

  // Getters
  String get alias => _alias;
  String get localIp => _localIp;
  bool get isServerRunning => _isServerRunning;
  bool get serverEnabled => _serverEnabled;
  bool get launchAtStartup => _launchAtStartup;
  bool get supportsLaunchAtStartup => StartupService.isSupported;
  bool get windowsPrinterEnabled => _windowsPrinterEnabled;
  bool get supportsWindowsPrinter =>
      WindowsPrinterRegistrationService.isSupported;
  int get serverPort => _serverPort;
  bool get isolateFromLocalSend => _isolateFromLocalSend;
  List<Printer> get printers => _printers;
  String get selectedPrinter => _selectedPrinter;
  bool get autoPrint => _autoPrint;
  bool get directPrint => _directPrint;
  bool get deleteAfterPrint => _deleteAfterPrint;
  List<DeviceModel> get discoveredDevices => _discoveredDevices;
  DeviceModel? get selectedDevice => _selectedDevice;
  List<File> get selectedFiles => List.unmodifiable(_selectedFiles);
  Future<int?> pageCountForFile(File file) => _pageCountTasks.putIfAbsent(
      file.path, () => _printService.countPages(file));
  bool get isSending => _isSending;
  double get transferProgress => _transferProgress;
  String get transferStatus => _transferStatus;
  List<ReceivedFile> get receivedFiles => _receivedFiles;
  bool get supportsGoldIcon => Platform.isAndroid;
  bool get goldIconStoreAvailable => _goldIconStoreAvailable;
  GoldIconStoreStatus get goldIconStoreStatus => _goldIconStoreStatus;
  String? get goldIconProductPrice => _goldIconProduct?.price;
  bool get goldIconPurchased => _goldIconPurchased;
  bool get goldIconEnabled => _goldIconEnabled;
  bool get isGoldIconPurchasePending => _isGoldIconPurchasePending;
  bool get isRestoringGoldIcon => _isRestoringGoldIcon;
  String? get goldIconPurchaseError => _goldIconPurchaseError;
  String? get goldIconRestoreError => _goldIconRestoreError;
  String? get goldIconChangeError => _goldIconChangeError;

  Future<void> init() async {
    await _loadSavedSettings();
    if (supportsGoldIcon) {
      unawaited(_initializeGoldIconPurchases());
    }
    _applyPrintSettingsToServer();
    await _detectLocalIp();
    if (_windowsPrinterEnabled) {
      try {
        await _startIppPrinterServer();
      } catch (error) {
        _logger.log(
          'Não foi possível iniciar a fila IPP do Windows: $error',
          isError: true,
        );
      }
    }
    await _listenForIncomingShares();

    _serverService.setSelfInfoProvider(getSelfDeviceModel);
    _serverService.setIsolatedMode(_isolateFromLocalSend);

    _discoveryService.setSelfInfoProvider(getSelfDeviceModel);
    _discoveryService.setIsolatedMode(_isolateFromLocalSend);

    // Carregar impressoras disponíveis no SO
    await refreshPrinters();

    // Iniciar servidor HTTP se habilitado nas configurações
    if (_serverEnabled) {
      await startServer();
    } else {
      _logger.log('Servidor HTTP mantido parado conforme configuração salva.');
    }

    // Ouvir novos dispositivos descobertos
    _devicesSub = _discoveryService.devicesStream.listen((devices) {
      _discoveredDevices = devices;
      if (_selectedDevice != null &&
          !_discoveredDevices.any((d) => d.id == _selectedDevice!.id)) {
        _selectedDevice = null;
      }
      notifyListeners();
    });

    _receivedSub = _serverService.receivedFilesStream.listen((files) {
      _receivedFiles = files;
      notifyListeners();
    });

    await _discoveryService.start();
    _logger.log(
        'Impressione iniciado [Modo Isolado: ${_isolateFromLocalSend ? "ATIVO" : "DESATIVADO"}].');
  }

  Future<void> _listenForIncomingShares() async {
    if (!Platform.isAndroid) return;

    _shareIntentSub = ReceiveSharingIntent.instance.getMediaStream().listen(
      (files) => unawaited(_importSharedFiles(files)),
      onError: (Object error) {
        _logger.log('Erro ao receber compartilhamento: $error', isError: true);
      },
    );

    try {
      final initialFiles =
          await ReceiveSharingIntent.instance.getInitialMedia();
      await _importSharedFiles(initialFiles);
      await ReceiveSharingIntent.instance.reset();
    } catch (error) {
      _logger.log('Erro ao carregar compartilhamento inicial: $error',
          isError: true);
    }
  }

  Future<void> _importSharedFiles(List<SharedMediaFile> sharedFiles) async {
    try {
      final supportDir = await getApplicationSupportDirectory();
      final importDir = Directory(p.join(supportDir.path, 'shared_documents'));
      await importDir.create(recursive: true);

      final importedFiles = <File>[];
      for (final sharedFile in sharedFiles) {
        if (!_processedSharePaths.add(sharedFile.path)) {
          continue;
        }

        final timestamp = DateTime.now().microsecondsSinceEpoch;
        if (sharedFile.type == SharedMediaType.text ||
            sharedFile.type == SharedMediaType.url) {
          final textFile =
              File(p.join(importDir.path, 'compartilhado_$timestamp.txt'));
          try {
            await textFile.writeAsString(sharedFile.path);
            importedFiles.add(textFile);
          } catch (error) {
            _logger.log('Erro ao importar texto compartilhado: $error',
                isError: true);
            _processedSharePaths.remove(sharedFile.path);
          }
          continue;
        }

        final source = File(sharedFile.path);
        if (!await source.exists()) {
          _logger.log(
              'Arquivo compartilhado não encontrado: ${sharedFile.path}',
              isError: true);
          _processedSharePaths.remove(sharedFile.path);
          continue;
        }

        final fileName = p.basename(sharedFile.path);
        final target = File(p.join(
          importDir.path,
          '${timestamp}_$fileName',
        ));
        try {
          importedFiles.add(await source.copy(target.path));
        } catch (error) {
          _logger.log('Erro ao importar "$fileName": $error', isError: true);
          _processedSharePaths.remove(sharedFile.path);
        }
      }

      if (importedFiles.isNotEmpty) {
        addDroppedFiles(importedFiles);
        _logger.log(
            '${importedFiles.length} arquivo(s) recebido(s) para envio à impressora.');
      }
    } catch (error) {
      _logger.log('Erro ao importar documentos compartilhados: $error',
          isError: true);
    }
  }

  Future<void> _loadSavedSettings() async {
    final saved = await _settingsService.load();
    final host = Platform.localHostname;

    _isolateFromLocalSend = saved.isolateFromLocalSend;
    _alias = (saved.alias != null && saved.alias!.trim().isNotEmpty)
        ? saved.alias!.trim()
        : 'Impressione - $host';
    _autoPrint = saved.autoPrint;
    _directPrint = saved.directPrint;
    _deleteAfterPrint = saved.deleteAfterPrint;
    _serverEnabled = saved.serverEnabled;
    _launchAtStartup = saved.launchAtStartup && supportsLaunchAtStartup;
    _windowsPrinterEnabled =
        saved.windowsPrinterEnabled && supportsWindowsPrinter;
    _goldIconPurchased = saved.goldIconPurchased;
    _goldIconEnabled =
        supportsGoldIcon && _goldIconPurchased && saved.goldIconEnabled;
    if (_goldIconEnabled) {
      try {
        await _setAndroidGoldIconEnabled(true);
      } catch (error) {
        _goldIconChangeError = error.toString();
        _logger.log('Não foi possível aplicar o ícone dourado: $error',
            isError: true);
      }
    }
    if (_launchAtStartup) {
      try {
        await _startupService.setEnabled(true);
      } catch (error) {
        _launchAtStartup = false;
        _logger.log(
          'Não foi possível configurar a inicialização automática: $error',
          isError: true,
        );
      }
    }
    if (saved.selectedPrinter != null && saved.selectedPrinter!.isNotEmpty) {
      _selectedPrinter = saved.selectedPrinter!;
    }

    if (saved.fingerprint != null && saved.fingerprint!.isNotEmpty) {
      _fingerprint = saved.fingerprint!;
    } else {
      final rawKey =
          '$host-${Platform.operatingSystem}-${DateTime.now().millisecondsSinceEpoch}';
      _fingerprint = sha256.convert(utf8.encode(rawKey)).toString();
      await _persistSettings();
    }
    if (saved.launchAtStartup && !_launchAtStartup) {
      await _persistSettings();
    }
    if (saved.windowsPrinterEnabled && !_windowsPrinterEnabled) {
      await _persistSettings();
    }
  }

  Future<void> _persistSettings() {
    return _settingsService.save(
      AppSettings(
        isolateFromLocalSend: _isolateFromLocalSend,
        alias: _alias,
        fingerprint: _fingerprint,
        selectedPrinter: _selectedPrinter,
        autoPrint: _autoPrint,
        directPrint: _directPrint,
        deleteAfterPrint: _deleteAfterPrint,
        serverEnabled: _serverEnabled,
        launchAtStartup: _launchAtStartup,
        windowsPrinterEnabled: _windowsPrinterEnabled,
        goldIconPurchased: _goldIconPurchased,
        goldIconEnabled: _goldIconEnabled,
      ),
    );
  }

  Future<void> _initializeGoldIconPurchases() async {
    _goldIconStoreStatus = GoldIconStoreStatus.loading;
    _purchaseSubscription = _inAppPurchase.purchaseStream.listen(
      (purchases) => unawaited(_handleGoldIconPurchases(purchases)),
      onError: (Object error) {
        _goldIconPurchaseError = error.toString();
        _logger.log('Erro no fluxo de compras da Google Play: $error',
            isError: true);
        notifyListeners();
      },
    );
    notifyListeners();

    try {
      _goldIconStoreAvailable = await _inAppPurchase.isAvailable();
      if (!_goldIconStoreAvailable) {
        _goldIconStoreStatus = GoldIconStoreStatus.unavailable;
        notifyListeners();
        return;
      }

      final response =
          await _inAppPurchase.queryProductDetails({_goldIconProductId});
      if (response.error != null) {
        throw StateError(response.error!.message);
      }
      final matchingProducts = response.productDetails
          .where((product) => product.id == _goldIconProductId)
          .toList();
      _goldIconProduct =
          matchingProducts.isEmpty ? null : matchingProducts.first;
      _goldIconStoreStatus = _goldIconProduct == null
          ? GoldIconStoreStatus.productNotFound
          : GoldIconStoreStatus.ready;
      notifyListeners();

      await _inAppPurchase.restorePurchases();
    } catch (error) {
      _goldIconStoreStatus = GoldIconStoreStatus.error;
      _goldIconRestoreError = error.toString();
      _logger.log(
          'Não foi possível inicializar as compras da Google Play: $error',
          isError: true);
      notifyListeners();
    }
  }

  Future<void> _handleGoldIconPurchases(
    List<PurchaseDetails> purchases,
  ) async {
    for (final purchase in purchases) {
      if (purchase.productID != _goldIconProductId) continue;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _isGoldIconPurchasePending = true;
          _goldIconPurchaseError = null;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _isGoldIconPurchasePending = false;
          _goldIconPurchaseError = null;
          final wasAlreadyOwned = _goldIconPurchased;
          _goldIconPurchased = true;
          if (!wasAlreadyOwned) {
            _goldIconEnabled = true;
            try {
              await _setAndroidGoldIconEnabled(true);
              _goldIconChangeError = null;
            } catch (error) {
              _goldIconChangeError = error.toString();
              _logger.log('Não foi possível aplicar o ícone dourado: $error',
                  isError: true);
            }
          }
          await _persistSettings();
        case PurchaseStatus.error:
          _isGoldIconPurchasePending = false;
          _goldIconPurchaseError =
              purchase.error?.message ?? 'Unknown store error';
          _logger.log(
            'Compra do ícone dourado não concluída: $_goldIconPurchaseError',
            isError: true,
          );
        case PurchaseStatus.canceled:
          _isGoldIconPurchasePending = false;
          _goldIconPurchaseError = null;
      }

      if (purchase.pendingCompletePurchase) {
        try {
          await _inAppPurchase.completePurchase(purchase);
        } catch (error) {
          _goldIconPurchaseError = error.toString();
          _logger.log('Não foi possível finalizar a compra: $error',
              isError: true);
        }
      }
      notifyListeners();
    }
  }

  Future<void> purchaseGoldIcon() async {
    final product = _goldIconProduct;
    if (!supportsGoldIcon ||
        product == null ||
        _isGoldIconPurchasePending ||
        _goldIconPurchased) {
      return;
    }

    _goldIconPurchaseError = null;
    _isGoldIconPurchasePending = true;
    notifyListeners();
    try {
      final started = await _inAppPurchase.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        _isGoldIconPurchasePending = false;
        _goldIconPurchaseError = 'The purchase flow could not be started.';
      }
    } catch (error) {
      _isGoldIconPurchasePending = false;
      _goldIconPurchaseError = error.toString();
      _logger.log('Não foi possível iniciar a compra do ícone dourado: $error',
          isError: true);
    }
    notifyListeners();
  }

  Future<void> restoreGoldIconPurchase() async {
    if (!supportsGoldIcon || !_goldIconStoreAvailable || _isRestoringGoldIcon) {
      return;
    }

    _goldIconRestoreError = null;
    _isRestoringGoldIcon = true;
    notifyListeners();
    try {
      await _inAppPurchase.restorePurchases();
    } catch (error) {
      _goldIconRestoreError = error.toString();
      _logger.log(
          'Não foi possível restaurar a compra do ícone dourado: $error',
          isError: true);
    } finally {
      _isRestoringGoldIcon = false;
      notifyListeners();
    }
  }

  Future<void> setGoldIconEnabled(bool enabled) async {
    if (!supportsGoldIcon ||
        !_goldIconPurchased ||
        _goldIconEnabled == enabled) {
      return;
    }

    try {
      await _setAndroidGoldIconEnabled(enabled);
      _goldIconEnabled = enabled;
      _goldIconChangeError = null;
      await _persistSettings();
    } catch (error) {
      _goldIconChangeError = error.toString();
      _logger.log('Não foi possível alterar o ícone do aplicativo: $error',
          isError: true);
    }
    notifyListeners();
  }

  Future<void> _setAndroidGoldIconEnabled(bool enabled) async {
    final changed = await _goldIconChannel.invokeMethod<bool>(
      'setGoldIconEnabled',
      {'enabled': enabled},
    );
    if (changed != true) {
      throw StateError('Android did not confirm the launcher icon change.');
    }
  }

  Future<void> setWindowsPrinterEnabled(bool enabled) async {
    if (!supportsWindowsPrinter || _windowsPrinterEnabled == enabled) return;

    try {
      if (enabled) {
        await _startIppPrinterServer();
        try {
          await _windowsPrinterService.setEnabled(true);
        } catch (_) {
          await _ippServerService.stop();
          rethrow;
        }
      } else {
        await _windowsPrinterService.setEnabled(false);
        await _ippServerService.stop();
      }

      _windowsPrinterEnabled = enabled;
      await _persistSettings();
      notifyListeners();
      _logger.log(
          'Fila de impressão do Windows ${enabled ? "ativada" : "removida"}.');
    } catch (error) {
      _logger.log(
        'Erro ao ${enabled ? "ativar" : "remover"} a fila de impressão do Windows: $error',
        isError: true,
      );
      rethrow;
    }
  }

  Future<void> _startIppPrinterServer() {
    return _ippServerService.start(_handleIppPrintJob);
  }

  Future<void> _handleIppPrintJob(
    String jobName,
    Stream<List<int>> document,
    int documentSize,
  ) {
    return _serverService.acceptIppPrintJob(
      fileName: jobName,
      document: document,
      documentSize: documentSize,
    );
  }

  Future<void> setLaunchAtStartup(bool value) async {
    if (!supportsLaunchAtStartup) return;
    if (_launchAtStartup == value) return;

    final previousValue = _launchAtStartup;
    _launchAtStartup = value;
    notifyListeners();

    try {
      await _startupService.setEnabled(value);
      await _persistSettings();
      _logger.log(
          'Inicialização com o sistema: ${value ? "ATIVADA" : "DESATIVADA"}');
    } catch (error) {
      _launchAtStartup = previousValue;
      notifyListeners();
      _logger.log(
        'Erro ao alterar a inicialização com o sistema: $error',
        isError: true,
      );
      rethrow;
    }
  }

  Future<void> _detectLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            _localIp = addr.address;
            return;
          }
        }
      }
    } catch (_) {
      _localIp = '127.0.0.1';
    }
  }

  DeviceModel getSelfDeviceModel() {
    return DeviceModel(
      alias: _alias,
      version: NetworkConstants.protocolVersion,
      deviceModel: Platform.operatingSystem,
      deviceType: 'desktop',
      fingerprint: _fingerprint,
      ip: _localIp,
      port: _serverPort,
      protocol: 'http',
      download: false,
      isImpressione: true,
      signature: NetworkConstants.impressioneSignature,
      printers: _printers.map((p) => p.name).toList(),
      defaultPrinter: _selectedPrinter,
      autoPrint: _autoPrint,
    );
  }

  Future<void> setIsolateFromLocalSend(bool isolate) async {
    if (_isolateFromLocalSend == isolate) return;
    _isolateFromLocalSend = isolate;
    // Atualização otimista: anima o switch imediatamente
    notifyListeners();
    unawaited(_persistSettings());
    _logger.log(
        'Alterando modo de rede para: ${isolate ? "ISOLADO (Impressione)" : "HÍBRIDO (LocalSend)"}...');

    _serverService.setIsolatedMode(isolate);
    _discoveryService.setIsolatedMode(isolate);

    // Reinicia pilha de rede com a nova configuração de portas e multicast
    _discoveryService.stop();
    _discoveryService.clearDevices();
    await _serverService.stop();

    if (_serverEnabled) {
      await startServer();
    }
    await _discoveryService.start();

    notifyListeners();
  }

  Future<void> refreshPrinters() async {
    _printers = await _printService.getAvailablePrinters();
    if (_printers.isNotEmpty) {
      if (_selectedPrinter.isEmpty ||
          !_printers.any((p) => p.name == _selectedPrinter)) {
        final def = _printers
            .cast<Printer?>()
            .firstWhere((p) => p?.isDefault == true, orElse: () => null);
        _selectedPrinter = def?.name ?? _printers.first.name;
        await _persistSettings();
      }
    }
    _serverService.selectedPrinter = _selectedPrinter;
    notifyListeners();
  }

  void setAlias(String newAlias) {
    if (newAlias.trim().isNotEmpty) {
      _alias = newAlias.trim();
      unawaited(_persistSettings());
      notifyListeners();
      _discoveryService.sendBeacon(announce: true);
    }
  }

  void selectPrinter(String printerName) {
    _selectedPrinter = printerName;
    _serverService.selectedPrinter = printerName;
    unawaited(_persistSettings());
    _logger.log('Impressora selecionada alterada para: "$printerName"');
    notifyListeners();
  }

  void setAutoPrint(bool value) {
    _autoPrint = value;
    _serverService.autoPrint = value;
    unawaited(_persistSettings());
    _logger.log('Impressão automática: ${value ? "ATIVADA" : "DESATIVADA"}');
    notifyListeners();
  }

  void setDirectPrint(bool value) {
    _directPrint = value;
    _serverService.directPrint = value;
    unawaited(_persistSettings());
    _logger.log('Impressão direta: ${value ? "ATIVADA" : "DESATIVADA"}');
    notifyListeners();
  }

  void setDeleteAfterPrint(bool value) {
    _deleteAfterPrint = value;
    _serverService.deleteAfterPrint = value;
    unawaited(_persistSettings());
    notifyListeners();
  }

  Future<void> startServer() async {
    _applyPrintSettingsToServer();

    final ok = await _serverService.start();
    _isServerRunning = ok;
    _serverPort = _serverService.port;
    notifyListeners();
  }

  void _applyPrintSettingsToServer() {
    _serverService.autoPrint = _autoPrint;
    _serverService.directPrint = _directPrint;
    _serverService.deleteAfterPrint = _deleteAfterPrint;
    _serverService.selectedPrinter = _selectedPrinter;
  }

  Future<void> stopServer() async {
    await _serverService.stop();
    _isServerRunning = false;
    notifyListeners();
  }

  Future<void> toggleServer(bool enable) async {
    _serverEnabled = enable;
    _isServerRunning = false;
    // Atualização otimista: anima o switch imediatamente
    notifyListeners();

    // Sempre para o servidor primeiro para garantir estado limpo no singleton
    // (evita o guard `if (_isRunning) return true` bloquear o religue)
    await stopServer();
    await _persistSettings();

    if (enable) {
      await startServer();
      // Se o start falhou (todas as portas ocupadas), reverte o switch
      if (!_isServerRunning) {
        _serverEnabled = false;
        notifyListeners();
      }
    }
  }

  void selectDevice(DeviceModel? device) {
    _selectedDevice = device;
    notifyListeners();
  }

  Future<void> pickFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.any,
      );

      if (result != null && result.files.isNotEmpty) {
        for (final item in result.files) {
          if (item.path != null) {
            final f = File(item.path!);
            if (!_selectedFiles.any((existing) => existing.path == f.path)) {
              _selectedFiles.add(f);
            }
          }
        }
        notifyListeners();
      }
    } catch (e) {
      _logger.log('Erro ao selecionar arquivos: $e', isError: true);
    }
  }

  void removeFile(File file) {
    _selectedFiles.removeWhere((f) => f.path == file.path);
    notifyListeners();
  }

  void addDroppedFiles(Iterable<File> files) {
    for (final file in files) {
      if (!file.existsSync()) continue;
      if (_selectedFiles.any((existing) => existing.path == file.path)) {
        continue;
      }
      _selectedFiles.add(file);
    }
    notifyListeners();
  }

  void clearFiles() {
    _selectedFiles.clear();
    notifyListeners();
  }

  Future<bool> sendFiles({
    PrintJobOptions printOptions = const PrintJobOptions(),
    required TransferStatusLocalizer localizeStatus,
    required String invalidPageRangeMessage,
  }) async {
    if (_selectedDevice == null) {
      _logger.log('Selecione um nó de destino antes de enviar!', isError: true);
      return false;
    }
    if (_selectedFiles.isEmpty) {
      _logger.log('Selecione ao menos um arquivo para enviar!', isError: true);
      return false;
    }
    try {
      printOptions.selectedPageIndexes();
    } on FormatException {
      _transferStatus = invalidPageRangeMessage;
      _logger.log(_transferStatus, isError: true);
      notifyListeners();
      return false;
    }

    _isSending = true;
    _transferProgress = 0.0;
    _transferStatus = localizeStatus(TransferStatusKey.starting);
    notifyListeners();

    final success = await _clientService.sendFiles(
      target: _selectedDevice!,
      files: _selectedFiles,
      self: getSelfDeviceModel(),
      localizeStatus: localizeStatus,
      printOptions: printOptions,
      onProgress: (progress, status) {
        _transferProgress = progress;
        _transferStatus = status;
        notifyListeners();
      },
    );

    _isSending = false;
    if (success) {
      _selectedFiles.clear();
      _transferStatus = localizeStatus(TransferStatusKey.completed);
    }
    notifyListeners();
    return success;
  }

  Future<void> printReceivedFile(ReceivedFile item,
      {String? targetPrinter}) async {
    final printer = targetPrinter ?? _selectedPrinter;
    final file = File(item.filePath);
    if (!file.existsSync()) {
      _logger.log('Arquivo não encontrado no disco: ${item.filePath}',
          isError: true);
      return;
    }

    _logger.log(
        'Imprimindo arquivo recebido "${item.fileName}" na impressora "$printer"...');
    final success = await _printService.printFile(
      file,
      printerName: printer,
      direct: _directPrint,
      printOptions: item.printOptions,
      deleteAfterPrint: _deleteAfterPrint,
    );

    item.printed = success;
    if (success) {
      item.printedOn = printer;
    }
    notifyListeners();
  }

  Future<void> openReceivedFolder() async {
    try {
      final dir = await _serverService.getUploadDirectory();
      final path = dir.path;

      if (Platform.isLinux) {
        await Process.run('xdg-open', [path]);
      } else if (Platform.isWindows) {
        await Process.run('explorer', [path]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [path]);
      }
    } catch (e) {
      _logger.log('Erro ao abrir pasta de recebidos: $e', isError: true);
    }
  }

  Future<void> openFile(String filePath) async {
    try {
      if (!await File(filePath).exists()) {
        _logger.log('Arquivo recebido não encontrado: $filePath',
            isError: true);
        return;
      }

      if (Platform.isAndroid) {
        final result = await OpenFilex.open(filePath);
        if (result.type != ResultType.done) {
          _logger.log(
            'Não foi possível abrir o arquivo no Android: ${result.message}',
            isError: true,
          );
        }
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [filePath]);
      } else if (Platform.isWindows) {
        await Process.run('explorer', [filePath]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [filePath]);
      }
    } catch (e) {
      _logger.log('Erro ao abrir arquivo: $e', isError: true);
    }
  }

  Future<void> testPrint() async {
    if (_selectedPrinter.isEmpty) {
      _logger.log('Nenhuma impressora selecionada para teste.', isError: true);
      return;
    }

    _logger.log('Enviando página de teste para: "$selectedPrinter"...');
    final tempDir = Directory.systemTemp;
    final testFile = File(
        '${tempDir.path}/teste_impressione_${DateTime.now().millisecondsSinceEpoch}.txt');
    await testFile.writeAsString('========================================\n'
        '     TESTE DE IMPRESSÃO - IMPRESSIONE   \n'
        '========================================\n\n'
        'Dispositivo: $alias\n'
        'Data/Hora: ${DateTime.now()}\n'
        'Impressora: $selectedPrinter\n'
        'Modo: ${_isolateFromLocalSend ? "Isolado (Exclusivo Impressione)" : "Compatível LocalSend"}\n\n'
        'Se você está lendo este documento, a impressão\n'
        'direta do Impressione está funcionando perfeitamente!\n'
        '========================================\n');

    await _printService.printFile(
      testFile,
      printerName: _selectedPrinter,
      deleteAfterPrint: true,
      direct: _directPrint,
    );
  }

  Future<void> rescanNetwork() async {
    _logger.log('Atualizando lista de dispositivos na rede...');
    await _discoveryService.sendBeacon(announce: true);
    await _discoveryService.sweepSubnet();
  }

  @override
  void dispose() {
    _devicesSub?.cancel();
    _receivedSub?.cancel();
    _shareIntentSub?.cancel();
    _purchaseSubscription?.cancel();
    _discoveryService.dispose();
    _serverService.stop();
    _ippServerService.stop();
    super.dispose();
  }
}
