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
  Timer? _beaconTimer;
  Timer? _cleanupTimer;
  bool _isRunning = false;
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

    try {
      final multicastAddress = InternetAddress(currentMulticast);
      _socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        currentPort,
        reuseAddress: true,
        reusePort: !Platform.isWindows,
      );

      _socket?.broadcastEnabled = true;
      _socket?.multicastLoopback = true;

      try {
        _socket?.joinMulticast(multicastAddress);
      } catch (e) {
        _logger.log('Aviso ao ingressar no grupo multicast: $e');
      }

      _socket?.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = _socket?.receive();
          if (datagram != null) {
            _handleIncomingPacket(datagram);
          }
        }
      });

      _logger.log('Ouvindo anúncios na porta $currentPort (Multicast $currentMulticast).');
    } catch (e) {
      _logger.log('Erro ao iniciar socket UDP de descoberta na porta $currentPort: $e', isError: true);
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
    sweepSubnet();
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

      // Envia via Broadcast na porta atual
      _socket?.send(
        bytes,
        InternetAddress('255.255.255.255'),
        currentPort,
      );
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
        _respondToAnnounce(datagram.address, device.port);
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

  Future<void> sweepSubnet() async {
    try {
      final localIps = await _getLocalIpv4Addresses();
      if (localIps.isEmpty) return;

      final futures = <Future>[];
      for (final localIp in localIps) {
        final prefix = localIp.substring(0, localIp.lastIndexOf('.') + 1);
        final selfLastOctet = int.tryParse(localIp.substring(localIp.lastIndexOf('.') + 1)) ?? 0;

        for (int i = 1; i <= 254; i++) {
          if (i == selfLastOctet) continue;
          final targetIp = '$prefix$i';
          futures.add(_probeNode(targetIp, currentPort));
        }
      }

      await Future.wait(futures);
    } catch (e) {
      _logger.log('Aviso durante varredura de sub-rede: $e');
    }
  }

  Future<void> _probeNode(String ip, int port) async {
    final client = http.Client();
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
        _discoveredDevices[device.id] = device;
        _devicesController.add(devices);
        _logger.log('Dispositivo encontrado via varredura HTTP: ${device.alias} ($ip:$port)');
      }
    } catch (_) {
    } finally {
      client.close();
    }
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
