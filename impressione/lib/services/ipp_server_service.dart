import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../core/utils/logger_service.dart';
import 'ipp_protocol.dart';

typedef IppPrintJobHandler = Future<void> Function(
  String jobName,
  Stream<List<int>> document,
  int documentSize,
);

class IppServerService {
  static const int port = 53328;
  static const String printerName = 'Impressione (Fila local)';
  static const String printerUrl = 'http://127.0.0.1:$port/ipp/print';
  static const String printerUri = 'ipp://127.0.0.1:$port/ipp/print';
  static const int _maxHeaderSize = 1024 * 1024;
  static const int _maxRequestSize = 1024 * 1024 * 1024;

  final LoggerService _logger = LoggerService();
  HttpServer? _server;
  IppPrintJobHandler? _onPrintJob;
  int _nextJobId = 1;
  final Map<int, _IppJob> _jobs = {};

  bool get isRunning => _server != null;

  Future<void> start(IppPrintJobHandler onPrintJob) async {
    if (_server != null) return;
    final server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, port, shared: true);
    _onPrintJob = onPrintJob;
    _server = server;
    server.listen(
      (request) => unawaited(_handleRequest(request)),
      onError: (Object error) {
        _logger.log('Erro no servidor IPP local: $error', isError: true);
      },
    );
    _logger.log('Fila IPP local disponível em $printerUrl.');
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    _onPrintJob = null;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    Directory? scratchDirectory;
    var responseStarted = false;
    try {
      if (request.method != 'POST' || request.uri.path != '/ipp/print') {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      if (request.headers.contentType?.mimeType != 'application/ipp') {
        request.response.statusCode = HttpStatus.unsupportedMediaType;
        await request.response.close();
        return;
      }
      if (request.contentLength > _maxRequestSize) {
        request.response.statusCode = HttpStatus.requestEntityTooLarge;
        await request.response.close();
        return;
      }

      scratchDirectory =
          await Directory.systemTemp.createTemp('impressione_ipp_');
      final requestFile = File(p.join(scratchDirectory.path, 'request.ipp'));
      final requestSink = requestFile.openWrite();
      await requestSink.addStream(request);
      await requestSink.flush();
      await requestSink.close();

      final requestSize = await requestFile.length();
      final headerBytes = await requestFile
          .openRead(0, math.min(requestSize, _maxHeaderSize))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      final ippRequest = IppRequest.tryParseHeader(headerBytes.takeBytes());
      if (ippRequest == null) {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
        return;
      }

      final Uint8List response;
      switch (ippRequest.operationId) {
        case 0x0002:
          response = await _handlePrintJob(
            ippRequest,
            requestFile,
            requestSize,
          );
          break;
        case 0x0004:
          response = IppResponse.error(ippRequest, 0x0000);
          break;
        case 0x0008:
          response = IppResponse.error(ippRequest, 0x0406);
          break;
        case 0x0009:
          final jobId = ippRequest.integerAttribute('job-id');
          final job = jobId == null ? null : _jobs[jobId];
          response = job == null
              ? IppResponse.error(ippRequest, 0x0406)
              : IppResponse.jobAttributes(
                  ippRequest,
                  jobId: job.id,
                  jobUri: job.uri,
                  jobName: job.name,
                  jobState: job.state,
                  printerUri: printerUri,
                );
          break;
        case 0x000a:
          response = IppResponse.error(ippRequest, 0x0000);
          break;
        case 0x000b:
          response = IppResponse.printerAttributes(
            ippRequest,
            printerUri: printerUri,
          );
          break;
        default:
          response = IppResponse.error(ippRequest, 0x0501);
      }
      responseStarted = true;
      await _writeIppResponse(request, response);
    } on FormatException catch (error) {
      _logger.log('Requisição IPP inválida: $error', isError: true);
      if (!responseStarted) {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
      }
    } catch (error, stack) {
      _logger.log('Falha ao processar trabalho IPP: $error', isError: true);
      // ignore: avoid_print
      print(stack);
      if (!responseStarted) {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      }
    } finally {
      if (scratchDirectory != null && await scratchDirectory.exists()) {
        await scratchDirectory.delete(recursive: true);
      }
    }
  }

  Future<Uint8List> _handlePrintJob(
    IppRequest request,
    File requestFile,
    int requestSize,
  ) async {
    final documentFormat = request.stringAttribute('document-format');
    if (documentFormat != null &&
        !{'application/pdf', 'application/octet-stream'}
            .contains(documentFormat.toLowerCase())) {
      return IppResponse.error(request, 0x040a);
    }

    final documentSize = requestSize - request.documentOffset;
    if (documentSize <= 0) {
      return IppResponse.error(request, 0x0400);
    }
    final pdfHeader = await requestFile
        .openRead(request.documentOffset, request.documentOffset + 5)
        .fold<List<int>>([], (bytes, chunk) => bytes..addAll(chunk));
    if (pdfHeader.length < 5 ||
        !utf8.decode(pdfHeader, allowMalformed: true).startsWith('%PDF-')) {
      return IppResponse.error(request, 0x040a);
    }

    final jobName = request.stringAttribute('job-name')?.trim();
    var safeJobName = p
        .basename(
          jobName == null || jobName.isEmpty
              ? 'Documento de impressão'
              : jobName,
        )
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    if (p.extension(safeJobName).toLowerCase() != '.pdf') {
      safeJobName = '${p.basenameWithoutExtension(safeJobName)}.pdf';
    }
    final jobId = _nextJobId++;
    final onPrintJob = _onPrintJob;
    if (onPrintJob == null) {
      throw StateError('O servidor IPP ainda não está pronto.');
    }
    await onPrintJob(
      safeJobName,
      requestFile.openRead(request.documentOffset),
      documentSize,
    );
    final jobUri = '$printerUri/$jobId';
    _jobs[jobId] = _IppJob(jobId, jobUri, safeJobName, 9);
    if (_jobs.length > 100) {
      _jobs.remove(_jobs.keys.first);
    }

    return IppResponse.printJobAccepted(
      request,
      jobId: jobId,
      jobUri: jobUri,
      jobName: safeJobName,
    );
  }

  Future<void> _writeIppResponse(
      HttpRequest request, Uint8List response) async {
    request.response.statusCode = HttpStatus.ok;
    request.response.headers.contentType = ContentType('application', 'ipp');
    request.response.add(response);
    await request.response.close();
  }
}

class _IppJob {
  final int id;
  final String uri;
  final String name;
  final int state;

  const _IppJob(this.id, this.uri, this.name, this.state);
}
