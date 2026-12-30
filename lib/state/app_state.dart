import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/demo_documents.dart';
import '../data/document_repository.dart';
import '../models/document.dart';
import '../services/document_intelligence.dart';
import '../services/document_processor.dart';

final controllerProvider = ChangeNotifierProvider<AppController>((ref) {
  final controller = AppController(DocumentRepository(), DocumentProcessor());
  controller.initialize();
  return controller;
});

class AppController extends ChangeNotifier {
  AppController(this.repository, this.processor);
  final DocumentRepository repository;
  final DocumentProcessor processor;
  List<Document> documents = [];
  bool loading = true;
  bool importing = false;
  String? error;
  ThemeMode themeMode = ThemeMode.system;
  String endpoint = '';
  String accessToken = ''; // deliberately session-only
  bool useOnline = false;
  SharedPreferences? _prefs;

  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      themeMode = ThemeMode.values.firstWhere(
        (v) => v.name == _prefs?.getString('theme'),
        orElse: () => ThemeMode.system,
      );
      endpoint = _prefs?.getString('endpoint') ?? '';
      documents = await repository.all();
      if (!(_prefs?.getBool('demo_initialized') ?? false)) {
        for (final sample in demoDocuments) {
          final id = 'sample_${demoDocuments.indexOf(sample)}';
          final folder = await repository.directory();
          final target = File(p.join(folder.path, '$id.txt'));
          await target.writeAsString(sample.text);
          final doc = Document(
            id: id,
            title: sample.title,
            path: target.path,
            extension: 'txt',
            text: sample.text,
            category: sample.category,
            createdAt: DateTime.now().subtract(
              Duration(days: demoDocuments.indexOf(sample)),
            ),
            pages: 1,
            sizeBytes: await target.length(),
            demo: true,
          );
          await repository.put(doc);
        }
        await _prefs?.setBool('demo_initialized', true);
        documents = await repository.all();
      }
    } catch (e) {
      error = 'Could not open your library. $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> importFile(String sourcePath, String name) async {
    if (importing) return;
    importing = true;
    notifyListeners();
    File? target;
    try {
      final source = File(sourcePath);
      final size = await source.length();
      if (size > 30 * 1024 * 1024)
        throw Exception('Files must be smaller than 30 MB.');
      final extension = p.extension(name).replaceFirst('.', '').toLowerCase();
      if (!['pdf', 'jpg', 'jpeg', 'png', 'txt'].contains(extension))
        throw Exception('Unsupported file type.');
      final id =
          '${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1 << 30)}';
      target = await source.copy(
        p.join((await repository.directory()).path, '$id.$extension'),
      );
      final result = await processor.extract(target.path, extension);
      const textLimit = 1500000;
      final extracted = result.text.length > textLimit
          ? result.text.substring(0, textLimit)
          : result.text;
      final note = result.text.length > textLimit
          ? '${result.note} The text index is limited to 1.5 million characters; the full original file is preserved.'
              .trim()
          : result.note;
      final title =
          p.basenameWithoutExtension(name).replaceAll('_', ' ').trim();
      final doc = Document(
        id: id,
        title: title.isEmpty ? 'Untitled document' : title,
        path: target.path,
        extension: extension,
        text: extracted,
        category: DocumentIntelligence.category(title, extracted),
        createdAt: DateTime.now(),
        pages: result.pages,
        sizeBytes: size,
        processingNote: note,
      );
      await repository.put(doc);
      target = null;
      documents = [doc, ...documents];
    } catch (e) {
      if (target != null && await target.exists()) await target.delete();
      rethrow;
    } finally {
      importing = false;
      notifyListeners();
    }
  }

  Future<void> update(Document doc) async {
    await repository.put(doc);
    documents = documents.map((d) => d.id == doc.id ? doc : d).toList();
    notifyListeners();
  }

  Future<void> delete(Document doc) async {
    await repository.delete(doc);
    documents = documents.where((d) => d.id != doc.id).toList();
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode value) async {
    themeMode = value;
    notifyListeners();
    await _prefs?.setString('theme', value.name);
  }

  Future<void> setAssistant(String url, String token, bool enable) async {
    endpoint = url.trim();
    accessToken = token.trim();
    useOnline = enable;
    notifyListeners();
    await _prefs?.setString('endpoint', endpoint);
  }
}
