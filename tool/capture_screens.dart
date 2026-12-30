// Optional golden capture: flutter test --no-pub --update-goldens tool/capture_screens.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docmind/main.dart';
import 'package:docmind/data/document_repository.dart';
import 'package:docmind/data/demo_documents.dart';
import 'package:docmind/models/document.dart';
import 'package:docmind/services/document_processor.dart';
import 'package:docmind/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final fontDir=Directory('$root/bin/cache/artifacts/material_fonts');
    if (!fontDir.existsSync()) return;
    final roboto=FontLoader('Roboto');
    for (final file in fontDir.listSync().whereType<File>().where((f)=>f.path.contains('Roboto-')&&f.path.endsWith('.ttf'))) {
      roboto.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await roboto.load();
    final material=File('${fontDir.path}/MaterialIcons-Regular.otf');
    if(material.existsSync()){
      final loader=FontLoader('MaterialIcons');
      loader.addFont(Future.value(ByteData.sublistView(material.readAsBytesSync())));
      await loader.load();
    }
  });
  testWidgets('capture real Flutter screens', (tester) async {
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller=AppController(DocumentRepository(),DocumentProcessor())
      ..loading=false
      ..documents=demoDocuments.indexed.map((e)=>Document(
        id:'${e.$1}',title:e.$2.title,path:'sample.txt',extension:'txt',text:e.$2.text,category:e.$2.category,
        createdAt:DateTime(2026,12,31),pages:1,sizeBytes:600,demo:true)).toList();
    await tester.pumpWidget(ProviderScope(overrides:[controllerProvider.overrideWith((ref)=>controller)],child:
      const RepaintBoundary(key:ValueKey('capture'),child:DocMindApp())));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('capture')),matchesGoldenFile('../docs/screenshots/01-library.png'));
    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'payment');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('capture')),matchesGoldenFile('../docs/screenshots/02-search.png'));
    await tester.tap(find.text('Equipment receipt'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('capture')),matchesGoldenFile('../docs/screenshots/03-document.png'));
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('What is the total payment?'));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('capture')),matchesGoldenFile('../docs/screenshots/04-assistant.png'));
  });
}
