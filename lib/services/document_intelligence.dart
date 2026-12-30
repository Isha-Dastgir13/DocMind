import 'dart:math' as math;

import '../models/document.dart';

class Evidence {
  const Evidence(this.text, this.page, this.score);
  final String text;
  final int page;
  final double score;
}

class Answer {
  const Answer({
    required this.text,
    required this.sources,
    this.online = false,
  });
  final String text;
  final List<Evidence> sources;
  final bool online;
}

/// Transparent, deterministic on-device retrieval. No generative model is required.
class DocumentIntelligence {
  static final _words = RegExp(r"[a-z0-9]+", caseSensitive: false);
  static const _stop = {
    'a',
    'an',
    'the',
    'is',
    'are',
    'was',
    'were',
    'be',
    'been',
    'being',
    'of',
    'to',
    'for',
    'in',
    'on',
    'at',
    'it',
    'its',
    'and',
    'or',
    'by',
    'from',
    'with',
    'as',
    'this',
    'that',
    'these',
    'those',
    'what',
    'when',
    'where',
    'who',
    'why',
    'which',
    'how',
    'can',
    'could',
    'would',
    'should',
    'does',
    'do',
    'did',
    'tell',
    'me',
    'about',
    'please',
    'document',
    'text',
    'give',
    'have',
    'has',
    'if',
    'will',
    'there',
    'their',
    'my',
    'you',
  };
  static const _synonyms = {
    'cost': ['price', 'amount', 'fee', 'total', 'payment', 'expense'],
    'price': ['cost', 'amount', 'fee', 'total'],
    'deadline': ['due', 'submission', 'date', 'submit'],
    'due': ['deadline', 'submission', 'date'],
    'contact': ['email', 'phone', 'address', 'reach'],
    'requirements': ['required', 'criteria', 'conditions', 'eligibility'],
    'summary': ['overview', 'purpose', 'objective', 'scope'],
    'schedule': ['timeline', 'date', 'time', 'meeting'],
    'payment': ['paid', 'invoice', 'amount', 'cost', 'total'],
  };

  static String _stem(String word) {
    if (word.length > 5 && word.endsWith('ing'))
      return word.substring(0, word.length - 3);
    if (word.length > 4 && word.endsWith('ed'))
      return word.substring(0, word.length - 2);
    if (word.length > 3 && word.endsWith('s'))
      return word.substring(0, word.length - 1);
    return word;
  }

  static List<String> tokens(String value) => _words
      .allMatches(value.toLowerCase())
      .map((m) => m.group(0)!)
      .where((w) => !_stop.contains(w))
      .map(_stem)
      .where((w) => w.length > 1)
      .toList();

  static Map<String, double> _query(String query) {
    final result = <String, double>{};
    for (final w in tokens(query)) {
      result[w] = 1;
      for (final syn in _synonyms[w] ?? <String>[]) {
        result.putIfAbsent(_stem(syn), () => .48);
      }
    }
    return result;
  }

  static List<Evidence> passages(String text) {
    final result = <Evidence>[];
    final pages = text.split('\f');
    for (var i = 0; i < pages.length; i++) {
      final sentences = pages[i]
          .replaceAll(RegExp(r'(?<!\n)\n(?!\n)'), ' ')
          .split(RegExp(r'(?<=[.!?])\s+|\n{2,}'));
      for (final sentence in sentences) {
        final clean = sentence.trim();
        if (clean.isEmpty) continue;
        if (clean.length <= 700) {
          result.add(Evidence(clean, i + 1, 0));
        } else {
          final words = clean.split(RegExp(r'\s+'));
          for (var j = 0; j < words.length; j += 75) {
            result.add(
              Evidence(
                words.sublist(j, math.min(j + 90, words.length)).join(' '),
                i + 1,
                0,
              ),
            );
          }
        }
      }
    }
    return result;
  }

