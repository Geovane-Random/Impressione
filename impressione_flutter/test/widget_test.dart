import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impressione_flutter/data/models/device_model.dart';
import 'package:impressione_flutter/core/constants/network_constants.dart';
import 'package:impressione_flutter/services/settings_service.dart';
import 'package:impressione_flutter/ui/view_models/app_view_model.dart';
import 'package:impressione_flutter/ui/views/send_tab_view.dart';
import 'package:impressione_flutter/ui/views/settings_tab_view.dart';
import 'package:impressione_flutter/ui/widgets/device_card.dart';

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

  testWidgets('SendTabView and DeviceCard render without ParentDataWidget or overflow errors',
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
        home: Scaffold(
          body: SendTabView(viewModel: vm),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Enviar para Impressione - Caixa'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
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

    expect(find.text('Auto-Print'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('SettingsService persists and restores user settings', () async {
    final tempDir = await Directory.systemTemp.createTemp('impressione_settings_test_');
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
      deleteAfterPrint: true,
      serverEnabled: false,
    );

    await service.save(toSave);
    final loaded = await service.load();

    expect(loaded.isolateFromLocalSend, false);
    expect(loaded.alias, 'Impressione - Balcao');
    expect(loaded.fingerprint, 'abc123');
    expect(loaded.selectedPrinter, 'HP LaserJet P1005');
    expect(loaded.autoPrint, false);
    expect(loaded.deleteAfterPrint, true);
    expect(loaded.serverEnabled, false);
  });

  testWidgets('SettingsTabView shows Apache 2.0 license, LocalSend credit, and opens LicensePage',
      (WidgetTester tester) async {
    final vm = AppViewModel();
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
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
}
