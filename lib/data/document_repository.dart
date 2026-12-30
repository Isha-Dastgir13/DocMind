import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/document.dart';

class DocumentRepository {
  Database? _database;

  Future<Database> get db async {
    if (_database != null) return _database!;
    final database = await openDatabase(
      p.join(await getDatabasesPath(), 'docmind.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE documents (
            id TEXT PRIMARY KEY, title TEXT NOT NULL, path TEXT NOT NULL,
            extension TEXT NOT NULL, content TEXT NOT NULL, category TEXT NOT NULL,
            created_at TEXT NOT NULL, pages INTEGER NOT NULL, size_bytes INTEGER NOT NULL,
            favorite INTEGER NOT NULL, demo INTEGER NOT NULL, processing_note TEXT NOT NULL
          )
        ''');
      },
    );
    _database = database;
    return database;
  }

  Future<Directory> directory() async {
    final root = await getApplicationDocumentsDirectory();
    return Directory(p.join(root.path, 'documents')).create(recursive: true);
  }

  Future<List<Document>> all() async => (await (await db).query(
        'documents',
        orderBy: 'created_at DESC',
      ))
          .map(Document.fromMap)
          .toList();

  Future<void> put(Document doc) async {
    await (await db).insert(
      'documents',
      doc.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(Document doc) async {
    await (await db).delete('documents', where: 'id = ?', whereArgs: [doc.id]);
    final file = File(doc.path);
    if (await file.exists()) await file.delete();
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
