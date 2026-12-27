import 'package:pdf/pdf.dart';

class PrintJobOptions {
  static const double minCustomPaperWidthMm = 20;
  static const double maxCustomPaperWidthMm = 200;

  final String pages;
  final String paperSize;
  final double customPaperWidthMm;
  final String orientation;
  final String scaling;

  const PrintJobOptions({
    this.pages = 'all',
    this.paperSize = 'original',
    this.customPaperWidthMm = 80,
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
            'thermal_58mm',
            'thermal_80mm',
            'custom_thermal',
          },
          'original'),
      customPaperWidthMm: _customWidthFromJson(json['customPaperWidthMm']),
      orientation: _oneOf(
          json['orientation'], const {'auto', 'portrait', 'landscape'}, 'auto'),
      scaling: _oneOf(json['scaling'], const {'fit', 'fill'}, 'fit'),
    );
  }

  Map<String, dynamic> toJson() => {
        'pages': pages,
        'paperSize': paperSize,
        'customPaperWidthMm': customPaperWidthMm,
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
    final rollWidthMm = switch (paperSize) {
      'thermal_58mm' => 58.0,
      'thermal_80mm' => 80.0,
      'custom_thermal' => customPaperWidthMm,
      _ => null,
    };
    if (rollWidthMm != null) {
      if (!rollWidthMm.isFinite ||
          rollWidthMm < minCustomPaperWidthMm ||
          rollWidthMm > maxCustomPaperWidthMm) {
        throw const FormatException(
          'A largura do rolo deve estar entre 20 e 200 mm.',
        );
      }
      if (!sourceWidth.isFinite ||
          !sourceHeight.isFinite ||
          sourceWidth <= 0 ||
          sourceHeight <= 0) {
        throw const FormatException(
          'As dimensões do documento precisam ser maiores que zero.',
        );
      }
      final width = rollWidthMm * PdfPageFormat.mm;
      final height = width * sourceHeight / sourceWidth;
      return PdfPageFormat(width, height);
    }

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

  static double _customWidthFromJson(Object? value) {
    final width = value is num ? value.toDouble() : double.tryParse('$value');
    if (width == null ||
        !width.isFinite ||
        width < minCustomPaperWidthMm ||
        width > maxCustomPaperWidthMm) {
      return 80;
    }
    return width;
  }
}
