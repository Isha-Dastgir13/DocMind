import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import 'theme.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(controllerProvider);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text('Settings', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 7),
        const Text('Make your document workspace yours.'),
        const SizedBox(height: 20),
        Text(
          'APPEARANCE',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.brightness_auto_outlined),
                title: const Text('Theme'),
                subtitle: Text(switch (state.themeMode) {
                  ThemeMode.system => 'System default',
                  ThemeMode.light => 'Light',
                  ThemeMode.dark => 'Dark',
                }),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 0, 13, 15),
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto, size: 16),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined, size: 16),
                    ),
                  ],
                  selected: {state.themeMode},
                  onSelectionChanged: (v) => state.setTheme(v.first),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'INTELLIGENCE & PRIVACY',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.shield_outlined),
                title: Text('Local first'),
                subtitle: Text(
                  'Files and extracted text stay in your app storage by default. OCR and local search run on your device.',
                ),
              ),
              const Divider(height: 1, indent: 15, endIndent: 15),
              ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: const Text('Optional online AI'),
                subtitle: Text(
                  state.useOnline
                      ? 'Enabled for this session'
                      : 'Disabled • local intelligence available',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const _AssistantSettings()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'ABOUT',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              const ListTile(
                leading: AppLogo(size: 39),
                title: Text('DocMind'),
                subtitle: Text('Version 1.0.0 • Flutter for Android'),
              ),
              const Divider(height: 1, indent: 15, endIndent: 15),
              ListTile(
                leading: const Icon(Icons.delete_sweep_outlined),
                title: const Text('Remove sample documents'),
                subtitle: const Text('Keep only your own imported documents.'),
                onTap: () async {
                  final samples = state.documents.where((d) => d.demo).toList();
                  for (final sample in samples) {
                    await state.delete(sample);
                  }
                  if (context.mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${samples.length} sample documents removed.',
                        ),
                      ),
                    );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AssistantSettings extends ConsumerStatefulWidget {
  const _AssistantSettings();
  @override
  ConsumerState<_AssistantSettings> createState() => _AssistantSettingsState();
}

class _AssistantSettingsState extends ConsumerState<_AssistantSettings> {
  late final TextEditingController endpoint;
  late final TextEditingController token;
  late bool enabled;
  @override
  void initState() {
    super.initState();
    final state = ref.read(controllerProvider);
    endpoint = TextEditingController(text: state.endpoint);
    token = TextEditingController(text: state.accessToken);
    enabled = state.useOnline;
  }

  @override
  void dispose() {
    endpoint.dispose();
    token.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final uri = Uri.tryParse(endpoint.text.trim());
    if (enabled &&
        (uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid HTTPS endpoint.')),
      );
      return;
    }
    await ref
        .read(controllerProvider)
        .setAssistant(endpoint.text, token.text, enabled);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Online AI')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Connect your own assistant',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            const Text(
              'DocMind works without internet. For generated answers, deploy the optional backend included in the source repository and enter its HTTPS endpoint below.',
            ),
            const SizedBox(height: 18),
            Card(
              margin: EdgeInsets.zero,
              child: SwitchListTile(
                title: const Text('Enable online answers'),
                subtitle: const Text(
                  'Questions and selected text excerpts will be sent to the configured service.',
                ),
                value: enabled,
                onChanged: (v) => setState(() => enabled = v),
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: endpoint,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'HTTPS endpoint',
                hintText: 'https://your-service.example/ask',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: token,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Backend access token',
                helperText: 'Stored in memory only for this session',
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Only enable this feature for a service you trust. Do not send private documents to an untrusted endpoint. The AI provider key must remain on your server.',
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _save, child: const Text('Save settings')),
          ],
        ),
      );
}
