import 'dart:async';
import 'package:intl/intl.dart';

class LogEntry {
  final DateTime timestamp;
  final String message;
  final bool isError;

  LogEntry({
    required this.timestamp,
    required this.message,
    this.isError = false,
  });

  String get formattedTime => DateFormat('HH:mm:ss').format(timestamp);

  @override
  String toString() => '[$formattedTime] $message';
}

class LoggerService {
  static final LoggerService _instance = LoggerService._internal();
  factory LoggerService() => _instance;
  LoggerService._internal();

  final List<LogEntry> _logs = [];
  final StreamController<List<LogEntry>> _controller =
      StreamController<List<LogEntry>>.broadcast();

  List<LogEntry> get logs => List.unmodifiable(_logs);
  Stream<List<LogEntry>> get stream => _controller.stream;

  void log(String message, {bool isError = false}) {
    final entry = LogEntry(
      timestamp: DateTime.now(),
      message: message,
      isError: isError,
    );
    _logs.add(entry);
    if (_logs.length > 500) {
      _logs.removeAt(0);
    }
    _controller.add(List.unmodifiable(_logs));
    // Print to console for debugging
    // ignore: avoid_print
    print(entry.toString());
  }

  void clear() {
    _logs.clear();
    _controller.add(List.unmodifiable(_logs));
  }

  void dispose() {
    _controller.close();
  }
}

