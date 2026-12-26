// SPDX-License-Identifier: Apache-2.0
// Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
// UDP multicast/subnet discovery layer adapted from LocalSend (Apache 2.0)
// for local-network printing in Impressione 1.0 LTS.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../core/constants/network_constants.dart';
import '../core/utils/logger_service.dart';
import '../data/models/device_model.dart';

class DiscoveryService {
  static final DiscoveryService _instance = DiscoveryService._internal();
  factory DiscoveryService() => _instance;
  DiscoveryService._internal();

  final LoggerService _logger = LoggerService();

  RawDatagramSocket? _socket;
  RawDatagramSocket? _compatSocket;
  Timer? _beaconTimer;
  Timer? _cleanupTimer;
  bool _isRunning = false;
  bool _isSweeping = false;
  bool _isolatedMode = true;

  final Map<String, DeviceModel> _discoveredDevices = {};
  final StreamController<List<DeviceModel>> _devicesController =
      StreamController<List<DeviceModel>>.broadcast();

  List<DeviceModel> get devices => _discoveredDevices.values.toList();
  Stream<List<DeviceModel>> get devicesStream => _devicesController.stream;
  bool get isolatedMode => _isolatedMode;

  DeviceModel Function()? _selfInfoProvider;

  void setSelfInfoProvider(DeviceModel Function() provider) {
    _selfInfoProvider = provider;
  }

  void setIsolatedMode(bool isolated) {
    _isolatedMode = isolated;
  }

  int get currentPort =>
      _isolatedMode ? NetworkConstants.impressionePort : NetworkConstants.localSendPort;

  String get currentMulticast =>
      _isolatedMode ? NetworkConstants.impressioneMulticast : NetworkConstants.localSendMulticast;

