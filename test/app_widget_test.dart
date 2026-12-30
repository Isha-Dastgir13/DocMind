import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docmind/main.dart';
import 'package:docmind/data/document_repository.dart';
import 'package:docmind/data/demo_documents.dart';
import 'package:docmind/models/document.dart';
import 'package:docmind/services/document_processor.dart';
import 'package:docmind/state/app_state.dart';

void main() {
  testWidgets('library, ranked search and local question answering',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = AppController(DocumentRepository(), DocumentProcessor())
      ..loading = false
      ..documents = demoDocuments.indexed
          .map((e) => Document(
              id: '${e.$1}',
              title: e.$2.title,
              path: 'sample.txt',
              extension: 'txt',
              text: e.$2.text,
              category: e.$2.category,
              createdAt: DateTime(2026, 12, 31),
              pages: 1,
              sizeBytes: 600,
              demo: true))
          .toList();
    await tester.pumpWidget(ProviderScope(overrides: [
      controllerProvider.overrideWith((ref) => controller),
    ], child: const DocMindApp()));
    await tester.pumpAndSettle();
    expect(find.text('Your library'), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();
    expect(find.text('Find anything'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'payment');
    await tester.pumpAndSettle();
    expect(find.text('Equipment receipt'), findsOneWidget);
    await tester.tap(find.text('Equipment receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Document preview'), findsOneWidget);
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    expect(find.text('Ask your document'), findsOneWidget);
    await tester.enterText(
        find.byType(TextField), 'What is the total payment?');
    await tester.tap(find.byTooltip('Send question'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PKR 10,500'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
