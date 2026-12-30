import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../models/document.dart';
import '../services/document_intelligence.dart';
import '../state/app_state.dart';
import 'document_detail.dart';
import 'settings.dart';
import 'theme.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int tab = 0;
  String filter = 'All';
  String query = '';
  final searchController = TextEditingController();
  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  bool newest = true;

  Future<void> _import({bool camera = false, bool gallery = false}) async {
    final controller = ref.read(controllerProvider);
    try {
      if (camera || gallery) {
        final picked = await ImagePicker().pickImage(
          source: camera ? ImageSource.camera : ImageSource.gallery,
          imageQuality: 90,
          maxWidth: 2400,
        );
        if (picked == null) return;
        final extension = p.extension(picked.path).toLowerCase();
        await controller.importFile(
          picked.path,
          'Scan ${DateTime.now().toIso8601String().substring(0, 16).replaceAll(':', '-')}${extension.isEmpty ? '.jpg' : extension}',
        );
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'txt'],
          allowMultiple: false,
        );
        if (result == null) return;
        final file = result.files.single;
        if (file.path == null)
          throw Exception('This file could not be accessed.');
        await controller.importFile(file.path!, file.name);
      }
      if (!mounted) return;
      setState(() {
        tab = 0;
        filter = 'All';
        newest = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document added to your library.')),
      );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Import failed: $e')));
    }
  }

  void _showImport() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add a document',
                style: Theme.of(ctx)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _ImportOption(
                icon: Icons.document_scanner_outlined,
                title: 'Scan with camera',
                subtitle: 'Capture a page and extract its text',
                onTap: () {
                  Navigator.pop(ctx);
                  _import(camera: true);
                },
              ),
              _ImportOption(
                icon: Icons.upload_file_outlined,
                title: 'Import a file',
                subtitle: 'PDF, JPG, PNG or TXT • up to 30 MB',
                onTap: () {
                  Navigator.pop(ctx);
                  _import();
                },
              ),
              _ImportOption(
                icon: Icons.photo_library_outlined,
                title: 'Import an image',
                subtitle: 'Choose a photo from your gallery',
                onTap: () {
                  Navigator.pop(ctx);
                  _import(gallery: true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(Document doc) => Navigator.of(
        context,
      ).push(MaterialPageRoute(
          builder: (_) => DocumentDetail(documentId: doc.id)));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(controllerProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(
          children: [
            const AppLogo(size: 43),
            const SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DocMind', style: theme.textTheme.titleLarge),
                const Text(
                  'YOUR DOCUMENT WORKSPACE',
                  style: TextStyle(
                    fontSize: 8.8,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              tooltip: 'Settings',
              onPressed: () => setState(() => tab = 3),
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            top: false,
            bottom: false,
            child: state.loading
                ? const Center(child: CircularProgressIndicator())
                : state.error != null
                    ? Center(
                        child: EmptyState(
                          icon: Icons.error_outline,
                          title: 'Something went wrong',
                          subtitle: state.error!,
                        ),
                      )
                    : switch (tab) {
                        0 => _library(state.documents),
                        1 => _search(state.documents),
                        2 => _saved(state.documents),
                        _ => const SettingsPage(),
                      },
          ),
          if (state.importing)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(26),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 20),
                          Text(
                            'Reading your document',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          const Text('Extracting and organizing text…'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: tab == 0 && !state.importing
          ? FloatingActionButton.extended(
              heroTag: 'import',
              onPressed: _showImport,
              icon: const Icon(Icons.add),
              label: const Text('Add document'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _library(List<Document> documents) {
    final theme = Theme.of(context);
    final items = documents
        .where((d) => filter == 'All' || d.category == filter)
        .toList();
    if (!newest)
      items.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    final saved = documents.where((d) => d.favorite).length;
    final pages = documents.fold<int>(0, (sum, d) => sum + d.pages);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 105),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14233E), Color(0xFF2A4B78)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -12,
                top: -12,
                child: Icon(
                  Icons.auto_awesome_mosaic_outlined,
                  size: 124,
                  color: Colors.white.withValues(alpha: .09),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF5C970),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'PRIVATE BY DESIGN',
                        style: TextStyle(
                          color: Color(0xFFF5C970),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your documents,\nunderstood.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Scan, search and ask questions about any document.',
                    style: TextStyle(
                      color: Color(0xFFD9E3F2),
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _import(camera: true),
                        icon: const Icon(
                          Icons.document_scanner_outlined,
                          size: 19,
                        ),
                        label: const Text('Scan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF5C970),
                          foregroundColor: DocMindTheme.navy,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _import(),
                        icon: const Icon(Icons.upload_file_rounded, size: 19),
                        label: const Text('Import'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF7790B4)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            Expanded(
              child: _Metric(
                icon: Icons.folder_open_rounded,
                number: documents.length.toString(),
                label: 'Documents',
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _Metric(
                icon: Icons.article_outlined,
                number: pages.toString(),
                label: 'Pages',
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _Metric(
                icon: Icons.bookmark_border,
                number: saved.toString(),
                label: 'Saved',
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            Expanded(
              child: Text('Your library', style: theme.textTheme.titleLarge),
            ),
            IconButton(
              onPressed: () => setState(() => newest = !newest),
              tooltip: newest ? 'Sort by name' : 'Sort by newest',
              icon: Icon(
                newest ? Icons.sort_rounded : Icons.sort_by_alpha_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in ['All', ...categories])
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: filter == c,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => filter = c),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          EmptyState(
            icon: Icons.folder_off_outlined,
            title: 'No documents here',
            subtitle: 'Import your first file to start building your library.',
            action: FilledButton(
              onPressed: _showImport,
              child: const Text('Add a document'),
            ),
          )
        else
          for (final doc in items)
            DocumentCard(doc: doc, onTap: () => _open(doc)),
      ],
    );
  }

  Widget _search(List<Document> documents) {
    final results = documents
        .map(
          (d) => (doc: d, score: DocumentIntelligence.searchScore(d, query)),
        )
        .where((row) => row.score > 0)
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(
          'Find anything',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 7),
        Text(
          'Search titles, categories and extracted document text.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          autofocus: false,
          onChanged: (v) => setState(() => query = v),
          controller: searchController,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Search your documents…',
          ),
        ),
        const SizedBox(height: 18),
        if (query.isEmpty) ...[
          const Text(
            'TRY SEARCHING',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in [
                'Deadline',
                'Payment',
                'CPU scheduling',
                'Project',
              ])
                ActionChip(
                  label: Text(q),
                  onPressed: () => setState(() {
                    query = q;
                    searchController.text = q;
                  }),
                ),
            ],
          ),
          const EmptyState(
            icon: Icons.manage_search_rounded,
            title: 'Search with context',
            subtitle:
                'Search matches related keywords and ranks documents by relevance.',
          ),
        ] else if (results.isEmpty)
          const EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matching documents',
            subtitle: 'Try a different keyword or a shorter search.',
          )
        else ...[
          Text(
            '${results.length} ${results.length == 1 ? 'result' : 'results'}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (final result in results)
            DocumentCard(
              doc: result.doc,
              onTap: () => _open(result.doc),
              excerpt: DocumentIntelligence.retrieve(
                result.doc.text,
                query,
                limit: 1,
              ).firstOrNull?.text,
            ),
        ],
      ],
    );
  }

  Widget _saved(List<Document> docs) {
    final items = docs.where((d) => d.favorite).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(
          'Saved documents',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 7),
        const Text('Keep important documents close at hand.'),
        const SizedBox(height: 20),
        if (items.isEmpty)
          const EmptyState(
            icon: Icons.bookmark_border_rounded,
            title: 'Nothing saved yet',
            subtitle: 'Tap the bookmark on a document to save it here.',
          )
        else
          for (final doc in items)
            DocumentCard(doc: doc, onTap: () => _open(doc)),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.number,
    required this.label,
  });
  final IconData icon;
  final String number, label;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: .5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(height: 9),
            Text(
              number,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
}

class _ImportOption extends StatelessWidget {
  const _ImportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 5, horizontal: 0),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
}

class DocumentCard extends ConsumerWidget {
  const DocumentCard({
    super.key,
    required this.doc,
    required this.onTap,
    this.excerpt,
  });
  final Document doc;
  final VoidCallback onTap;
  final String? excerpt;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = categoryColor(doc.category);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 49,
                height: 58,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(categoryIcon(doc.category), color: color, size: 23),
                    const SizedBox(height: 2),
                    Text(
                      doc.extension.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${doc.category} · ${doc.pages} ${doc.pages == 1 ? 'page' : 'pages'} · ${fileSize(doc.sizeBytes)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (doc.demo)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Sample document',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    if (excerpt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          excerpt!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: doc.favorite ? 'Remove bookmark' : 'Save document',
                onPressed: () => ref
                    .read(controllerProvider)
                    .update(doc.copyWith(favorite: !doc.favorite)),
                icon: Icon(
                  doc.favorite
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: doc.favorite
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
