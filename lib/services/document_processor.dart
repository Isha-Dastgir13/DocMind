import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

class ProcessedDocument {
  const ProcessedDocument(this.text, this.pages, this.note);
  final String text, note;
  final int pages;
}

class DocumentProcessor {
  static const _channel = MethodChannel('docmind/documents');

  Future<ProcessedDocument> extract(String path, String extension) async {
    if (extension == 'txt') {
      final data = await File(path).readAsBytes();
      return ProcessedDocument(utf8.decode(data, allowMalformed: true), 1, '');
    }
    final result = await _channel.invokeMapMethod<String, dynamic>('extract', {
      'path': path,
      'extension': extension,
    });
    if (result == null)
      throw StateError('No results returned by document processing.');
    return ProcessedDocument(
      result['text'] as String? ?? '',
      result['pages'] as int? ?? 1,
      result['note'] as String? ?? '',
    );
  }

  Future<String?> preview(String path, int page) =>
      _channel.invokeMethod<String>('previewPdf', {'path': path, 'page': page});
}
