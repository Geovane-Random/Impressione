// SPDX-License-Identifier: Apache-2.0
// Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
// HTTP upload client compatible with LocalSend Protocol v2 (Apache 2.0), adapted
// for remote print job submission in Impressione 1.5.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import '../core/utils/logger_service.dart';
import '../data/models/device_model.dart';
import '../data/models/print_job_options.dart';

typedef ProgressCallback = void Function(double progress, String status);
typedef TransferStatusLocalizer = String Function(
  TransferStatusKey key, {
  String? fileName,
  int? percent,
});

enum TransferStatusKey {
  starting,
  awaitingApproval,
  handshakeFailed,
  sendingFile,
  completed,
  failed,
}

class ClientTransferService {
  static final ClientTransferService _instance =
      ClientTransferService._internal();
  factory ClientTransferService() => _instance;
  ClientTransferService._internal();

  final LoggerService _logger = LoggerService();

  Future<bool> sendFiles({
    required DeviceModel target,
    required List<File> files,
    required DeviceModel self,
    required TransferStatusLocalizer localizeStatus,
    PrintJobOptions printOptions = const PrintJobOptions(),
    ProgressCallback? onProgress,
  }) async {
    if (files.isEmpty) {
      _logger.log('Nenhum arquivo selecionado para envio.', isError: true);
      return false;
    }

    _logger.log(
        'Iniciando envio de ${files.length} arquivo(s) para "${target.alias}" (${target.baseUrl})...');
    onProgress?.call(0.0, localizeStatus(TransferStatusKey.starting));

    final client = http.Client();
    try {
      // 1. Preparar metadados dos arquivos
      final filesMap = <String, Map<String, dynamic>>{};
      final fileMapById = <String, File>{};

      for (int i = 0; i < files.length; i++) {
        final f = files[i];
        final id = 'file_$i';
        final fileName = p.basename(f.path);
        final size = await f.length();
        final mimeType = lookupMimeType(f.path) ?? 'application/octet-stream';

        filesMap[id] = {
          'id': id,
          'fileName': fileName,
          'size': size,
          'fileType': mimeType,
          'sha256': '',
        };
        fileMapById[id] = f;
      }

      // 2. Handshake /prepare-upload
      final prepareUrl =
          Uri.parse('${target.baseUrl}/api/localsend/v2/prepare-upload');
      final preparePayload = jsonEncode({
        'info': {
          'alias': self.alias,
          'version': self.version,
          'deviceModel': self.deviceModel,
          'deviceType': self.deviceType,
          'fingerprint': self.fingerprint,
          'port': self.port,
          'protocol': self.protocol,
          'download': false,
          'is_impressione': self.isImpressione,
          'signature': self.signature,
        },
        'is_impressione': self.isImpressione,
        'signature': self.signature,
        'files': filesMap,
        'print_options': printOptions.toJson(),
      });

      onProgress?.call(
        0.1,
        localizeStatus(TransferStatusKey.awaitingApproval),
      );
      final prepareResponse = await client.post(
        prepareUrl,
        headers: {'Content-Type': 'application/json'},
        body: preparePayload,
      );

      if (prepareResponse.statusCode != 200) {
        _logger.log(
            'Handshake rejeitado pelo nó remoto: ${prepareResponse.statusCode} - ${prepareResponse.body}',
            isError: true);
        onProgress?.call(
          0.0,
          localizeStatus(TransferStatusKey.handshakeFailed),
        );
        return false;
      }

      final prepareData =
          jsonDecode(prepareResponse.body) as Map<String, dynamic>;
      final sessionId = prepareData['sessionId'] as String;
      final tokens =
          (prepareData['files'] as Map<String, dynamic>).cast<String, String>();

      _logger.log('✓ Handshake aceito. ID da sessão: $sessionId');

      // 3. Envio sequencial dos arquivos
      int totalFiles = files.length;
      int completedFiles = 0;

      for (final entry in fileMapById.entries) {
        final fileId = entry.key;
        final file = entry.value;
        final token = tokens[fileId];

        if (token == null) {
          _logger.log('Token não retornado para o arquivo $fileId',
              isError: true);
          continue;
        }

        final fileName = p.basename(file.path);
        final uploadUrl = Uri.parse(
          '${target.baseUrl}/api/localsend/v2/upload?sessionId=$sessionId&fileId=$fileId&token=$token',
        );

        final fileSize = await file.length();
        _logger.log(
            'Enviando "$fileName" (${(fileSize / 1024).toStringAsFixed(1)} KB)...');

        final request = http.StreamedRequest('POST', uploadUrl);
        request.headers['Content-Type'] = 'application/octet-stream';
        request.contentLength = fileSize;

        final fileStream = file.openRead();
        int bytesSent = 0;

        final stream = fileStream.transform(
          StreamTransformer.fromHandlers(
            handleData: (List<int> data, EventSink<List<int>> sink) {
              bytesSent += data.length;
              final fileProgress = fileSize > 0 ? bytesSent / fileSize : 1.0;
              final overallProgress =
                  (completedFiles + fileProgress) / totalFiles;
              onProgress?.call(
                overallProgress,
                localizeStatus(
                  TransferStatusKey.sendingFile,
                  fileName: fileName,
                  percent: (fileProgress * 100).toInt(),
                ),
              );
              sink.add(data);
            },
          ),
        );

        stream.listen(
          request.sink.add,
          onDone: request.sink.close,
          onError: request.sink.addError,
          cancelOnError: true,
        );

        final response = await client.send(request);
        if (response.statusCode != 200) {
          final resBody = await response.stream.bytesToString();
          _logger.log(
              'Erro ao enviar "$fileName": ${response.statusCode} - $resBody',
              isError: true);
          return false;
        }

        completedFiles++;
        _logger.log('✓ "$fileName" enviado com sucesso!');
      }

      onProgress?.call(1.0, localizeStatus(TransferStatusKey.completed));
      _logger.log(
          '🎉 Todos os arquivos enviados com sucesso para "${target.alias}"!');
      return true;
    } catch (e, stack) {
      _logger.log('Erro durante envio de arquivos: $e', isError: true);
      // ignore: avoid_print
      print(stack);
      onProgress?.call(0.0, localizeStatus(TransferStatusKey.failed));
      return false;
    } finally {
      client.close();
    }
  }
}
