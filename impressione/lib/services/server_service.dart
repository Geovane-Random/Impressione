// SPDX-License-Identifier: Apache-2.0
// Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
// HTTP server compatible with LocalSend Protocol v2 (Apache 2.0), adapted
// for local-network print job reception and dispatch in Impressione 1.5.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/constants/network_constants.dart';
import '../core/utils/logger_service.dart';
import '../data/models/device_model.dart';
import '../data/models/print_job_options.dart';
import '../data/models/received_file.dart';
import '../data/models/transfer_session.dart';
import 'print_service.dart';

class ServerService {
  static final ServerService _instance = ServerService._internal();
  factory ServerService() => _instance;
  ServerService._internal();

  final LoggerService _logger = LoggerService();
  final PrintService _printService = PrintService();

  HttpServer? _server;
  int _port = NetworkConstants.impressionePort;
  bool _isRunning = false;
  bool _isolatedMode = true;

  final Map<String, TransferSession> _activeSessions = {};
  final List<ReceivedFile> _receivedFiles = [];
  final StreamController<List<ReceivedFile>> _receivedController =
      StreamController<List<ReceivedFile>>.broadcast();

  DeviceModel Function()? _selfInfoProvider;
  bool autoPrint = true;
  bool directPrint = true;
  bool deleteAfterPrint =
      false; // Preserva arquivos recebidos por padrão para visualização
  String selectedPrinter = '';

  bool get isRunning => _isRunning;
  int get port => _port;
  bool get isolatedMode => _isolatedMode;
  List<ReceivedFile> get receivedFiles => List.unmodifiable(_receivedFiles);
  Stream<List<ReceivedFile>> get receivedFilesStream =>
      _receivedController.stream;

  Future<void> acceptIppPrintJob({
    required String fileName,
    required Stream<List<int>> document,
    required int documentSize,
  }) async {
    final tempDir = await getUploadDirectory();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final sanitizedName =
        p.basename(fileName).replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final targetFile =
        File(p.join(tempDir.path, 'ipp_${timestamp}_$sanitizedName'));
    final sink = targetFile.openWrite();
    try {
      await sink.addStream(document);
      await sink.flush();
    } catch (error) {
      await sink.close();
      if (await targetFile.exists()) await targetFile.delete();
      rethrow;
    }
    await sink.close();

    final actualSize = await targetFile.length();
    if (actualSize != documentSize) {
      await targetFile.delete();
      throw StateError(
        'Tamanho do documento IPP divergente: esperado $documentSize, recebido $actualSize.',
      );
    }

    final receivedItem = ReceivedFile(
      id: 'ipp_$timestamp',
      fileName: sanitizedName,
      filePath: targetFile.path,
      size: actualSize,
      senderAlias: 'Impressão do Windows',
    );
    _registerReceivedFile(receivedItem, targetFile);
  }

  void setSelfInfoProvider(DeviceModel Function() provider) {
    _selfInfoProvider = provider;
  }

  void setIsolatedMode(bool isolated) {
    _isolatedMode = isolated;
  }

  Future<bool> start() async {
    if (_isRunning) return true;

    final ports = _isolatedMode
        ? NetworkConstants.impressioneFallbackPorts
        : NetworkConstants.localSendFallbackPorts;

    for (final testPort in ports) {
      try {
        _server = await HttpServer.bind(
          InternetAddress.anyIPv4,
          testPort,
          shared: true,
        );
        _port = testPort;
        _isRunning = true;
        break;
      } catch (_) {
        _logger.log('Porta $testPort ocupada. Tentando próxima porta...');
      }
    }

    if (_server == null) {
      _logger.log(
          'Falha ao vincular servidor HTTP em nenhuma das portas configuradas!',
          isError: true);
      return false;
    }

    final modeLabel =
        _isolatedMode ? 'Isolado (Impressione)' : 'Compatível LocalSend';
    _logger.log('✓ Servidor Impressione ativo na porta $_port [$modeLabel].');

    _server!.listen((HttpRequest request) {
      _handleRequest(request);
    });

    return true;
  }

  Future<void> stop() async {
    // Sem guard: sempre limpa o estado, independente do flag _isRunning.
    // Garante que o singleton não fique em estado inconsistente após
    // Hot Restart ou falha de socket.
    try {
      await _server?.close(force: true);
    } catch (_) {
      // Socket pode já estar fechado; ignora.
    }
    _server = null;
    _isRunning = false;
    _logger.log('Servidor HTTP encerrado.');
  }

  Future<void> _handleRequest(HttpRequest req) async {
    // Cabeçalhos CORS
    req.response.headers.set('Access-Control-Allow-Origin', '*');
    req.response.headers
        .set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    req.response.headers.set('Access-Control-Allow-Headers', '*');

    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.ok;
      await req.response.close();
      return;
    }

    final path = req.uri.path;
    final method = req.method;

