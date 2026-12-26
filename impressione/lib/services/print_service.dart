import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/utils/logger_service.dart';

class PrintService {
  static final PrintService _instance = PrintService._internal();
  factory PrintService() => _instance;
  PrintService._internal();

  final LoggerService _logger = LoggerService();

  Future<List<Printer>> getAvailablePrinters() async {
    try {
      final printers = await Printing.listPrinters();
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
      for (final p in printers) {
        if (p.isDefault) return p;
      }
      return printers.isNotEmpty ? printers.first : null;
    } catch (e) {
      _logger.log('Erro ao obter impressora padrão: $e', isError: true);
      return null;
    }
  }

  Future<bool> printFile(
    File file, {
    String? printerName,
    bool deleteAfterPrint = false,
  }) async {
    try {
      if (!await file.exists()) {
        _logger.log('Arquivo não encontrado para impressão: ${file.path}', isError: true);
        return false;
      }

      final ext = p.extension(file.path).toLowerCase();
      _logger.log('Preparando arquivo para impressão: ${p.basename(file.path)} ($ext)');

      Uint8List pdfBytes;
      if (ext == '.pdf') {
        pdfBytes = await file.readAsBytes();
      } else if (['.png', '.jpg', '.jpeg', '.gif', '.bmp', '.webp'].contains(ext)) {
        pdfBytes = await _convertImageToPdf(file);
      } else {
        // Tenta converter como texto plano
        pdfBytes = await _convertTextToPdf(file);
      }

      final printers = await Printing.listPrinters();
      Printer? targetPrinter;

      if (printerName != null && printerName.isNotEmpty) {
        targetPrinter = printers.cast<Printer?>().firstWhere(
              (p) => p?.name.toLowerCase() == printerName.toLowerCase(),
              orElse: () => null,
            );
      }

      targetPrinter ??= printers.cast<Printer?>().firstWhere(
            (p) => p?.isDefault == true,
            orElse: () => printers.isNotEmpty ? printers.first : null,
          );

      if (targetPrinter == null) {
        _logger.log('Nenhuma impressora disponível encontrada no sistema!', isError: true);
        return false;
      }

      _logger.log('Enviando para a impressora: "${targetPrinter.name}"...');
      final success = await Printing.directPrintPdf(
        printer: targetPrinter,
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: p.basename(file.path),
      );

      if (success) {
        _logger.log('✓ Documento enviado com sucesso para ${targetPrinter.name}.');
        if (deleteAfterPrint) {
          try {
            await file.delete();
            _logger.log('Arquivo temporário removido após impressão.');
          } catch (e) {
            _logger.log('Aviso ao remover arquivo temporário: $e');
          }
        }
      } else {
        _logger.log('Falha ao despachar impressão no spooler da impressora.', isError: true);
      }

      return success;
    } catch (e, stack) {
      _logger.log('Erro crítico durante o processo de impressão: $e', isError: true);
      // ignore: avoid_print
      print(stack);
      return false;
    }
  }

  Future<Uint8List> _convertImageToPdf(File imageFile) async {
    final imageBytes = await imageFile.readAsBytes();
    final doc = pw.Document();
    final image = pw.MemoryImage(imageBytes);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(16),
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          );
        },
      ),
    );

    return doc.save();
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

