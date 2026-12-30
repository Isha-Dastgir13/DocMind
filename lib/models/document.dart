class Document {
  const Document({
    required this.id,
    required this.title,
    required this.path,
    required this.extension,
    required this.text,
    required this.category,
    required this.createdAt,
    required this.pages,
    required this.sizeBytes,
    this.favorite = false,
    this.demo = false,
    this.processingNote = '',
  });

  final String id, title, path, extension, text, category;
  final DateTime createdAt;
  final int pages, sizeBytes;
  final bool favorite, demo;
  final String processingNote;

  Document copyWith({
    String? title,
    String? text,
    String? category,
    bool? favorite,
  }) =>
      Document(
        id: id,
        title: title ?? this.title,
        path: path,
        extension: extension,
        text: text ?? this.text,
        category: category ?? this.category,
        createdAt: createdAt,
        pages: pages,
        sizeBytes: sizeBytes,
        favorite: favorite ?? this.favorite,
        demo: demo,
        processingNote: processingNote,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'path': path,
        'extension': extension,
        'content': text,
        'category': category,
        'created_at': createdAt.toIso8601String(),
        'pages': pages,
        'size_bytes': sizeBytes,
        'favorite': favorite ? 1 : 0,
        'demo': demo ? 1 : 0,
        'processing_note': processingNote,
      };

  factory Document.fromMap(Map<String, Object?> m) => Document(
        id: m['id'] as String,
        title: m['title'] as String,
        path: m['path'] as String,
        extension: m['extension'] as String,
        text: m['content'] as String,
        category: m['category'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        pages: m['pages'] as int,
        sizeBytes: m['size_bytes'] as int,
        favorite: m['favorite'] == 1,
        demo: m['demo'] == 1,
        processingNote: m['processing_note'] as String? ?? '',
      );
}

const categories = ['Education', 'Work', 'Finance', 'Personal', 'Other'];
