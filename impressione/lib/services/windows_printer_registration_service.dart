import 'dart:convert';
import 'dart:io';

import 'ipp_server_service.dart';

class WindowsPrinterRegistrationService {
  static bool get isSupported => Platform.isWindows;

  Future<void> setEnabled(bool enabled) async {
    if (!isSupported) {
      throw UnsupportedError(
          'A fila IPP do Impressione só pode ser registrada no Windows.');
    }

    final commandScript = _registrationScript(enabled);
    final encodedCommand = base64Encode(_encodeUtf16Le(commandScript));
    final elevationScript = '''
\$ErrorActionPreference = 'Stop'
try {
  \$child = Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile -ExecutionPolicy Bypass -EncodedCommand $encodedCommand'
  exit \$child.ExitCode
} catch {
  [Console]::Error.WriteLine(\$_.Exception.Message)
  exit 1
}
''';

    final result = await Process.run(
      'powershell.exe',
      ['-NoProfile', '-Command', elevationScript],
    );
    if (result.exitCode != 0) {
      final details = '${result.stderr}'.trim().isNotEmpty
          ? '${result.stderr}'.trim()
          : '${result.stdout}'.trim();
      throw StateError(
        'Não foi possível ${enabled ? "instalar" : "remover"} a fila '
        'de impressão do Impressione${details.isEmpty ? '' : ': $details'}',
      );
    }
  }

  String _registrationScript(bool enabled) {
    const queueName = IppServerService.printerName;
    const ippUrl = IppServerService.printerUrl;
    const ownershipTag = 'Impressione managed printer queue';
    final action = enabled
        ? '''
\$existing = Get-Printer -Name '$queueName' -ErrorAction SilentlyContinue
if (\$null -eq \$existing) {
  Add-Printer -Name '$queueName' -IppURL '$ippUrl' -Comment '$ownershipTag' -ErrorAction Stop
} elseif (\$existing.Comment -ne '$ownershipTag') {
  throw 'Já existe uma impressora com o nome reservado do Impressione.'
}
'''
        : '''
\$existing = Get-Printer -Name '$queueName' -ErrorAction SilentlyContinue
if (\$null -ne \$existing) {
  if (\$existing.Comment -ne '$ownershipTag') {
    throw 'A impressora com o nome reservado não pertence ao Impressione.'
  }
  Remove-Printer -Name '$queueName' -ErrorAction Stop
}
''';

    return '''
\$ErrorActionPreference = 'Stop'
try {
$action
  exit 0
} catch {
  Write-Error \$_.Exception.Message
  exit 1
}
''';
  }

  List<int> _encodeUtf16Le(String value) => [
        for (final codeUnit in value.codeUnits) ...[
          codeUnit & 0xff,
          codeUnit >> 8,
        ],
      ];
}
