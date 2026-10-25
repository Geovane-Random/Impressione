class ReceivedFile {
  final String id;
  final String fileName;
  final String filePath;
  final int size;
  final DateTime receivedAt;
  final String senderAlias;
  bool printed;
  String? printedOn;

  ReceivedFile({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.size,
    DateTime? receivedAt,
    this.senderAlias = 'Remetente Desconhecido',
    this.printed = false,
    this.printedOn,
  }) : receivedAt = receivedAt ?? DateTime.now();
}

