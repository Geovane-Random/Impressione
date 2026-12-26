import 'package:pdf/pdf.dart';

class PrintJobOptions {
  final String pages;
  final String paperSize;
  final String orientation;
  final String scaling;

  const PrintJobOptions({
    this.pages = 'all',
    this.paperSize = 'original',
    this.orientation = 'auto',
    this.scaling = 'fit',
  });

  factory PrintJobOptions.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PrintJobOptions();
    return PrintJobOptions(
      pages: json['pages'] is String ? json['pages'] as String : 'all',
      paperSize: _oneOf(
          json['paperSize'],
          const {
            'original',
            'a4',
            'letter',
            'legal',
          },
          'original'),
      orientation: _oneOf(
          json['orientation'], const {'auto', 'portrait', 'landscape'}, 'auto'),
      scaling: _oneOf(json['scaling'], const {'fit', 'fill'}, 'fit'),
    );
  }

  Map<String, dynamic> toJson() => {
        'pages': pages,
        'paperSize': paperSize,
        'orientation': orientation,
        'scaling': scaling,
      };

  bool get preservesPdfLayout =>
      pages.trim().toLowerCase() == 'all' &&
      paperSize == 'original' &&
      orientation == 'auto' &&
      scaling == 'fit';

  List<int>? selectedPageIndexes() {
    final selection = pages.trim().toLowerCase();
    if (selection.isEmpty || selection == 'all') return null;
    if (selection.length > 200) {
      throw const FormatException('O intervalo de páginas é muito longo.');
    }

    final indexes = <int>{};
    for (final part in selection.split(',')) {
      final range = part.trim().split('-');
      if (range.length > 2 || range.any((value) => value.trim().isEmpty)) {
        throw FormatException('Intervalo de páginas inválido: "$part".');
      }
      final first = int.tryParse(range.first.trim());
      final last = range.length == 1 ? first : int.tryParse(range[1].trim());
      if (first == null || last == null || first < 1 || last < first) {
        throw FormatException('Intervalo de páginas inválido: "$part".');
      }
      if (last - first > 500) {
        throw const FormatException('A seleção excede 500 páginas.');
      }
      for (var page = first; page <= last; page++) {
        indexes.add(page - 1);
      }
    }
    if (indexes.isEmpty) {
      throw const FormatException('Selecione ao menos uma página.');
    }
    return indexes.toList(growable: false);
  }

  PdfPageFormat pageFormat({
    required double sourceWidth,
    required double sourceHeight,
  }) {
    final paper = switch (paperSize) {
      'a4' => PdfPageFormat.a4,
      'letter' => PdfPageFormat.letter,
      'legal' => PdfPageFormat.legal,
      _ => PdfPageFormat(sourceWidth, sourceHeight),
    };
    final isLandscape = orientation == 'landscape' ||
        (orientation == 'auto' && sourceWidth > sourceHeight);
    return isLandscape ? paper.landscape : paper.portrait;
  }

  static String _oneOf(Object? value, Set<String> valid, String fallback) =>
      value is String && valid.contains(value) ? value : fallback;
}
