import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/utils/logger_service.dart';
import '../data/models/print_job_options.dart';
import 'ipp_server_service.dart';

class PrintService {
  static const double _pdfRasterDpi = 216;

  static final PrintService _instance = PrintService._internal();
  factory PrintService() => _instance;
  PrintService._internal();

  final LoggerService _logger = LoggerService();

  @visibleForTesting
  static PdfPageFormat pageFormatForImageDimensions(
    int width,
    int height, {
    PrintJobOptions options = const PrintJobOptions(),
  }) {
    final paperSize =
        options.paperSize == 'original' ? 'a4' : options.paperSize;
    return PrintJobOptions(
      paperSize: paperSize,
      customPaperWidthMm: options.customPaperWidthMm,
      orientation: options.orientation,
      scaling: options.scaling,
    ).pageFormat(
      sourceWidth: width.toDouble(),
      sourceHeight: height.toDouble(),
    );
  }

  Future<List<Printer>> getAvailablePrinters() async {
    if (Platform.isAndroid) {
      _logger.log(
          'No Android, as impressoras são gerenciadas pelo serviço de impressão do sistema.');
      return [];
    }

    try {
      final printers = await _listSelectablePrinters();
      _logger.log('Detectadas ${printers.length} impressoras no sistema.');
      return printers;
    } catch (e) {
      _logger.log('Erro ao listar impressoras: $e', isError: true);
      return [];
    }
  }

  Future<Printer?> getDefaultPrinter() async {
    try {
      final printers = await getAvailablePrinters();
      for (final printer in printers) {
        if (printer.isDefault) return printer;
      }
      return printers.isNotEmpty ? printers.first : null;
    } catch (e) {
      _logger.log('Erro ao obter impressora padrão: $e', isError: true);
      return null;
    }
  }

  Future<int?> countPages(File file) async {
    final ext = p.extension(file.path).toLowerCase();
    if (['.png', '.jpg', '.jpeg', '.gif', '.bmp', '.webp'].contains(ext)) {
      return 1;
    }
    if (ext != '.pdf') return null;

    try {
      final bytes = await file.readAsBytes();
      var pageCount = 0;
      await for (final _ in Printing.raster(bytes, dpi: 1)) {
        pageCount++;
      }
      if (pageCount == 0) {
        throw const FormatException('O PDF não contém páginas.');
      }
      return pageCount;
    } catch (error) {
      _logger.log(
          'Não foi possível contar as páginas de "${p.basename(file.path)}": $error',
          isError: true);
      rethrow;
    }
  }

  Future<bool> printFile(
    File file, {
    String? printerName,
    bool direct = true,
    PrintJobOptions printOptions = const PrintJobOptions(),
    bool deleteAfterPrint = false,
  }) async {
    try {
      if (!await file.exists()) {
        _logger.log('Arquivo não encontrado para impressão: ${file.path}',
            isError: true);
        return false;
      }

      final ext = p.extension(file.path).toLowerCase();
      _logger.log(
          'Preparando arquivo para impressão: ${p.basename(file.path)} ($ext)');

      Uint8List pdfBytes;
      var pageFormat = PdfPageFormat.a4;
      if (ext == '.pdf') {
        pdfBytes = await file.readAsBytes();
        if (printOptions.preservesPdfLayout) {
          pageFormat = await _detectPdfPageFormat(pdfBytes);
        } else {
          final prepared = await _preparePdfForOptions(pdfBytes, printOptions);
          pdfBytes = prepared.bytes;
          pageFormat = prepared.pageFormat;
        }
      } else if (['.png', '.jpg', '.jpeg', '.gif', '.bmp', '.webp']
          .contains(ext)) {
        final imageBytes = await file.readAsBytes();
        final decodedImage = img.decodeImage(imageBytes);
        if (decodedImage == null) {
          _logger.log(
              'Não foi possível identificar a orientação da imagem: ${file.path}',
              isError: true);
          return false;
        }
        final orientedImage = img.bakeOrientation(decodedImage);
        pageFormat = pageFormatForImageDimensions(
          orientedImage.width,
          orientedImage.height,
          options: printOptions,
        );
        pdfBytes = await _convertPagesToPdf(
          [
            _RasterPage(
              Uint8List.fromList(img.encodePng(orientedImage)),
              pageFormat,
            )
          ],
          printOptions,
        );
      } else {
        pdfBytes = await _convertTextToPdf(file);
      }

      late final bool success;
      if (direct && !Platform.isAndroid) {
        final printers = await _listSelectablePrinters();
        Printer? targetPrinter;
        if (printerName != null && printerName.isNotEmpty) {
          targetPrinter = printers.cast<Printer?>().firstWhere(
                (printer) =>
                    printer?.name.toLowerCase() == printerName.toLowerCase(),
                orElse: () => null,
              );
        }
        targetPrinter ??= printers.cast<Printer?>().firstWhere(
              (printer) => printer?.isDefault == true,
              orElse: () => printers.isNotEmpty ? printers.first : null,
            );

        if (targetPrinter == null) {
          _logger.log('Nenhuma impressora disponível encontrada no sistema!',
              isError: true);
          return false;
        }

        _logger.log(
            'Enviando diretamente para a impressora: "${targetPrinter.name}"...');
        success = await Printing.directPrintPdf(
          printer: targetPrinter,
          onLayout: (_) async => pdfBytes,
          name: p.basename(file.path),
        );
      } else {
        _logger.log(direct
            ? 'Abrindo o seletor de impressoras do Android para "${p.basename(file.path)}"...'
            : 'Abrindo pré-visualização de impressão para "${p.basename(file.path)}"...');
        success = await Printing.layoutPdf(
          format: pageFormat,
          onLayout: (_) async => pdfBytes,
          name: p.basename(file.path),
        );
      }

      if (success) {
        _logger.log(direct
            ? '✓ Documento enviado com sucesso para a impressora selecionada.'
            : '✓ Documento confirmado na pré-visualização de impressão.');
        if (deleteAfterPrint) {
          try {
            await file.delete();
            _logger.log('Arquivo temporário removido após impressão.');
          } catch (e) {
            _logger.log('Aviso ao remover arquivo temporário: $e');
          }
        }
      } else {
        _logger.log('Falha ao despachar impressão no spooler da impressora.',
            isError: true);
      }
      return success;
    } catch (e, stack) {
      _logger.log('Erro crítico durante o processo de impressão: $e',
          isError: true);
      // ignore: avoid_print
      print(stack);
      return false;
    }
  }

