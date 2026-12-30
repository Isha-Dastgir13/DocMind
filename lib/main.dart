import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'state/app_state.dart';
import 'ui/theme.dart';
import 'ui/home.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: DocMindApp()));
}

class DocMindApp extends ConsumerWidget {
  const DocMindApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(controllerProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DocMind',
      theme: DocMindTheme.light(),
      darkTheme: DocMindTheme.dark(),
      themeMode: controller.themeMode,
      home: const HomeScreen(),
    );
  }
}
