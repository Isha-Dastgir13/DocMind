import 'package:flutter_test/flutter_test.dart';
import 'package:docmind/models/document.dart';
import 'package:docmind/services/document_intelligence.dart';

void main() {
  final text =
      'The prototype is due on 12 February 2027. The team meets on Monday.\f'
      'The total payment is PKR 10,500. The receipt includes a keyboard.';
  test('retrieval expands deadline into due and reports source page', () {
    final result = DocumentIntelligence.retrieve(text, 'What is the deadline?');
    expect(result.first.text, contains('12 February'));
    expect(result.first.page, 1);
  });
  test('retrieval expands cost into payment and reports second page', () {
    final result = DocumentIntelligence.retrieve(text, 'What is the cost?');
    expect(result.first.text, contains('PKR 10,500'));
    expect(result.first.page, 2);
  });
  test('answers are grounded in the provided document', () {
    final answer = DocumentIntelligence.answer(text, 'What is the payment?');
    expect(answer.text, contains('PKR 10,500'));
    expect(answer.sources.every((e) => text.contains(e.text)), isTrue);
    expect(answer.online, isFalse);
  });
  test('unanswerable queries return an honest no-match response', () {
    final answer = DocumentIntelligence.answer(
      text,
      'What is quantum tunneling?',
    );
    expect(answer.sources, isEmpty);
    expect(answer.text, contains('could not find'));
  });
  test('summary is extractive and limited', () {
    final summary = DocumentIntelligence.summarize(text, limit: 2);
    expect(summary.length, 2);
    expect(summary.every((e) => text.contains(e.text)), isTrue);
  });
  test('classifies finance and education documents', () {
    expect(
      DocumentIntelligence.category('Shop invoice', 'Total payment and tax'),
      'Finance',
    );
    expect(
      DocumentIntelligence.category('Lecture notes', 'University student exam'),
      'Education',
    );
  });
  test('search ranks title and content matches', () {
    Document sample(String title, String content) => Document(
          id: 'a',
          title: title,
          path: 'a.txt',
          extension: 'txt',
          text: content,
          category: 'Work',
          createdAt: DateTime(2026),
          pages: 1,
          sizeBytes: 30,
        );
    expect(
      DocumentIntelligence.searchScore(
        sample('Project deadline', 'Notes'),
        'deadline',
      ),
      greaterThan(
        DocumentIntelligence.searchScore(
          sample('Notes', 'The deadline'),
          'deadline',
        ),
      ),
    );
    expect(
      DocumentIntelligence.searchScore(
        sample('Notes', 'Office supply'),
        'astronomy',
      ),
      0,
    );
  });
  test('document conversion preserves metadata and favorites', () {
    final doc = Document(
      id: '1',
      title: 'Test',
      path: '/test.txt',
      extension: 'txt',
      text: 'Words',
      category: 'Other',
      createdAt: DateTime(2026, 12, 31),
      pages: 1,
      sizeBytes: 5,
      favorite: true,
      demo: true,
    );
    final restored = Document.fromMap(doc.toMap());
    expect(restored.favorite, isTrue);
    expect(restored.demo, isTrue);
    expect(restored.text, 'Words');
    expect(restored.copyWith(title: 'New').title, 'New');
  });
}
