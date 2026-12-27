import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AppSettings {
  final bool isolateFromLocalSend;
  final String? alias;
  final String? fingerprint;
  final String? selectedPrinter;
  final bool autoPrint;
  final bool directPrint;
  final bool deleteAfterPrint;
  final bool serverEnabled;
  final bool launchAtStartup;
  final bool windowsPrinterEnabled;
  final bool goldIconPurchased;
  final bool goldIconEnabled;

  const AppSettings({
    this.isolateFromLocalSend = true,
    this.alias,
    this.fingerprint,
    this.selectedPrinter,
    this.autoPrint = true,
    this.directPrint = true,
    this.deleteAfterPrint = false,
    this.serverEnabled = true,
    this.launchAtStartup = false,
    this.windowsPrinterEnabled = false,
    this.goldIconPurchased = false,
    this.goldIconEnabled = false,
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      isolateFromLocalSend: json['isolateFromLocalSend'] as bool? ?? true,
      alias: json['alias'] as String?,
      fingerprint: json['fingerprint'] as String?,
      selectedPrinter: json['selectedPrinter'] as String?,
      autoPrint: json['autoPrint'] as bool? ?? true,
      directPrint: json['directPrint'] as bool? ?? true,
      deleteAfterPrint: json['deleteAfterPrint'] as bool? ?? false,
      serverEnabled: json['serverEnabled'] as bool? ?? true,
      launchAtStartup: json['launchAtStartup'] as bool? ?? false,
      windowsPrinterEnabled: json['windowsPrinterEnabled'] as bool? ?? false,
      goldIconPurchased: json['goldIconPurchased'] as bool? ?? false,
      goldIconEnabled: json['goldIconEnabled'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isolateFromLocalSend': isolateFromLocalSend,
      if (alias != null) 'alias': alias,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (selectedPrinter != null) 'selectedPrinter': selectedPrinter,
      'autoPrint': autoPrint,
      'directPrint': directPrint,
      'deleteAfterPrint': deleteAfterPrint,
      'serverEnabled': serverEnabled,
      'launchAtStartup': launchAtStartup,
      'windowsPrinterEnabled': windowsPrinterEnabled,
      'goldIconPurchased': goldIconPurchased,
      'goldIconEnabled': goldIconEnabled,
    };
  }
}

class SettingsService {
  static const String _fileName = 'impressione_settings.json';
  final Directory? _storageDirOverride;

  SettingsService({Directory? storageDirOverride})
      : _storageDirOverride = storageDirOverride;

  Future<File> _getSettingsFile() async {
    Directory baseDir;
    if (_storageDirOverride != null) {
      baseDir = _storageDirOverride;
    } else {
      try {
        baseDir = await getApplicationSupportDirectory();
      } catch (_) {
        baseDir = Directory.systemTemp;
      }
    }

    if (!await baseDir.exists()) {
      await baseDir.create(recursive: true);
    }
    return File(p.join(baseDir.path, _fileName));
  }

  Future<AppSettings> load() async {
    try {
      final file = await _getSettingsFile();
      if (!await file.exists()) {
        return const AppSettings();
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return const AppSettings();
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
    } catch (_) {}
    return const AppSettings();
  }

  Future<void> save(AppSettings settings) async {
    try {
      final file = await _getSettingsFile();
      await file.writeAsString(jsonEncode(settings.toJson()), flush: true);
    } catch (_) {}
  }
}