  Future<void> start() async {
    if (_isRunning) return;
    _isRunning = true;

    final modeText = _isolatedMode ? 'Modo Isolado (Impressione)' : 'Modo Híbrido (LocalSend)';
    _logger.log('Iniciando serviço de descoberta [$modeText]...');

    _socket = await _bindDiscoverySocket(
      port: currentPort,
      multicastGroup: currentMulticast,
      logErrors: true,
    );

    // No Modo Isolado, abre escuta passiva adicional na porta padrão LocalSend
    // para descobrir nós Impressione em modo híbrido/legado, ignorando LocalSend comum.
    if (_isolatedMode) {
      _compatSocket = await _bindDiscoverySocket(
        port: NetworkConstants.localSendPort,
        multicastGroup: NetworkConstants.localSendMulticast,
        logErrors: false,
      );
    }

    // Anúncio inicial
    await sendBeacon(announce: true);

    // Heartbeat
    _beaconTimer = Timer.periodic(NetworkConstants.beaconInterval, (_) {
      sendBeacon(announce: false);
    });

    // Limpeza periódica
    _cleanupTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _cleanupStaleDevices();
    });

    // Varredura de sub-rede rápida
    unawaited(sweepSubnet());
  }

  Future<RawDatagramSocket?> _bindDiscoverySocket({
    required int port,
    required String multicastGroup,
    required bool logErrors,
  }) async {
    try {
      final multicastAddress = InternetAddress(multicastGroup);
      final socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        port,
        reuseAddress: true,
        reusePort: !Platform.isWindows,
      );

      socket.broadcastEnabled = true;
      socket.multicastLoopback = true;

      await _joinMulticastOnAllInterfaces(socket, multicastAddress);

      socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket.receive();
          if (datagram != null) {
            _handleIncomingPacket(datagram);
          }
        }
      });

      _logger.log('Ouvindo anúncios na porta $port (Multicast $multicastGroup).');
      return socket;
    } catch (e) {
      if (logErrors) {
        _logger.log('Erro ao iniciar socket UDP de descoberta na porta $port: $e', isError: true);
      }
      return null;
    }
  }

  Future<void> _joinMulticastOnAllInterfaces(
    RawDatagramSocket socket,
    InternetAddress multicastAddress,
  ) async {
    bool joinedAny = false;
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        try {
          socket.joinMulticast(multicastAddress, iface);
          joinedAny = true;
        } catch (_) {}
      }
    } catch (_) {}

    if (!joinedAny) {
      try {
        socket.joinMulticast(multicastAddress);
      } catch (e) {
        _logger.log('Aviso ao ingressar no grupo multicast ${multicastAddress.address}: $e');
      }
    }
  }

  Future<void> sendBeacon({bool announce = false}) async {
    if (_socket == null || _selfInfoProvider == null) return;
    try {
      final self = _selfInfoProvider!();
      final payload = jsonEncode(self.toJson(announce: announce));
      final bytes = utf8.encode(payload);

      // Envia via Multicast dedicado
      _socket?.send(
        bytes,
        InternetAddress(currentMulticast),
        currentPort,
      );

      // Envia via Broadcast global
      _socket?.send(
        bytes,
        InternetAddress('255.255.255.255'),
        currentPort,
      );

      // Envia via Broadcast direcionado em cada sub-rede /24 local
      final localIps = await _getLocalIpv4Addresses();
      for (final localIp in localIps) {
        final lastDot = localIp.lastIndexOf('.');
        if (lastDot <= 0) continue;
        final directedBroadcast = '${localIp.substring(0, lastDot + 1)}255';
        try {
          _socket?.send(
            bytes,
            InternetAddress(directedBroadcast),
            currentPort,
          );
        } catch (_) {}
      }
    } catch (_) {}
  }

  void _handleIncomingPacket(Datagram datagram) {
    try {
      final message = utf8.decode(datagram.data);
      final json = jsonDecode(message) as Map<String, dynamic>;
      final remoteIp = datagram.address.address;

      final device = DeviceModel.fromJson(json, remoteIp);

      // Em modo isolado, descarta nós que não sejam Impressione
      if (_isolatedMode && !device.isImpressione) {
        return;
      }

      // Ignora pacote próprio
      if (_selfInfoProvider != null) {
        final self = _selfInfoProvider!();
        if (device.fingerprint.isNotEmpty &&
            device.fingerprint == self.fingerprint) {
          return;
        }
      }

      final isNew = !_discoveredDevices.containsKey(device.id);
      _discoveredDevices[device.id] = device;
      _devicesController.add(devices);

      if (isNew) {
        _logger.log('Dispositivo descoberto via UDP: ${device.alias} (${device.ip}:${device.port})');
      }

      if (json['announce'] == true) {
        _respondToAnnounce(datagram.address, currentPort);
      }
    } catch (_) {}
  }

  void _respondToAnnounce(InternetAddress targetAddress, int targetPort) {
    if (_socket == null || _selfInfoProvider == null) return;
    try {
      final self = _selfInfoProvider!();
      final payload = jsonEncode(self.toJson(announce: false));
      final bytes = utf8.encode(payload);
      _socket?.send(bytes, targetAddress, targetPort);
    } catch (_) {}
  }

  void _cleanupStaleDevices() {
    final now = DateTime.now();
    bool removed = false;
    _discoveredDevices.removeWhere((id, dev) {
      final diff = now.difference(dev.lastSeen);
      if (diff > NetworkConstants.peerTimeout) {
        _logger.log('Dispositivo expirou por inatividade: ${dev.alias} (${dev.ip})');
        removed = true;
        return true;
      }
      return false;
    });

    if (removed) {
      _devicesController.add(devices);
    }
  }

  List<int> _probePortsForCurrentMode() {
    final ordered = _isolatedMode
        ? [
            ...NetworkConstants.impressioneFallbackPorts,
            ...NetworkConstants.localSendFallbackPorts,
          ]
        : [
            ...NetworkConstants.localSendFallbackPorts,
            ...NetworkConstants.impressioneFallbackPorts,
          ];
    return ordered.toSet().toList();
  }

  Future<void> sweepSubnet() async {
    if (_isSweeping) return;
    _isSweeping = true;

    try {
      final localIps = await _getLocalIpv4Addresses();
      if (localIps.isEmpty) return;

      final selfPort = _selfInfoProvider?.call().port;
      final selfIpSet = localIps.toSet();
      final portsToProbe = _probePortsForCurrentMode();
      final targets = <(String ip, int port)>[];

      for (final localIp in localIps) {
        final lastDot = localIp.lastIndexOf('.');
        if (lastDot <= 0) continue;
        final prefix = localIp.substring(0, lastDot + 1);

        for (int i = 1; i <= 254; i++) {
          final targetIp = '$prefix$i';
          for (final port in portsToProbe) {
            if (selfIpSet.contains(targetIp) && port == selfPort) {
              continue;
            }
            targets.add((targetIp, port));
          }
        }
      }

      const batchSize = 48;
      final client = http.Client();
      try {
        for (int i = 0; i < targets.length && _isRunning; i += batchSize) {
          final end = (i + batchSize < targets.length) ? i + batchSize : targets.length;
          final batch = targets.sublist(i, end);
          await Future.wait(
            batch.map((target) => _probeNode(client, target.$1, target.$2)),
          );
        }
      } finally {
        client.close();
      }
    } catch (e) {
      _logger.log('Aviso durante varredura de sub-rede: $e');
    } finally {
      _isSweeping = false;
    }
  }

  Future<void> _probeNode(http.Client client, String ip, int port) async {
    try {
      final uri = Uri.parse('http://$ip:$port/api/localsend/v2/info');
      final res = await client.get(uri).timeout(NetworkConstants.sweepTimeout);
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final device = DeviceModel.fromJson(json, ip);

        if (_isolatedMode && !device.isImpressione) {
          return;
        }

        if (_selfInfoProvider != null) {
          final self = _selfInfoProvider!();
          if (device.fingerprint.isNotEmpty && device.fingerprint == self.fingerprint) {
            return;
          }
        }

        final isNew = !_discoveredDevices.containsKey(device.id);
        _discoveredDevices[device.id] = device;
        _devicesController.add(devices);
        if (isNew) {
          _logger.log('Dispositivo encontrado via varredura HTTP: ${device.alias} ($ip:$port)');
        }
      }
    } catch (_) {}
  }

  Future<List<String>> _getLocalIpv4Addresses() async {
    final list = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            list.add(addr.address);
          }
        }
      }
    } catch (_) {}
    return list;
  }

  void stop() {
    _isRunning = false;
    _beaconTimer?.cancel();
    _cleanupTimer?.cancel();
    _socket?.close();
    _socket = null;
    _compatSocket?.close();
    _compatSocket = null;
  }

  void clearDevices() {
    _discoveredDevices.clear();
    _devicesController.add(devices);
  }

  void dispose() {
    stop();
    _devicesController.close();
  }
}
