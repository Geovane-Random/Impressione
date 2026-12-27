import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'l10n/generated/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'ui/view_models/app_view_model.dart';
import 'ui/views/home_screen.dart';

void _registerAppLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['Impressione 2.1'],
      'Copyright 2026 Geovane-Random (https://github.com/Geovane-Random)\n\n'
      'Licensed under the Apache License, Version 2.0 (the "License");\n'
      'you may not use this file except in compliance with the License.\n'
      'You may obtain a copy of the License at\n\n'
      '    http://www.apache.org/licenses/LICENSE-2.0\n\n'
      'Unless required by applicable law or agreed to in writing, software\n'
      'distributed under the License is distributed on an "AS IS" BASIS,\n'
      'WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.\n'
      'See the License for the specific language governing permissions and\n'
      'limitations under the License.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['LocalSend (camada de rede/descoberta)'],
      'Este produto inclui design de protocolo e camada de rede/descoberta '
      'adaptados ou compatíveis com o projeto LocalSend '
      '(https://github.com/localsend/localsend), licenciado sob a '
      'Apache License, Version 2.0.\n\n'
      'O Impressione 2.1 adapta o fluxo de descoberta Multicast UDP e '
      'transferência HTTP v2 para fluxos de impressão em rede local, incluindo '
      'portas/multicast isolados, metadados de impressoras e despacho manual '
      'ou automático de impressão.',
    );
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerAppLicenses();

  final viewModel = AppViewModel();
  await viewModel.init();

  runApp(ImpressioneApp(viewModel: viewModel));
}

class ImpressioneApp extends StatelessWidget {
  final AppViewModel viewModel;

  const ImpressioneApp({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: HomeScreen(viewModel: viewModel),
    );
  }
}
