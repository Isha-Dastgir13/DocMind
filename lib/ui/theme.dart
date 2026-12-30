import 'package:flutter/material.dart';

class DocMindTheme {
  static const ink = Color(0xFF18243A);
  static const primary = Color(0xFF254574);
  static const amber = Color(0xFFF5C970);
  static const navy = Color(0xFF15243D);
  static ThemeData light() => _theme(Brightness.light);
  static ThemeData dark() => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: dark ? const Color(0xFFAFCBED) : primary,
      onPrimary: dark ? const Color(0xFF15243D) : Colors.white,
      primaryContainer:
          dark ? const Color(0xFF263D5F) : const Color(0xFFDFE8F6),
      onPrimaryContainer:
          dark ? const Color(0xFFDFE8F6) : const Color(0xFF203D69),
      secondary: dark ? amber : const Color(0xFF8C5C0D),
      onSecondary: dark ? const Color(0xFF302006) : Colors.white,
      secondaryContainer:
          dark ? const Color(0xFF5B441B) : const Color(0xFFF7E4BA),
      onSecondaryContainer:
          dark ? const Color(0xFFFFE4AC) : const Color(0xFF63430B),
      tertiary: dark ? const Color(0xFFFFB7A2) : const Color(0xFF9A4B32),
      tertiaryContainer:
          dark ? const Color(0xFF563023) : const Color(0xFFF9E5DC),
      onTertiaryContainer:
          dark ? const Color(0xFFFFDCCC) : const Color(0xFF773522),
      surface: dark ? const Color(0xFF192334) : Colors.white,
      onSurface: dark ? const Color(0xFFF1F3F6) : ink,
      onSurfaceVariant:
          dark ? const Color(0xFFB9C2D1) : const Color(0xFF526070),
      surfaceContainerHighest:
          dark ? const Color(0xFF2B3646) : const Color(0xFFE8ECF0),
      surfaceTint: dark ? const Color(0xFFAFCBED) : primary,
      outline: dark ? const Color(0xFF8997A8) : const Color(0xFF798495),
      outlineVariant: dark ? const Color(0xFF3B495D) : const Color(0xFFD9DFE7),
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
    );
    return base.copyWith(
      scaffoldBackgroundColor:
          dark ? const Color(0xFF101722) : const Color(0xFFF5F6F8),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: colors.onSurface,
          letterSpacing: -.6,
        ),
      ),
      textTheme: base.textTheme.copyWith(
        displaySmall: base.textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1.7,
        ),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -.5,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          base.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant.withValues(alpha: .65),
      ),
    );
  }
}

Color categoryColor(String category) => switch (category) {
      'Education' => const Color(0xFF3669A6),
      'Work' => const Color(0xFF405A7B),
      'Finance' => const Color(0xFFA36C15),
      'Personal' => const Color(0xFFA34D38),
      _ => const Color(0xFF69778A),
    };
IconData categoryIcon(String category) => switch (category) {
      'Education' => Icons.school_outlined,
      'Work' => Icons.work_outline_rounded,
      'Finance' => Icons.receipt_long_outlined,
      'Personal' => Icons.person_outline_rounded,
      _ => Icons.description_outlined,
    };

String fileSize(int n) => n < 1024
    ? '$n B'
    : n < 1024 * 1024
        ? '${(n / 1024).toStringAsFixed(1)} KB'
        : '${(n / (1024 * 1024)).toStringAsFixed(1)} MB';
String dateLabel(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 42});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: DocMindTheme.primary,
          borderRadius: BorderRadius.circular(size * .3),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.description_outlined,
                color: Colors.white, size: size * .55),
            Positioned(
              top: size * .12,
              right: size * .1,
              child: Icon(
                Icons.auto_awesome,
                color: DocMindTheme.amber,
                size: size * .28,
              ),
            ),
          ],
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });
  final IconData icon;
  final String title, subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                icon,
                size: 36,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      );
}
