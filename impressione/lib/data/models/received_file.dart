import 'print_job_options.dart';

class ReceivedFile {
  final String id;
  final String fileName;
  final String filePath;
  final int size;
  final DateTime receivedAt;
  final String senderAlias;
  bool printed;
  String? printedOn;
  final PrintJobOptions printOptions;

  ReceivedFile({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.size,
    DateTime? receivedAt,
    this.senderAlias = 'Remetente Desconhecido',
    this.printed = false,
    this.printedOn,
    this.printOptions = const PrintJobOptions(),
  }) : receivedAt = receivedAt ?? DateTime.now();
}
