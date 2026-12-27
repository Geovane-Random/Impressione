import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:impressione/data/models/device_model.dart';
import 'package:impressione/core/constants/network_constants.dart';
import 'package:impressione/services/print_service.dart';
import 'package:impressione/data/models/print_job_options.dart';
import 'package:impressione/l10n/generated/app_localizations.dart';
import 'package:impressione/services/settings_service.dart';
import 'package:impressione/ui/view_models/app_view_model.dart';
import 'package:impressione/ui/views/privacy_policy_page.dart';
import 'package:impressione/ui/views/send_tab_view.dart';
import 'package:impressione/ui/views/settings_tab_view.dart';
import 'package:impressione/ui/widgets/device_card.dart';

void main() {
  test('DeviceModel serialization and deserialization with isolation', () {
    final original = DeviceModel(
      alias: 'Teste Printer',
      ip: '192.168.1.100',
      port: NetworkConstants.impressionePort,
      isImpressione: true,
      signature: NetworkConstants.impressioneSignature,
      defaultPrinter: 'HP LaserJet',
      autoPrint: true,
    );

    final json = original.toJson(announce: true);
    expect(json['alias'], 'Teste Printer');
    expect(json['is_impressione'], true);
    expect(json['signature'], NetworkConstants.impressioneSignature);
    expect(json['auto_print'], true);

    final parsed = DeviceModel.fromJson(json, '192.168.1.100');
    expect(parsed.alias, 'Teste Printer');
    expect(parsed.ip, '192.168.1.100');
    expect(parsed.port, NetworkConstants.impressionePort);
    expect(parsed.isImpressione, true);
    expect(parsed.defaultPrinter, 'HP LaserJet');
    expect(parsed.autoPrint, true);
  });

  testWidgets(
      'SendTabView and DeviceCard render without ParentDataWidget or overflow errors',
      (WidgetTester tester) async {
    final vm = AppViewModel();
    final device = DeviceModel(
      alias: 'Impressione - Caixa',
      ip: '192.168.15.146',
      port: 53318,
      isImpressione: true,
      defaultPrinter: 'HP LaserJet P1005',
      autoPrint: true,
    );
    vm.selectDevice(device);

    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SendTabView(viewModel: vm),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Enviar para Impressione - Caixa'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final paperSelector = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(paperSelector);
    await tester.tap(paperSelector);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Térmico 58 mm'), findsOneWidget);
    expect(find.text('Térmico 80 mm'), findsOneWidget);

    await tester.tap(find.text('Térmico personalizado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Largura do rolo (mm)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 260,
              child: DeviceCard(
                device: device,
                isSelected: true,
                onSelect: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Impressão Automática'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('SettingsService persists and restores user settings', () async {
    final tempDir =
        await Directory.systemTemp.createTemp('impressione_settings_test_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final service = SettingsService(storageDirOverride: tempDir);
    const toSave = AppSettings(
      isolateFromLocalSend: false,
      alias: 'Impressione - Balcao',
      fingerprint: 'abc123',
      selectedPrinter: 'HP LaserJet P1005',
      autoPrint: false,
      directPrint: false,
      deleteAfterPrint: true,
      serverEnabled: false,
      launchAtStartup: true,
      windowsPrinterEnabled: true,
      goldIconPurchased: true,
      goldIconEnabled: true,
    );

    await service.save(toSave);
    final loaded = await service.load();

    expect(loaded.isolateFromLocalSend, false);
    expect(loaded.alias, 'Impressione - Balcao');
    expect(loaded.fingerprint, 'abc123');
    expect(loaded.selectedPrinter, 'HP LaserJet P1005');
    expect(loaded.autoPrint, false);
    expect(loaded.directPrint, false);
    expect(loaded.deleteAfterPrint, true);
    expect(loaded.serverEnabled, false);
    expect(loaded.launchAtStartup, true);
    expect(loaded.windowsPrinterEnabled, true);
    expect(loaded.goldIconPurchased, true);
    expect(loaded.goldIconEnabled, true);
  });

  test('image page orientation follows its dimensions', () {
    final landscape = PrintService.pageFormatForImageDimensions(1600, 900);
    final portrait = PrintService.pageFormatForImageDimensions(900, 1600);

    expect(landscape.width, greaterThan(landscape.height));
    expect(portrait.height, greaterThan(portrait.width));
  });

  test('page count recognizes images and skips unsupported formats', () async {
    final printService = PrintService();

    expect(await printService.countPages(File('photo.jpg')), 1);
    expect(await printService.countPages(File('notes.txt')), isNull);
  });

  test('print settings parse explicit page ranges and preserve sender options',
      () {
    const options = PrintJobOptions(
      pages: '1-3,5',
      paperSize: 'letter',
      orientation: 'landscape',
      scaling: 'fill',
    );

    expect(options.selectedPageIndexes(), [0, 1, 2, 4]);
    expect(
        PrintJobOptions.fromJson(options.toJson()).toJson(), options.toJson());
    expect(
      options.pageFormat(sourceWidth: 900, sourceHeight: 1600).width,
      greaterThan(
        options.pageFormat(sourceWidth: 900, sourceHeight: 1600).height,
      ),
    );
    expect(
      () => const PrintJobOptions(pages: '4-2').selectedPageIndexes(),
      throwsFormatException,
    );
  });

  test('thermal paper formats preserve roll width and scale roll length', () {
    const sourceOptions = PrintJobOptions(paperSize: 'thermal_58mm');
    final portrait = sourceOptions.pageFormat(
      sourceWidth: 400,
      sourceHeight: 800,
    );
    final landscape = sourceOptions.pageFormat(
      sourceWidth: 1600,
      sourceHeight: 900,
    );

    expect(portrait.width, closeTo(58 * PdfPageFormat.mm, 0.01));
    expect(portrait.height, closeTo(portrait.width * 2, 0.01));
    expect(landscape.width, closeTo(58 * PdfPageFormat.mm, 0.01));
    expect(landscape.height, lessThan(landscape.width));

    const customOptions = PrintJobOptions(
      paperSize: 'custom_thermal',
      customPaperWidthMm: 72,
    );
    final custom = customOptions.pageFormat(
      sourceWidth: 100,
      sourceHeight: 200,
    );
    expect(custom.width, closeTo(72 * PdfPageFormat.mm, 0.01));
    expect(
      PrintJobOptions.fromJson(customOptions.toJson()).customPaperWidthMm,
      72,
    );
    final customImage = PrintService.pageFormatForImageDimensions(
      100,
      200,
      options: customOptions,
    );
    expect(customImage.width, closeTo(72 * PdfPageFormat.mm, 0.01));
    expect(
      () => const PrintJobOptions(
        paperSize: 'custom_thermal',
        customPaperWidthMm: 10,
      ).pageFormat(sourceWidth: 100, sourceHeight: 200),
      throwsFormatException,
    );
  });

  testWidgets(
      'SettingsTabView shows Apache 2.0 license, LocalSend credit, and opens LicensePage',
      (WidgetTester tester) async {
    final vm = AppViewModel();
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SettingsTabView(viewModel: vm),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sobre e Licenças'), findsOneWidget);
    expect(find.textContaining('Apache License, Version 2.0'), findsOneWidget);
    expect(find.textContaining('LocalSend'), findsWidgets);

    final licensesButton = find.text('Ver Licenças e Avisos');
    await tester.ensureVisible(licensesButton);
    await tester.tap(licensesButton);
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English locale translates app navigation and send screen',
      (WidgetTester tester) async {
    tester.binding.platformDispatcher.localeTestValue =
        const Locale('en', 'US');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    final vm = AppViewModel();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SendTabView(viewModel: vm),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Send Documents'), findsOneWidget);
    expect(find.text('Destination Print Options'), findsOneWidget);
  });

  testWidgets('Unsupported system locale falls back to Portuguese',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es', 'ES'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SendTabView(viewModel: AppViewModel()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Enviar Documentos'), findsOneWidget);
  });

  testWidgets('Settings opens the privacy policy in the selected language',
      (WidgetTester tester) async {
    final vm = AppViewModel();
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SettingsTabView(viewModel: vm)),
      ),
    );
    await tester.pumpAndSettle();

    final privacyButton = find.text('Política de Privacidade');
    await tester.ensureVisible(privacyButton);
    await tester.tap(privacyButton);
    await tester.pumpAndSettle();

    expect(find.text('Dados tratados no dispositivo'), findsOneWidget);
    expect(
        find.textContaining('geovanesousadasilva05@gmail.com'), findsOneWidget);
  });

  testWidgets('Privacy policy has an English version',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PrivacyPolicyPage(isEnglish: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data handled on your device'), findsOneWidget);
    expect(
        find.textContaining('geovanesousadasilva05@gmail.com'), findsOneWidget);
  });
}