  Future<_PreparedPdf> _preparePdfForOptions(
    Uint8List source,
    PrintJobOptions options,
  ) async {
    final requestedIndexes = options.selectedPageIndexes();
    final selectedIndexes = requestedIndexes?.toSet();
    final pages = <_RasterPage>[];
    var pageIndex = 0;
    var sourcePageCount = 0;

    await for (final raster in Printing.raster(source, dpi: _pdfRasterDpi)) {
      sourcePageCount++;
      if (selectedIndexes == null || selectedIndexes.contains(pageIndex)) {
        var pageFormat = options.paperSize == 'original'
            ? PdfPageFormat(
                raster.width * PdfPageFormat.inch / _pdfRasterDpi,
                raster.height * PdfPageFormat.inch / _pdfRasterDpi,
              )
            : options.pageFormat(
                sourceWidth: raster.width.toDouble(),
                sourceHeight: raster.height.toDouble(),
              );
        if (options.paperSize == 'original') {
          if (options.orientation == 'landscape') {
            pageFormat = pageFormat.landscape;
          } else if (options.orientation == 'portrait') {
            pageFormat = pageFormat.portrait;
          }
        }
        pages.add(_RasterPage(await raster.toPng(), pageFormat));
      }
      pageIndex++;
    }

    if (pages.isEmpty) {
      throw const FormatException('O intervalo não contém páginas válidas.');
    }
    if (requestedIndexes != null &&
        requestedIndexes.any((index) => index >= sourcePageCount)) {
      throw FormatException(
        'O PDF tem $sourcePageCount página(s), mas o intervalo informado excede esse total.',
      );
    }

    return _PreparedPdf(
      await _convertPagesToPdf(pages, options),
      pages.first.pageFormat,
    );
  }

  Future<Uint8List> _convertPagesToPdf(
    List<_RasterPage> pages,
    PrintJobOptions options,
  ) async {
    final doc = pw.Document();
    for (final page in pages) {
      final image = pw.MemoryImage(page.pngBytes);
      doc.addPage(
        pw.Page(
          pageFormat: page.pageFormat,
          margin: const pw.EdgeInsets.all(16),
          build: (_) => pw.Center(
            child: pw.Image(
              image,
              fit: options.scaling == 'fill'
                  ? pw.BoxFit.cover
                  : pw.BoxFit.contain,
            ),
          ),
        ),
      );
    }
    return doc.save();
  }

  Future<PdfPageFormat> _detectPdfPageFormat(Uint8List pdfBytes) async {
    try {
      final firstPage =
          await Printing.raster(pdfBytes, pages: const [0], dpi: 72).first;
      return PdfPageFormat(
        firstPage.width.toDouble(),
        firstPage.height.toDouble(),
      );
    } catch (error) {
      _logger.log(
          'Não foi possível detectar a orientação do PDF; preservando o arquivo original: $error');
      return PdfPageFormat.a4;
    }
  }

  Future<List<Printer>> _listSelectablePrinters() async {
    final printers = await Printing.listPrinters();
    return printers
        .where((printer) => printer.name != IppServerService.printerName)
        .toList();
  }

  Future<Uint8List> _convertTextToPdf(File textFile) async {
    final content = await textFile.readAsString();
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Text(
            p.basename(textFile.path),
            style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10),
          ),
        ),
        build: (pw.Context context) => [
          pw.Paragraph(
            text: content,
            style: const pw.TextStyle(fontSize: 11, lineSpacing: 1.4),
          ),
        ],
      ),
    );
    return doc.save();
  }
}

class _RasterPage {
  final Uint8List pngBytes;
  final PdfPageFormat pageFormat;

  const _RasterPage(this.pngBytes, this.pageFormat);
}

class _PreparedPdf {
  final Uint8List bytes;
  final PdfPageFormat pageFormat;

  const _PreparedPdf(this.bytes, this.pageFormat);
}
