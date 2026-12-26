// SPDX-License-Identifier: Apache-2.0
// Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
// Device metadata model adapted from LocalSend (Apache 2.0) with printing fields
// for Impressione 1.0 LTS.

import '../../core/constants/network_constants.dart';

class DeviceModel {
  final String alias;
  final String version;
  final String deviceModel;
  final String deviceType;
  final String fingerprint;
  final String ip;
  final int port;
  final String protocol;
  final bool download;
  final bool isImpressione;
  final String signature;
  final List<String> printers;
  final String defaultPrinter;
  final bool autoPrint;
  final DateTime lastSeen;

  DeviceModel({
    required this.alias,
    this.version = NetworkConstants.protocolVersion,
    this.deviceModel = 'Unknown',
    this.deviceType = 'desktop',
    this.fingerprint = '',
    required this.ip,
    this.port = NetworkConstants.impressionePort,
    this.protocol = 'http',
    this.download = false,
    this.isImpressione = true,
    this.signature = NetworkConstants.impressioneSignature,
    this.printers = const [],
    this.defaultPrinter = '',
    this.autoPrint = false,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  String get id => '$ip:$port';
  String get baseUrl => '$protocol://$ip:$port';

  factory DeviceModel.fromJson(Map<String, dynamic> json, String remoteIp) {
    final isImp = json['is_impressione'] as bool? ??
        (json['signature'] == NetworkConstants.impressioneSignature);

    return DeviceModel(
      alias: json['alias'] as String? ?? 'Dispositivo Desconhecido',
      version: json['version'] as String? ?? '2.0',
      deviceModel: json['deviceModel'] as String? ?? 'Unknown',
      deviceType: json['deviceType'] as String? ?? 'desktop',
      fingerprint: json['fingerprint'] as String? ?? '',
      ip: remoteIp,
      port: (json['port'] as num?)?.toInt() ?? NetworkConstants.impressionePort,
      protocol: json['protocol'] as String? ?? 'http',
      download: json['download'] as bool? ?? false,
      isImpressione: isImp,
      signature: json['signature'] as String? ?? '',
      printers: (json['printers'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      defaultPrinter: json['default_printer'] as String? ?? '',
      autoPrint: json['auto_print'] as bool? ?? false,
      lastSeen: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({bool announce = false}) {
    return {
      'alias': alias,
      'version': version,
      'deviceModel': deviceModel,
      'deviceType': deviceType,
      'fingerprint': fingerprint,
      'port': port,
      'protocol': protocol,
      'download': download,
      'announce': announce,
      'is_impressione': isImpressione,
      'signature': signature,
      'printers': printers,
      'default_printer': defaultPrinter,
      'auto_print': autoPrint,
    };
  }

  DeviceModel copyWith({
    String? alias,
    String? version,
    String? deviceModel,
    String? deviceType,
    String? fingerprint,
    String? ip,
    int? port,
    String? protocol,
    bool? download,
    bool? isImpressione,
    String? signature,
    List<String>? printers,
    String? defaultPrinter,
    bool? autoPrint,
    DateTime? lastSeen,
  }) {
    return DeviceModel(
      alias: alias ?? this.alias,
      version: version ?? this.version,
      deviceModel: deviceModel ?? this.deviceModel,
      deviceType: deviceType ?? this.deviceType,
      fingerprint: fingerprint ?? this.fingerprint,
      ip: ip ?? this.ip,
      port: port ?? this.port,
      protocol: protocol ?? this.protocol,
      download: download ?? this.download,
      isImpressione: isImpressione ?? this.isImpressione,
      signature: signature ?? this.signature,
      printers: printers ?? this.printers,
      defaultPrinter: defaultPrinter ?? this.defaultPrinter,
      autoPrint: autoPrint ?? this.autoPrint,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

