import 'dart:io';

import 'package:path/path.dart' as p;

class StartupService {
  static const _appId = 'com.impressione.app';
  static const _appName = 'Impressione';

  static bool get isSupported =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<void> setEnabled(bool enabled) async {
    if (Platform.isWindows) {
      await _setWindowsEnabled(enabled);
    } else if (Platform.isLinux) {
      await _setLinuxEnabled(enabled);
    } else if (Platform.isMacOS) {
      await _setMacOsEnabled(enabled);
    } else {
      throw UnsupportedError(
          'Inicialização automática não é suportada nesta plataforma.');
    }
  }

  Future<void> _setWindowsEnabled(bool enabled) async {
    const key = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
    if (!enabled) {
      final existing = await Process.run(
        'reg.exe',
        ['query', key, '/v', _appName],
      );
      if (existing.exitCode != 0) return;
    }

    final result = await Process.run(
      'reg.exe',
      enabled
          ? [
              'add',
              key,
              '/v',
              _appName,
              '/t',
              'REG_SZ',
              '/d',
              '"${Platform.resolvedExecutable}"',
              '/f',
            ]
          : ['delete', key, '/v', _appName, '/f'],
    );
    _throwOnFailure(result, 'Registro de inicialização do Windows');
  }

  Future<void> _setLinuxEnabled(bool enabled) async {
    final home = Platform.environment['HOME'];
    final configHome = Platform.environment['XDG_CONFIG_HOME'];
    final configDirectory = configHome != null && p.isAbsolute(configHome)
        ? configHome
        : home == null || home.isEmpty
            ? throw StateError('Não foi possível localizar a pasta do usuário.')
            : p.join(home, '.config');
    final desktopFile =
        File(p.join(configDirectory, 'autostart', '$_appId.desktop'));

    if (!enabled) {
      if (await desktopFile.exists()) await desktopFile.delete();
      return;
    }

    await desktopFile.parent.create(recursive: true);
    final executable = _quoteDesktopExec(Platform.resolvedExecutable);
    await desktopFile.writeAsString(
      '[Desktop Entry]\n'
      'Type=Application\n'
      'Name=$_appName\n'
      'Exec=$executable\n'
      'Terminal=false\n'
      'X-GNOME-Autostart-enabled=true\n',
      flush: true,
    );
  }

  Future<void> _setMacOsEnabled(bool enabled) async {
    final home = Platform.environment['HOME'];
    if (home == null || home.isEmpty) {
      throw StateError('Não foi possível localizar a pasta do usuário.');
    }
    final agentFile =
        File(p.join(home, 'Library', 'LaunchAgents', '$_appId.plist'));

    if (!enabled) {
      if (await agentFile.exists()) await agentFile.delete();
      return;
    }

    await agentFile.parent.create(recursive: true);
    await agentFile.writeAsString(
      '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" '
      '"http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n'
      '<plist version="1.0">\n'
      '<dict>\n'
      '  <key>Label</key>\n'
      '  <string>$_appId</string>\n'
      '  <key>ProgramArguments</key>\n'
      '  <array>\n'
      '    <string>${_escapeXml(Platform.resolvedExecutable)}</string>\n'
      '  </array>\n'
      '  <key>RunAtLoad</key>\n'
      '  <true/>\n'
      '  <key>KeepAlive</key>\n'
      '  <false/>\n'
      '</dict>\n'
      '</plist>\n',
      flush: true,
    );
  }

  String _quoteDesktopExec(String value) {
    final escaped = value
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAll(r'$', r'\$')
        .replaceAll('`', r'\`');
    return '"$escaped"';
  }

  String _escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  void _throwOnFailure(ProcessResult result, String operation) {
    if (result.exitCode != 0) {
      final details = '${result.stderr}'.trim().isNotEmpty
          ? '${result.stderr}'.trim()
          : '${result.stdout}'.trim();
      throw StateError(
        '$operation falhou (código ${result.exitCode})'
        '${details.isEmpty ? '' : ': $details'}',
      );
    }
  }
}