  static List<Evidence> retrieve(
    String text,
    String question, {
    int limit = 4,
  }) {
    final query = _query(question);
    if (query.isEmpty) return [];
    final scored = <Evidence>[];
    for (final item in passages(text)) {
      final words = tokens(item.text);
      final terms = words.toSet();
      final score = query.entries.fold<double>(
        0,
        (total, e) => total + (terms.contains(e.key) ? e.value : 0),
      );
      if (score > 0) {
        scored.add(
          Evidence(
            item.text,
            item.page,
            score / math.sqrt(1 + words.length / 25),
          ),
        );
      }
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).toList();
  }

  static double searchScore(Document doc, String query) {
    final q = _query(query);
    final title = tokens(doc.title).toSet();
    final body = tokens(doc.text).toSet();
    final category = tokens(doc.category).toSet();
    return q.entries.fold<double>(
      0,
      (sum, e) =>
          sum +
          e.value *
              ((title.contains(e.key) ? 5 : 0) +
                  (body.contains(e.key) ? 1 : 0) +
                  (category.contains(e.key) ? 3 : 0)),
    );
  }

  static String category(String title, String text) {
    final terms = tokens(
      '$title ${text.substring(0, math.min(text.length, 16000))}',
    ).toSet();
    const groups = {
      'Education': [
        'lecture',
        'student',
        'university',
        'course',
        'exam',
        'assignment',
        'study',
        'research',
        'semester',
        'learning',
      ],
      'Work': [
        'project',
        'meeting',
        'team',
        'schedule',
        'client',
        'report',
        'milestone',
        'business',
        'proposal',
        'employment',
      ],
      'Finance': [
        'invoice',
        'receipt',
        'payment',
        'total',
        'tax',
        'salary',
        'amount',
        'bank',
        'expense',
        'budget',
      ],
      'Personal': [
        'passport',
        'appointment',
        'travel',
        'warranty',
        'insurance',
        'address',
        'membership',
        'personal',
        'identity',
      ],
    };
    final result = groups.entries
        .map(
          (e) => MapEntry(
            e.key,
            e.value.where((word) => terms.contains(_stem(word))).length,
          ),
        )
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return result.first.value == 0 ? 'Other' : result.first.key;
  }

  static List<Evidence> summarize(String text, {int limit = 4}) {
    final items = passages(text);
    if (items.isEmpty) return [];
    if (items.length <= limit) return items;
    final counts = <String, int>{};
    for (final w in tokens(text)) {
      counts[w] = (counts[w] ?? 0) + 1;
    }
    final ranks = <MapEntry<int, double>>[];
    for (var i = 0; i < items.length; i++) {
      final words = tokens(items[i].text);
      final score = words.toSet().fold<double>(
                0,
                (sum, w) => sum + math.log(1 + (counts[w] ?? 0)),
              ) /
          math.sqrt(math.max(1, words.length));
      ranks.add(MapEntry(i, score + (i == 0 ? .65 : 0)));
    }
    ranks.sort((a, b) => b.value.compareTo(a.value));
    final selected = ranks.take(limit).map((e) => e.key).toList()..sort();
    return selected.map((i) => items[i]).toList();
  }

  static Answer answer(String text, String question) {
    if (text.trim().isEmpty) {
      return const Answer(
        text:
            'There is no extracted text yet. Import a readable document or edit its extracted text first.',
        sources: [],
      );
    }
    final q = question.toLowerCase();
    if (RegExp(r'\b(summarize|summary|overview|main points|key points)\b')
        .hasMatch(q)) {
      final sources = summarize(text);
      return Answer(
        text: sources.map((e) => '• ${e.text}').join('\n\n'),
        sources: sources,
      );
    }
    final sources = retrieve(text, question, limit: 3);
    if (sources.isEmpty) {
      return const Answer(
        text:
            'I could not find relevant information in this document. Try a specific keyword or a question using terms from the document.',
        sources: [],
      );
    }
    return Answer(
      text:
          'Relevant excerpts from your document:\n\n${sources.map((e) => '• ${e.text}').join('\n\n')}',
      sources: sources,
    );
  }
}
