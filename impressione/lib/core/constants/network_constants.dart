// SPDX-License-Identifier: Apache-2.0
// Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
// Network/discovery protocol constants adapted from LocalSend (Apache 2.0)
// for local-network printing in Impressione 1.0 LTS.

class NetworkConstants {
  // Portas dedicadas do Impressione (isolado do 53317 do LocalSend oficial)
  static const int impressionePort = 53388;
  static const List<int> impressioneFallbackPorts = [53388, 53389, 53390, 53391, 55317];

  // Portas legadas do LocalSend oficial
  static const int localSendPort = 53317;
  static const List<int> localSendFallbackPorts = [53317, 53318, 53319, 53320, 5050];

  // Endereços Multicast UDP
  static const String impressioneMulticast = '224.0.0.188';
  static const String localSendMulticast = '224.0.0.167';

  // Assinaturas de protocolo
  static const String impressioneSignature = 'IMPRESSIONE_ISOLATED';
  static const String protocolVersion = '2.0';

  static const Duration beaconInterval = Duration(seconds: 25);
  static const Duration peerTimeout = Duration(seconds: 60);
  static const Duration sweepTimeout = Duration(milliseconds: 700);
}

