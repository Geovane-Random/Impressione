import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:impressione/services/ipp_protocol.dart';
import 'package:impressione/services/ipp_server_service.dart';

void main() {
  test('IPP parser reads print attributes and locates the document body', () {
    final requestBytes = _printJobRequest();
    final request = IppRequest.tryParseHeader(requestBytes);

    expect(request, isNotNull);
    expect(request!.operationId, 0x0002);
    expect(request.requestId, 42);
    expect(request.stringAttribute('document-format'), 'application/pdf');
    expect(request.stringAttribute('job-name'), 'report.pdf');
    expect(request.documentOffset, lessThan(requestBytes.length));
    expect(
      utf8.decode(requestBytes.sublist(request.documentOffset)),
      startsWith('%PDF-'),
    );
  });

  test('IPP parser waits for an incomplete attribute instead of accepting it',
      () {
    final requestBytes = _printJobRequest();
    final truncated = Uint8List.fromList(requestBytes.sublist(0, 14));

    expect(IppRequest.tryParseHeader(truncated), isNull);
  });

  test('IPP print response echoes the request id and job attributes', () {
    final request = IppRequest.tryParseHeader(_printJobRequest())!;
    final response = IppResponse.printJobAccepted(
      request,
      jobId: 7,
      jobUri: 'ipp://127.0.0.1/ipp/print/7',
      jobName: 'report.pdf',
    );
    final parsedResponse = IppRequest.tryParseHeader(response);

    expect(response[2], 0);
    expect(response[3], 0);
    expect(parsedResponse!.requestId, 42);
    expect(parsedResponse.integerAttribute('job-id'), 7);
    expect(parsedResponse.integerAttribute('job-state'), 9);
    expect(parsedResponse.stringAttribute('job-name'), 'report.pdf');
  });

  test('local IPP server streams the PDF body to its print handler', () async {
    final service = IppServerService();
    final received = Completer<(String, List<int>, int)>();
    await service.start((name, document, size) async {
      final bytes = await document.fold<List<int>>(
        [],
        (result, chunk) => result..addAll(chunk),
      );
      received.complete((name, bytes, size));
    });
    addTearDown(service.stop);

    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final request =
        await client.postUrl(Uri.parse(IppServerService.printerUrl));
    request.headers.contentType = ContentType('application', 'ipp');
    request.add(_printJobRequest());
    final response = await request.close();
    final responseBytes = await response.fold<List<int>>(
      [],
      (result, chunk) => result..addAll(chunk),
    );
    final (name, document, size) = await received.future;

    expect(response.statusCode, HttpStatus.ok);
    expect(response.headers.contentType?.mimeType, 'application/ipp');
    expect(name, 'report.pdf');
    expect(utf8.decode(document), '%PDF-1.7');
    expect(size, document.length);
    expect(responseBytes[2], 0);
    expect(responseBytes[3], 0);
    final ippResponse =
        IppRequest.tryParseHeader(Uint8List.fromList(responseBytes));
    expect(ippResponse?.integerAttribute('job-state'), 9);

    final attributesRequest =
        await client.postUrl(Uri.parse(IppServerService.printerUrl));
    attributesRequest.headers.contentType = ContentType('application', 'ipp');
    attributesRequest.add(_getJobAttributesRequest(1));
    final attributesResponse = await attributesRequest.close();
    final attributesBytes = await attributesResponse.fold<List<int>>(
      [],
      (result, chunk) => result..addAll(chunk),
    );
    final jobAttributes =
        IppRequest.tryParseHeader(Uint8List.fromList(attributesBytes));
    expect(attributesResponse.statusCode, HttpStatus.ok);
    expect(jobAttributes?.integerAttribute('job-id'), 1);
    expect(jobAttributes?.integerAttribute('job-state'), 9);
    expect(jobAttributes?.stringAttribute('job-name'), 'report.pdf');
  });

  test('local IPP server adds a PDF extension to extensionless jobs', () async {
    final service = IppServerService();
    final receivedName = Completer<String>();
    await service.start((name, document, size) async {
      await document.drain<void>();
      receivedName.complete(name);
    });
    addTearDown(service.stop);

    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final request =
        await client.postUrl(Uri.parse(IppServerService.printerUrl));
    request.headers.contentType = ContentType('application', 'ipp');
    request.add(_printJobRequest(jobName: 'Document'));
    final response = await request.close();
    await response.drain<void>();

    expect(response.statusCode, HttpStatus.ok);
    expect(await receivedName.future, 'Document.pdf');
  });
}

Uint8List _printJobRequest({String jobName = 'report.pdf'}) {
  final bytes = BytesBuilder()..add([2, 0, 0, 2, 0, 0, 0, 42, 0x01]);
  _addStringAttribute(bytes, 0x47, 'attributes-charset', 'utf-8');
  _addStringAttribute(bytes, 0x48, 'attributes-natural-language', 'en');
  _addStringAttribute(bytes, 0x49, 'document-format', 'application/pdf');
  bytes.addByte(0x02);
  _addStringAttribute(bytes, 0x42, 'job-name', jobName);
  bytes
    ..addByte(0x03)
    ..add(utf8.encode('%PDF-1.7'));
  return bytes.takeBytes();
}

Uint8List _getJobAttributesRequest(int jobId) {
  final bytes = BytesBuilder()..add([2, 0, 0, 9, 0, 0, 0, 43, 0x01]);
  _addStringAttribute(bytes, 0x47, 'attributes-charset', 'utf-8');
  _addStringAttribute(bytes, 0x48, 'attributes-natural-language', 'en');
  final name = utf8.encode('job-id');
  bytes
    ..addByte(0x02)
    ..addByte(0x21)
    ..add([name.length >> 8, name.length & 0xff])
    ..add(name)
    ..add([0, 4, 0, 0, 0, jobId, 0x03]);
  return bytes.takeBytes();
}

void _addStringAttribute(
  BytesBuilder bytes,
  int tag,
  String name,
  String value,
) {
  final nameBytes = utf8.encode(name);
  final valueBytes = utf8.encode(value);
  bytes
    ..addByte(tag)
    ..add([nameBytes.length >> 8, nameBytes.length & 0xff])
    ..add(nameBytes)
    ..add([valueBytes.length >> 8, valueBytes.length & 0xff])
    ..add(valueBytes);
}
