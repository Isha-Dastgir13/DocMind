import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/document.dart';

class ExportService {
  Future<void> shareOriginal(Document document) async {
    await Share.shareXFiles([XFile(document.path)], subject: document.title);
  }

  Future<void> exportPdf(Document document) async {
    if (document.extension == 'pdf') {
      await shareOriginal(document);
      return;
    }
    final pdf = pw.Document();
    if (['jpg', 'jpeg', 'png'].contains(document.extension)) {
      final image = pw.MemoryImage(await File(document.path).readAsBytes());
      pdf.addPage(
        pw.Page(
          build: (_) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );
    } else {
      // Base PDF fonts support Latin text. Keep unsupported glyphs readable as ?.
      final clean = document.text.replaceAll(
        RegExp(r'[^\x09\x0A\x0C\x0D\x20-\x7E]'),
        '?',
      );
      for (final page in clean.split('\f')) {
        pdf.addPage(
          pw.MultiPage(
            build: (_) => [
              pw.Header(
                level: 0,
                text: document.title.replaceAll(RegExp(r'[^\x20-\x7E]'), '?'),
              ),
              pw.Paragraph(text: page),
            ],
          ),
        );
      }
    }
    final folder = await getTemporaryDirectory();
    final name = document.title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final target = File(
      p.join(folder.path, '${name.isEmpty ? 'document' : name}.pdf'),
    );
    await target.writeAsBytes(await pdf.save());
    await Share.shareXFiles([XFile(target.path)], subject: document.title);
  }
}
