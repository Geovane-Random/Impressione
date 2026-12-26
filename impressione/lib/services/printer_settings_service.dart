import 'dart:io';

class PrinterSettingsService {
  static bool get isDesktopSupported =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<void> open() async {
    if (Platform.isWindows) {
      await _start('explorer.exe', ['ms-settings:printers']);
      return;
    }
    if (Platform.isMacOS) {
      await _start(
        'open',
        ['x-apple.systempreferences:com.apple.Print-Scan-Settings.extension'],
      );
      return;
    }
    if (Platform.isLinux) {
      await _openLinuxPrinterSettings();
      return;
    }
    throw UnsupportedError(
        'Configurações de impressoras não são suportadas nesta plataforma.');
  }

  Future<void> _openLinuxPrinterSettings() async {
    const candidates = [
      ('system-config-printer', <String>[]),
      ('gnome-control-center', ['printers']),
      ('kcmshell6', ['kcm_printer_manager']),
      ('kcmshell5', ['kcm_printer_manager']),
      ('mate-control-center', ['printers']),
    ];

    for (final (executable, arguments) in candidates) {
      try {
        await _start(executable, arguments);
        return;
      } on ProcessException {
        continue;
      }
    }

    try {
      await _start('xdg-open', ['http://localhost:631']);
    } on ProcessException {
      throw StateError(
        'Não foi encontrado um gerenciador de impressoras. '
        'Instale system-config-printer ou configure o CUPS manualmente.',
      );
    }
  }

  Future<void> _start(String executable, List<String> arguments) async {
    await Process.start(
      executable,
      arguments,
      mode: ProcessStartMode.detached,
    );
  }
}
