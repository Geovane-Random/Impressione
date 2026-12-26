// SPDX-License-Identifier: Apache-2.0
// Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
// Transfer session model adapted from LocalSend v2 protocol (Apache 2.0)
// for Impressione 1.0 LTS.

import 'print_job_options.dart';

class FileMetadata {
  final String id;
  final String fileName;
  final int size;
  final String fileType;
  final String sha256;
  final String token;
  String? savedPath;
  int bytesReceived;

  FileMetadata({
    required this.id,
    required this.fileName,
    required this.size,
    required this.fileType,
    this.sha256 = '',
    required this.token,
    this.savedPath,
    this.bytesReceived = 0,
  });

  factory FileMetadata.fromJson(
      String id, Map<String, dynamic> json, String token) {
    return FileMetadata(
      id: id,
      fileName: json['fileName'] as String? ?? 'arquivo',
      size: (json['size'] as num?)?.toInt() ?? 0,
      fileType: json['fileType'] as String? ?? 'application/octet-stream',
      sha256: json['sha256'] as String? ?? '',
      token: token,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileName': fileName,
      'size': size,
      'fileType': fileType,
      'sha256': sha256,
    };
  }

  double get progress =>
      size > 0 ? (bytesReceived / size).clamp(0.0, 1.0) : 0.0;
}

enum SessionStatus {
  preparing,
  inProgress,
  completed,
  failed,
  cancelled,
}

class TransferSession {
  final String sessionId;
  final Map<String, dynamic> peerInfo;
  final Map<String, FileMetadata> files;
  final PrintJobOptions printOptions;
  final DateTime createdAt;
  SessionStatus status;
  String? errorMessage;

  TransferSession({
    required this.sessionId,
    required this.peerInfo,
    required this.files,
    this.printOptions = const PrintJobOptions(),
    DateTime? createdAt,
    this.status = SessionStatus.preparing,
    this.errorMessage,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isDone =>
      status == SessionStatus.completed ||
      status == SessionStatus.failed ||
      status == SessionStatus.cancelled;
}
