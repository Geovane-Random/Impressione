import 'dart:convert';
import 'dart:typed_data';

class IppAttribute {
  final int valueTag;
  final Uint8List value;

  const IppAttribute(this.valueTag, this.value);

  String get text {
    if ((valueTag == 0x35 || valueTag == 0x36) && value.length >= 4) {
      final languageLength = _uint16(value, 0);
      final textLengthOffset = 2 + languageLength;
      if (textLengthOffset + 2 <= value.length) {
        final textLength = _uint16(value, textLengthOffset);
        final textOffset = textLengthOffset + 2;
        if (textOffset + textLength <= value.length) {
          return utf8.decode(
            value.sublist(textOffset, textOffset + textLength),
            allowMalformed: true,
          );
        }
      }
    }
    return utf8.decode(value, allowMalformed: true);
  }
}

class IppRequest {
  final int versionMajor;
  final int versionMinor;
  final int operationId;
  final int requestId;
  final int documentOffset;
  final Map<String, List<IppAttribute>> attributes;

  const IppRequest({
    required this.versionMajor,
    required this.versionMinor,
    required this.operationId,
    required this.requestId,
    required this.documentOffset,
    required this.attributes,
  });

  String? stringAttribute(String name) => attributes[name]?.firstOrNull?.text;

  int? integerAttribute(String name) {
    final value = attributes[name]?.firstOrNull?.value;
    if (value == null || value.length != 4) return null;
    return _uint32(value, 0);
  }

  static IppRequest? tryParseHeader(Uint8List bytes) {
    if (bytes.length < 8) return null;

    final major = bytes[0];
    final minor = bytes[1];
    if (major != 1 && major != 2) {
      throw const FormatException('Versão IPP não suportada.');
    }

    final operationId = _uint16(bytes, 2);
    final requestId = _uint32(bytes, 4);
    final attributes = <String, List<IppAttribute>>{};
    String? previousName;
    var offset = 8;

    while (offset < bytes.length) {
      final valueTag = bytes[offset++];
      if (valueTag == 0x03) {
        return IppRequest(
          versionMajor: major,
          versionMinor: minor,
          operationId: operationId,
          requestId: requestId,
          documentOffset: offset,
          attributes: attributes,
        );
      }
      if (valueTag <= 0x0f) {
        previousName = null;
        continue;
      }

      if (offset + 2 > bytes.length) return null;
      final nameLength = _uint16(bytes, offset);
      offset += 2;
      if (offset + nameLength > bytes.length) return null;

      final name = nameLength == 0
          ? previousName
          : utf8.decode(
              bytes.sublist(offset, offset + nameLength),
              allowMalformed: true,
            );
      if (name == null || name.isEmpty) {
        throw const FormatException('Atributo IPP sem nome.');
      }
      if (nameLength > 0) {
        offset += nameLength;
      }
      previousName = name;

      if (offset + 2 > bytes.length) return null;
      final valueLength = _uint16(bytes, offset);
      offset += 2;
      if (offset + valueLength > bytes.length) return null;

      attributes.putIfAbsent(name, () => []).add(
            IppAttribute(
              valueTag,
              Uint8List.fromList(bytes.sublist(offset, offset + valueLength)),
            ),
          );
      offset += valueLength;
    }
    return null;
  }
}

class IppResponse {
  static Uint8List printerAttributes(
    IppRequest request, {
    required String printerUri,
  }) {
    final response = _IppResponse(request, 0x0000);
    response.operationAttributes();
    response.stringAttribute(
      0x04,
      'printer-uri-supported',
      0x45,
      printerUri,
    );
    response.stringAttribute(
      0x04,
      'uri-authentication-supported',
      0x44,
      'none',
    );
    response.stringAttribute(
      0x04,
      'uri-security-supported',
      0x44,
      'none',
    );
    response.stringAttribute(0x04, 'printer-name', 0x42, 'Impressione');
    response.stringAttribute(
      0x04,
      'printer-info',
      0x41,
      'Fila de impressão do Impressione',
    );
    response.stringAttribute(
      0x04,
      'printer-make-and-model',
      0x41,
      'Impressione IPP',
    );
    response.integerAttribute(0x04, 'printer-state', 0x23, 3);
    response.stringAttribute(0x04, 'printer-state-reasons', 0x44, 'none');
    response.booleanAttribute(0x04, 'printer-is-accepting-jobs', true);
    response.integerAttribute(0x04, 'queued-job-count', 0x21, 0);
    response.stringAttributes(
      0x04,
      'ipp-versions-supported',
      0x44,
      ['1.1', '2.0'],
    );
    response.integerAttributes(
      0x04,
      'operations-supported',
      0x23,
      [0x0002, 0x0004, 0x0009, 0x000a, 0x000b],
    );
    response.stringAttribute(
      0x04,
      'document-format-default',
      0x49,
      'application/pdf',
    );
    response.stringAttribute(
      0x04,
      'document-format-supported',
      0x49,
      'application/pdf',
    );
    response.stringAttribute(
      0x04,
      'printer-uuid',
      0x45,
      'urn:uuid:5e18fa8a-3d6b-4b44-8a6e-49d6a94f7542',
    );
    response.booleanAttribute(0x04, 'multiple-document-jobs-supported', false);
    return response.finish();
  }