    try {
      if (method == 'GET' &&
          (path == '/api/localsend/v2/info' ||
              path == '/api/localsend/v1/info' ||
              path == '/api/impressione/v1/info')) {
        await _handleGetInfo(req);
      } else if (method == 'POST' &&
          (path == '/api/localsend/v2/register' ||
              path == '/api/impressione/v1/register')) {
        await _handleRegister(req);
      } else if (method == 'POST' &&
          (path == '/api/localsend/v2/prepare-upload' ||
              path == '/api/impressione/v1/prepare-upload')) {
        await _handlePrepareUpload(req);
      } else if (method == 'POST' &&
          (path == '/api/localsend/v2/upload' ||
              path == '/api/impressione/v1/upload')) {
        await _handleUpload(req);
      } else if (method == 'POST' &&
          (path == '/api/localsend/v2/cancel' ||
              path == '/api/impressione/v1/cancel')) {
        await _handleCancel(req);
      } else if (method == 'GET' && path == '/printers') {
        await _handleLegacyPrinters(req);
      } else if (method == 'POST' && path == '/print') {
        await _handleLegacyPrint(req);
      } else {
        req.response.statusCode = HttpStatus.notFound;
        req.response.write(jsonEncode({'error': 'Rota não encontrada: $path'}));
        await req.response.close();
      }
    } catch (e, stack) {
      _logger.log('Erro ao processar requisição [$method $path]: $e',
          isError: true);
      // ignore: avoid_print
      print(stack);
      try {
        req.response.statusCode = HttpStatus.internalServerError;
        req.response.write(jsonEncode({'error': e.toString()}));
        await req.response.close();
      } catch (_) {}
    }
  }

  Future<void> _handleGetInfo(HttpRequest req) async {
    final self = _selfInfoProvider != null ? _selfInfoProvider!() : null;
    final printers = await _printService.getAvailablePrinters();

    final info = {
      'alias': self?.alias ?? 'Impressione Device',
      'version': NetworkConstants.protocolVersion,
      'deviceModel': Platform.operatingSystem,
      'deviceType': 'desktop',
      'fingerprint': self?.fingerprint ?? '',
      'port': _port,
      'protocol': 'http',
      'download': false,
      'announce': false,
      'is_impressione': true,
      'signature': NetworkConstants.impressioneSignature,
      'printers': printers.map((p) => p.name).toList(),
      'default_printer': selectedPrinter.isNotEmpty
          ? selectedPrinter
          : (printers.isNotEmpty ? printers.first.name : ''),
      'auto_print': autoPrint,
    };

    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(info));
    await req.response.close();
  }

  Future<void> _handleRegister(HttpRequest req) async {
    final body = await utf8.decodeStream(req);
    if (body.isNotEmpty) {
      _logger.log('Registro recebido de nó da rede: $body');
    }
    req.response.headers.contentType = ContentType.json;
    req.response.write('{}');
    await req.response.close();
  }

  Future<void> _handlePrepareUpload(HttpRequest req) async {
    final body = await utf8.decodeStream(req);
    final json = jsonDecode(body) as Map<String, dynamic>;

    final info = json['info'] as Map<String, dynamic>? ?? {};
    final filesRaw = json['files'] as Map<String, dynamic>? ?? {};
    final printOptions = PrintJobOptions.fromJson(
      json['print_options'] as Map<String, dynamic>?,
    );

    // Em modo isolado, verifica se o remetente é Impressione
    if (_isolatedMode) {
      final isImp = json['is_impressione'] == true ||
          info['is_impressione'] == true ||
          info['signature'] == NetworkConstants.impressioneSignature;
      if (!isImp) {
        _logger.log(
            'Conexão recusada: remetente não é Impressione e o Modo Isolado está ATIVO.',
            isError: true);
        req.response.statusCode = HttpStatus.forbidden;
        req.response.write(jsonEncode({
          'error': 'Apenas nós Impressione são permitidos neste servidor.'
        }));
        await req.response.close();
        return;
      }
    }

    final sessionId = md5
        .convert(utf8.encode(
            '${DateTime.now().microsecondsSinceEpoch}-${info['alias']}'))
        .toString();
    final fileTokens = <String, String>{};
    final sessionFiles = <String, FileMetadata>{};

    filesRaw.forEach((fileId, metaRaw) {
      final token = md5
          .convert(utf8.encode(
              '$sessionId-$fileId-${DateTime.now().microsecondsSinceEpoch}'))
          .toString();
      fileTokens[fileId] = token;
      sessionFiles[fileId] = FileMetadata.fromJson(
        fileId,
        metaRaw as Map<String, dynamic>,
        token,
      );
    });

    final session = TransferSession(
      sessionId: sessionId,
      peerInfo: info,
      files: sessionFiles,
      printOptions: printOptions,
    );
    _activeSessions[sessionId] = session;

    final peerAlias = info['alias'] ?? 'Dispositivo remoto';
    _logger.log(
        'Handshake aceito de "$peerAlias" (${sessionFiles.length} arquivo(s)).');

    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode({
      'sessionId': sessionId,
      'files': fileTokens,
    }));
    await req.response.close();
  }

  Future<void> _handleUpload(HttpRequest req) async {
    final sessionId = req.uri.queryParameters['sessionId'];
    final fileId = req.uri.queryParameters['fileId'];
    final token = req.uri.queryParameters['token'];

    if (sessionId == null || fileId == null || token == null) {
      req.response.statusCode = HttpStatus.badRequest;
      req.response.write(jsonEncode(
          {'error': 'Parâmetros sessionId, fileId ou token ausentes.'}));
      await req.response.close();
      return;
    }

    final session = _activeSessions[sessionId];
    if (session == null) {
      req.response.statusCode = HttpStatus.forbidden;
      req.response.write(jsonEncode(
          {'error': 'Sessão de upload não encontrada ou expirada.'}));
      await req.response.close();
      return;
    }

    final fileMeta = session.files[fileId];
    if (fileMeta == null || fileMeta.token != token) {
      req.response.statusCode = HttpStatus.forbidden;
      req.response.write(
          jsonEncode({'error': 'Token de arquivo inválido para esta sessão.'}));
      await req.response.close();
      return;
    }

    final tempDir = await getUploadDirectory();
    final sanitizedName =
        p.basename(fileMeta.fileName).replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final targetPath = p.join(tempDir.path,
        '${DateTime.now().millisecondsSinceEpoch}_$sanitizedName');
    final targetFile = File(targetPath);

    _logger.log(
        'Recebendo arquivo: "${fileMeta.fileName}" (${(fileMeta.size / 1024).toStringAsFixed(1)} KB)...');

    // Streaming de chunks diretamente para o disco
    final sink = targetFile.openWrite();
    await for (final chunk in req) {
      sink.add(chunk);
    }
    await sink.flush();
    await sink.close();

    fileMeta.savedPath = targetPath;
    _logger.log('✓ Arquivo recebido com sucesso: $sanitizedName');

    final peerAlias =
        session.peerInfo['alias'] as String? ?? 'Dispositivo Remoto';
    final receivedItem = ReceivedFile(
      id: fileId,
      fileName: fileMeta.fileName,
      filePath: targetPath,
      size: fileMeta.size,
      senderAlias: peerAlias,
      printed: false,
      printOptions: session.printOptions,
    );

    _registerReceivedFile(receivedItem, targetFile);

    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode({'status': 'ok'}));
    await req.response.close();
  }

  void _registerReceivedFile(ReceivedFile item, File file) {
    _receivedFiles.insert(0, item);
    _receivedController.add(List.unmodifiable(_receivedFiles));
    if (autoPrint) unawaited(_dispatchReceivedFile(item, file));
  }

  Future<void> _dispatchReceivedFile(ReceivedFile item, File file) async {
    _logger.log(
        'Impressão automática ATIVADA. Despachando "${item.fileName}" para impressão...');
    final success = await _printService.printFile(
      file,
      printerName: selectedPrinter,
      direct: directPrint,
      printOptions: item.printOptions,
      deleteAfterPrint: deleteAfterPrint,
    );
    item.printed = success;
    item.printedOn = success ? selectedPrinter : null;
    _receivedController.add(List.unmodifiable(_receivedFiles));
  }

  Future<void> _handleCancel(HttpRequest req) async {
    final sessionId = req.uri.queryParameters['sessionId'];
    if (sessionId != null && _activeSessions.containsKey(sessionId)) {
      _activeSessions[sessionId]!.status = SessionStatus.cancelled;
      _activeSessions.remove(sessionId);
      _logger.log('Sessão $sessionId cancelada pelo remetente.');
    }
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode({'status': 'cancelled'}));
    await req.response.close();
  }

  Future<void> _handleLegacyPrinters(HttpRequest req) async {
    final printers = await _printService.getAvailablePrinters();
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode({
      'printers': printers.map((p) => p.name).toList(),
      'default': selectedPrinter.isNotEmpty
          ? selectedPrinter
          : (printers.isNotEmpty ? printers.first.name : ''),
    }));
    await req.response.close();
  }

  Future<void> _handleLegacyPrint(HttpRequest req) async {
    final tempDir = await getUploadDirectory();
    final targetPath = p.join(tempDir.path,
        'legacy_print_${DateTime.now().millisecondsSinceEpoch}.pdf');
    final targetFile = File(targetPath);

    final sink = targetFile.openWrite();
    await for (final chunk in req) {
      sink.add(chunk);
    }
    await sink.flush();
    await sink.close();

    final success = await _printService.printFile(
      targetFile,
      printerName: selectedPrinter,
      direct: directPrint,
      deleteAfterPrint: deleteAfterPrint,
    );

    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode({'success': success}));
    await req.response.close();
  }

  Future<Directory> getUploadDirectory() async {
    final baseDir = await getTemporaryDirectory();
    final uploadDir = Directory(p.join(baseDir.path, 'impressione_recebidos'));
    if (!await uploadDir.exists()) {
      await uploadDir.create(recursive: true);
    }
    return uploadDir;
  }
}
