import 'dart:convert';

import 'package:http/http.dart' as http;

import 'document_intelligence.dart';

class OnlineAssistant {
  Future<Answer> ask({
    required String endpoint,
    required String token,
    required String text,
    required String question,
  }) async {
    final uri = Uri.tryParse(endpoint);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw ArgumentError('Use an HTTPS assistant endpoint.');
    }
    final sources = DocumentIntelligence.retrieve(text, question);
    final evidence =
        sources.isEmpty ? DocumentIntelligence.summarize(text) : sources;
    if (evidence.isEmpty) return DocumentIntelligence.answer(text, question);
    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            if (token.isNotEmpty) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'question': question,
            'excerpts':
                evidence.map((e) => {'page': e.page, 'text': e.text}).toList(),
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200)
      throw Exception('AI service returned status ${response.statusCode}.');
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    final answer = map['answer'] as String?;
    if (answer == null || answer.trim().isEmpty)
      throw Exception('Empty answer from AI service.');
    return Answer(text: answer, sources: evidence, online: true);
  }
}
