import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../models/document.dart';
import '../services/document_intelligence.dart';
import '../services/export_service.dart';
import '../services/online_assistant.dart';
import '../state/app_state.dart';
import 'theme.dart';

class DocumentDetail extends ConsumerStatefulWidget {
  const DocumentDetail({super.key, required this.documentId});
  final String documentId;
  @override
  ConsumerState<DocumentDetail> createState() => _DocumentDetailState();
}

class _DocumentDetailState extends ConsumerState<DocumentDetail> {
  int tab = 0;

  Future<void> _rename(Document doc) async {
    final input = TextEditingController(text: doc.title);
    String category = doc.category;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Edit document'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: input,
                decoration: const InputDecoration(labelText: 'Title'),
                maxLength: 100,
              ),
              const SizedBox(height: 9),
              DropdownButtonFormField<String>(
                initialValue: category,
                items: categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setLocal(() => category = v!),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (input.text.trim().isNotEmpty)
                  Navigator.pop(ctx, (input.text.trim(), category));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    input.dispose();
    if (result != null && mounted)
      await ref
          .read(controllerProvider)
          .update(doc.copyWith(title: result.$1, category: result.$2));
  }

  Future<void> _delete(Document doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete document?'),
        content: const Text(
          'Its local file and extracted text will be permanently removed from DocMind. Your original file outside the app is not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      try {
        await ref.read(controllerProvider).delete(doc);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) _notice('Could not delete document: $e');
      }
    }
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _menu(String action, Document doc) async {
    try {
      switch (action) {
        case 'rename':
          await _rename(doc);
          break;
        case 'open':
          final result = await OpenFilex.open(doc.path);
          if (result.type != ResultType.done && mounted)
            _notice(result.message);
          break;
        case 'share':
          await ExportService().shareOriginal(doc);
          break;
        case 'pdf':
          await ExportService().exportPdf(doc);
          break;
        case 'delete':
          await _delete(doc);
          break;
      }
    } catch (e) {
      if (mounted) _notice('Action failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(controllerProvider).documents;
    final doc = docs.where((d) => d.id == widget.documentId).firstOrNull;
    if (doc == null)
      return const Scaffold(
        body: Center(child: Text('Document no longer exists.')),
      );
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document'),
        actions: [
          IconButton(
            tooltip: doc.favorite ? 'Unsave' : 'Save',
            onPressed: () => ref
                .read(controllerProvider)
                .update(doc.copyWith(favorite: !doc.favorite)),
            icon: Icon(
              doc.favorite
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (s) => _menu(s, doc),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Edit name / category'),
                ),
              ),
              PopupMenuItem(
                value: 'open',
                child: ListTile(
                  leading: Icon(Icons.open_in_new),
                  title: Text('Open original'),
                ),
              ),
              PopupMenuItem(
                value: 'share',
                child: ListTile(
                  leading: Icon(Icons.share_outlined),
                  title: Text('Share original'),
                ),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf_outlined),
                  title: Text('Export PDF'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Delete document'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 69,
                    decoration: BoxDecoration(
                      color: categoryColor(doc.category).withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          categoryIcon(doc.category),
                          color: categoryColor(doc.category),
                          size: 29,
                        ),
                        Text(
                          doc.extension.toUpperCase(),
                          style: TextStyle(
                            color: categoryColor(doc.category),
                            fontWeight: FontWeight.w800,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.6,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${doc.category} · ${doc.pages} ${doc.pages == 1 ? 'page' : 'pages'} · ${fileSize(doc.sizeBytes)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (doc.demo)
                          Text(
                            'Sample document',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Overview'),
                    icon: Icon(Icons.dashboard_outlined, size: 17),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Text'),
                    icon: Icon(Icons.notes_rounded, size: 17),
                  ),
                  ButtonSegment(
                    value: 2,
                    label: Text('Ask'),
                    icon: Icon(Icons.auto_awesome, size: 17),
                  ),
                ],
                selected: {tab},
                onSelectionChanged: (value) =>
                    setState(() => tab = value.first),
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStatePropertyAll(
                    theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: IndexedStack(
                index: tab,
                children: [
                  _Overview(
                    doc: doc,
                    onAsk: () => setState(() => tab = 2),
                    onText: () => setState(() => tab = 1),
                  ),
                  _ExtractedText(doc: doc),
                  _Chat(doc: doc),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Overview extends ConsumerStatefulWidget {
  const _Overview({
    required this.doc,
    required this.onAsk,
    required this.onText,
  });
  final Document doc;
  final VoidCallback onAsk, onText;
  @override
  ConsumerState<_Overview> createState() => _OverviewState();
}

class _OverviewState extends ConsumerState<_Overview> {
  int page = 0;
  Future<String?>? preview;
  @override
  void initState() {
    super.initState();
    if (widget.doc.extension == 'pdf') _load();
  }

  void _load() {
    preview =
        ref.read(controllerProvider).processor.preview(widget.doc.path, page);
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final theme = Theme.of(context);
    final summary = DocumentIntelligence.summarize(doc.text, limit: 3);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
      children: [
        if (doc.processingNote.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(13),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 19),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    doc.processingNote,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.preview_outlined,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Document preview',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: doc.extension == 'pdf'
                      ? Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          height: 240,
                          width: double.infinity,
                          child: FutureBuilder<String?>(
                            future: preview,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState !=
                                  ConnectionState.done)
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              if (snapshot.hasError || snapshot.data == null)
                                return const Center(
                                  child: Text(
                                    'Preview unavailable. Open the original file.',
                                  ),
                                );
                              return InteractiveViewer(
                                child: Image.file(
                                  File(snapshot.data!),
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                ),
                              );
                            },
                          ),
                        )
                      : doc.extension == 'txt'
                          ? Container(
                              padding: const EdgeInsets.all(15),
                              width: double.infinity,
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: Text(
                                doc.text.replaceAll('\f', '\n'),
                                maxLines: 7,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            )
                          : SizedBox(
                              height: 225,
                              width: double.infinity,
                              child: InteractiveViewer(
                                child: Image.file(
                                  File(doc.path),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Text('Image cannot be displayed.'),
                                  ),
                                ),
                              ),
                            ),
                ),
                if (doc.extension == 'pdf' && doc.pages > 1)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: page > 0
                            ? () => setState(() {
                                  page--;
                                  _load();
                                })
                            : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(
                        'Page ${page + 1} of ${doc.pages}',
                        style: theme.textTheme.bodySmall,
                      ),
                      IconButton(
                        onPressed: page < doc.pages - 1
                            ? () => setState(() {
                                  page++;
                                  _load();
                                })
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    Flexible(
                      child: OutlinedButton.icon(
                        onPressed: widget.onText,
                        icon: const Icon(Icons.notes, size: 17),
                        label: const Text('Full text'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FilledButton.icon(
                        onPressed: widget.onAsk,
                        icon: const Icon(Icons.auto_awesome, size: 17),
                        label: const Text('Ask DocMind'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Key points',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      'On-device',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                if (summary.isEmpty)
                  const Text(
                    'No text was detected. Try a clearer image or edit the extracted text.',
                  )
                else
                  for (final item in summary)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  '),
                          Expanded(
                            child: Text(
                              item.text,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Document information',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 9),
                _Info('Imported', dateLabel(doc.createdAt)),
                _Info('File type', doc.extension.toUpperCase()),
                _Info('Size', fileSize(doc.sizeBytes)),
                _Info('Pages', doc.pages.toString()),
                _Info(
                  'Words',
                  doc.text.trim().isEmpty
                      ? '0'
                      : doc.text.trim().split(RegExp(r'\s+')).length.toString(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _ExtractedText extends ConsumerWidget {
  const _ExtractedText({required this.doc});
  final Document doc;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Extracted text',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Copy text',
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(text: doc.text.replaceAll('\f', '\n')),
                );
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Text copied')));
              },
              icon: const Icon(Icons.copy_outlined),
            ),
            IconButton(
              tooltip: 'Correct extracted text',
              onPressed: () async {
                final value = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _EditText(initial: doc.text),
                  ),
                );
                if (value != null && context.mounted) {
                  await ref
                      .read(controllerProvider)
                      .update(doc.copyWith(text: value));
                }
              },
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        const SizedBox(height: 7),
        if (doc.text.trim().isEmpty)
          const EmptyState(
            icon: Icons.text_snippet_outlined,
            title: 'No text detected',
            subtitle:
                'You can enter or correct the extracted text using the edit button.',
          )
        else
          for (final (index, page) in doc.text.split('\f').indexed)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PAGE ${index + 1}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            letterSpacing: 1,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: 10),
                    SelectableText(
                      page.trim(),
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _EditText extends StatefulWidget {
  const _EditText({required this.initial});
  final String initial;
  @override
  State<_EditText> createState() => _EditTextState();
}

class _EditTextState extends State<_EditText> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial.replaceAll('\f', '\n\n--- DOCMIND PAGE BREAK ---\n\n'),
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Correct text'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(
                  context,
                  controller.text.replaceAll(
                      RegExp(r'\s*--- DOCMIND PAGE BREAK ---\s*'), '\f')),
              child: const Text('Save'),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: const InputDecoration(
                  hintText: 'Enter document text…',
                  helperText:
                      'Keep page-break markers to preserve source page references.'),
            ),
          ),
        ),
      );
}

class _Chat extends ConsumerStatefulWidget {
  const _Chat({required this.doc});
  final Document doc;
  @override
  ConsumerState<_Chat> createState() => _ChatState();
}

class _ChatState extends ConsumerState<_Chat> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final List<(String, Answer)> history = [];
  bool busy = false;
  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _ask([String? suggested]) async {
    final question = (suggested ?? input.text).trim();
    if (question.isEmpty || busy) return;
    final state = ref.read(controllerProvider);
    input.clear();
    setState(() => busy = true);
    Answer result;
    try {
      if (state.useOnline && state.endpoint.isNotEmpty) {
        result = await OnlineAssistant().ask(
          endpoint: state.endpoint,
          token: state.accessToken,
          text: widget.doc.text,
          question: question,
        );
      } else {
        result = DocumentIntelligence.answer(widget.doc.text, question);
      }
    } catch (_) {
      final local = DocumentIntelligence.answer(widget.doc.text, question);
      result = Answer(
        text:
            'Online service was unavailable. Showing local results instead.\n\n${local.text}',
        sources: local.sources,
      );
    }
    if (!mounted) return;
    setState(() {
      history.add((question, result));
      busy = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients)
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final online = ref.watch(controllerProvider).useOnline;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  online ? Icons.cloud_outlined : Icons.lock_outline,
                  size: 17,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    online
                        ? 'Online AI • retrieved excerpts will be sent to your endpoint'
                        : 'On-device assistant • grounded excerpts, no internet required',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.all(20),
            children: [
              if (history.isEmpty) ...[
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.auto_awesome,
                      color: theme.colorScheme.onPrimaryContainer,
                      size: 27,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Ask your document',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 7),
                Text(
                  'Get answers based on the text in this document, with source excerpts.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 17),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final question in [
                      'Summarize this document',
                      'What are the key points?',
                      if (widget.doc.category == 'Finance')
                        'What is the total payment?'
                      else if (widget.doc.category == 'Education')
                        'Explain CPU scheduling'
                      else
                        'What is the deadline?',
                    ])
                      ActionChip(
                        avatar: const Icon(Icons.auto_awesome, size: 14),
                        label: Text(question),
                        onPressed: busy ? null : () => _ask(question),
                      ),
                  ],
                ),
              ],
              for (final (question, answer) in history) ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14, left: 30),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(17),
                        topRight: Radius.circular(17),
                        bottomLeft: Radius.circular(17),
                      ),
                    ),
                    child: Text(
                      question,
                      style: TextStyle(color: theme.colorScheme.onPrimary),
                    ),
                  ),
                ),
                Card(
                  margin: const EdgeInsets.only(bottom: 20, right: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              color: theme.colorScheme.primary,
                              size: 18,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              answer.online ? 'DocMind AI' : 'DocMind • local',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Copy answer',
                              onPressed: () => Clipboard.setData(
                                ClipboardData(text: answer.text),
                              ),
                              icon: const Icon(Icons.copy_outlined, size: 18),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SelectableText(answer.text),
                        if (answer.sources.isNotEmpty) ...[
                          const Divider(height: 24),
                          Text(
                            'SOURCE EXCERPTS',
                            style: theme.textTheme.labelSmall?.copyWith(
                              letterSpacing: .7,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final source in answer.sources)
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              childrenPadding: const EdgeInsets.only(bottom: 8),
                              dense: true,
                              title: Text(
                                'Page ${source.page} · ${source.text}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                              children: [
                                Text(
                                  source.text,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _ask(),
                  decoration: const InputDecoration(
                    hintText: 'Ask a question…',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: busy ? null : () => _ask(),
                tooltip: 'Send question',
                icon: const Icon(Icons.arrow_upward_rounded),
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
