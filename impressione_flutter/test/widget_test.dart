import 'package:flutter_test/flutter_test.dart';
import 'package:impressione_flutter/data/models/device_model.dart';
import 'package:impressione_flutter/core/constants/network_constants.dart';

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
}