  static Uint8List printJobAccepted(
    IppRequest request, {
    required int jobId,
    required String jobUri,
    required String jobName,
  }) {
    final response = _IppResponse(request, 0x0000);
    response.operationAttributes();
    response.integerAttribute(0x02, 'job-id', 0x21, jobId);
    response.stringAttribute(0x02, 'job-uri', 0x45, jobUri);
    response.integerAttribute(0x02, 'job-state', 0x23, 9);
    response.stringAttribute(0x02, 'job-state-reasons', 0x44, 'none');
    response.stringAttribute(0x02, 'job-name', 0x42, jobName);
    return response.finish();
  }

  static Uint8List jobAttributes(
    IppRequest request, {
    required int jobId,
    required String jobUri,
    required String jobName,
    required int jobState,
    required String printerUri,
  }) {
    final response = _IppResponse(request, 0x0000);
    response.operationAttributes();
    response.integerAttribute(0x02, 'job-id', 0x21, jobId);
    response.stringAttribute(0x02, 'job-uri', 0x45, jobUri);
    response.stringAttribute(0x02, 'job-printer-uri', 0x45, printerUri);
    response.integerAttribute(0x02, 'job-state', 0x23, jobState);
    response.stringAttribute(0x02, 'job-state-reasons', 0x44, 'none');
    response.stringAttribute(0x02, 'job-name', 0x42, jobName);
    return response.finish();
  }

  static Uint8List error(IppRequest request, int statusCode) {
    final response = _IppResponse(request, statusCode);
    response.operationAttributes();
    return response.finish();
  }
}

class _IppResponse {
  final IppRequest request;
  final int statusCode;
  final BytesBuilder _bytes = BytesBuilder(copy: false);
  int? _currentGroup;

  _IppResponse(this.request, this.statusCode) {
    _bytes.add([
      request.versionMajor,
      request.versionMinor,
      statusCode >> 8,
      statusCode & 0xff,
      ..._uint32Bytes(request.requestId),
    ]);
  }

  void operationAttributes() {
    stringAttribute(0x01, 'attributes-charset', 0x47, 'utf-8');
    stringAttribute(0x01, 'attributes-natural-language', 0x48, 'en');
  }

  void stringAttribute(int group, String name, int tag, String value) {
    _attribute(group, name, tag, utf8.encode(value));
  }

  void stringAttributes(
      int group, String name, int tag, Iterable<String> values) {
    for (final value in values) {
      _attribute(group, name, tag, utf8.encode(value));
    }
  }

  void integerAttribute(int group, String name, int tag, int value) {
    _attribute(group, name, tag, _uint32Bytes(value));
  }

  void integerAttributes(
      int group, String name, int tag, Iterable<int> values) {
    for (final value in values) {
      _attribute(group, name, tag, _uint32Bytes(value));
    }
  }

  void booleanAttribute(int group, String name, bool value) {
    _attribute(group, name, 0x22, [value ? 1 : 0]);
  }

  Uint8List finish() {
    _bytes.addByte(0x03);
    return _bytes.takeBytes();
  }

  void _attribute(int group, String name, int tag, List<int> value) {
    if (_currentGroup != group) {
      _bytes.addByte(group);
      _currentGroup = group;
      _lastAttributeName = null;
    }
    final encodedName =
        _lastAttributeName == name ? const <int>[] : utf8.encode(name);
    _bytes.addByte(tag);
    _addUint16(encodedName.length);
    _bytes.add(encodedName);
    _addUint16(value.length);
    _bytes.add(value);
    _lastAttributeName = name;
  }

  String? _lastAttributeName;

  void _addUint16(int value) {
    _bytes.add([value >> 8, value & 0xff]);
  }
}

int _uint16(Uint8List bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

int _uint32(Uint8List bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

List<int> _uint32Bytes(int value) => [
      (value >> 24) & 0xff,
      (value >> 16) & 0xff,
      (value >> 8) & 0xff,
      value & 0xff,
    ];
