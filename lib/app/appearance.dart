import 'package:material_ui/material_ui.dart';

import '../core/localization/strings.dart';
import 'theme.dart';

class Appearance extends InheritedWidget {
  const Appearance({
    super.key,
    required this.mode,
    required this.setMode,
    required super.child,
  });
  final ThemeMode mode;
  final ValueChanged<ThemeMode> setMode;
  static Appearance of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Appearance>()!;
  @override
  bool updateShouldNotify(Appearance oldWidget) => mode != oldWidget.mode;
}

class DisplayMenu extends StatelessWidget {
  const DisplayMenu({super.key});
  @override
  Widget build(BuildContext context) {
    final a = Appearance.of(context);
    final t = context.t;
    final s = Theme.of(context).colorScheme;
    final options = <ThemeMode, (IconData, String)>{
      ThemeMode.system: (
        Icons.brightness_auto_outlined,
        t.say('Use device setting', 'مطابق دستگاه', 'د وسیلې له مخې'),
      ),
      ThemeMode.light: (
        Icons.light_mode_outlined,
        t.say('Light', 'روشن', 'روښانه'),
      ),
      ThemeMode.dark: (
        Icons.dark_mode_outlined,
        t.say('Dark', 'تاریک', 'تیاره'),
      ),
    };
    return PopupMenuButton<ThemeMode>(
      key: const Key('appearance'),
      tooltip: t.say('Appearance', 'ظاهر برنامه', 'بڼه'),
      onSelected: a.setMode,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: s.outlineVariant),
      ),
      color: s.surface,
      offset: const Offset(0, 6),
      itemBuilder: (_) => [
        for (final item in options.entries)
          PopupMenuItem(
            key: Key('mode-${item.key.name}'),
            value: item.key,
            child: Semantics(
              selected: a.mode == item.key,
              child: Row(
                children: [
                  Icon(item.value.$1, color: s.primary, size: 21),
                  const SizedBox(width: 12),
                  Expanded(child: Text(item.value.$2)),
                  if (a.mode == item.key)
                    Icon(Icons.check_rounded, color: s.primary, size: 20),
                ],
              ),
            ),
          ),
      ],
      icon: Icon(
        Theme.of(context).brightness == Brightness.dark
            ? Icons.dark_mode_outlined
            : Icons.light_mode_outlined,
      ),
    );
  }
}

class LaunchScreen extends StatelessWidget {
  const LaunchScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: Color(0xff193d9e),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Brand(size: 92),
          SizedBox(height: 14),
          Text(
            'آگاه | Agah',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              letterSpacing: 4,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 18),
          SizedBox(
            width: 88,
            child: LinearProgressIndicator(
              minHeight: 3,
              color: mint,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    ),
  );
}

// Enter once per screen or selected item without retaining an outgoing form.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (_, value, element) => Transform.translate(
        offset: Offset(0, 9 * (1 - value)),
        child: Opacity(opacity: .45 + .55 * value, child: element),
      ),
      child: child,
    );
  }
}
