import 'package:material_ui/material_ui.dart';

import '../core/models/planner.dart';
import 'landscape.dart';

const ocean = Color(0xFF244FDA);
const mint = Color(0xFF28DCC2);

ThemeData agahTheme(Brightness mode) {
  final dark = mode == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: ocean, brightness: mode);
  final colors = base.copyWith(
    primary: dark ? const Color(0xffaac7ff) : ocean,
    surface: dark ? const Color(0xff17263c) : Colors.white,
    onSurface: dark ? const Color(0xfff2f6ff) : const Color(0xff112849),
    onSurfaceVariant: dark ? const Color(0xffbac9e4) : const Color(0xff51647f),
    outlineVariant: dark ? const Color(0xff34435d) : const Color(0xffdfe6f1),
    surfaceContainerLow: dark
        ? const Color(0xff1f3049)
        : const Color(0xfff3f6fc),
    surfaceContainerHighest: dark
        ? const Color(0xff2e415e)
        : const Color(0xffe1e8f6),
    onPrimary: dark ? const Color(0xff102e6d) : Colors.white,
    primaryContainer: dark ? const Color(0xff263f74) : const Color(0xffe5ecff),
    onPrimaryContainer: dark
        ? const Color(0xffe4edff)
        : const Color(0xff183d9f),
    secondaryContainer: dark
        ? const Color(0xff1b4551)
        : const Color(0xffd9f5ef),
    onSecondaryContainer: dark
        ? const Color(0xffadf5e4)
        : const Color(0xff075951),
    secondary: dark ? mint : const Color(0xff00766f),
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(15),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  return ThemeData(
    fontFamily: 'Vazirmatn',
    useMaterial3: true,
    brightness: mode,
    colorScheme: colors,
    scaffoldBackgroundColor: dark
        ? const Color(0xff0d182b)
        : const Color(0xfff3f6fb),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      border: border,
      enabledBorder: border,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 1.7),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        backgroundColor: ocean,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, thickness: 1),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: colors.outlineVariant),
      backgroundColor: colors.surface,
      selectedColor: colors.primaryContainer,
      labelStyle: TextStyle(
        color: colors.onSurface,
        fontFamily: 'Vazirmatn',
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        side: BorderSide(color: colors.primary.withValues(alpha: .38)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    ),
    appBarTheme: AppBarTheme(
      titleTextStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: colors.onSurface,
      ),
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: colors.outlineVariant)),

      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
    ),
  );
}

IconData iconFor(Role role) => switch (role) {
  Role.pupil => Icons.backpack_outlined,
  Role.teacher => Icons.co_present_outlined,
  Role.custom => Icons.person_outline_rounded,
  Role.principal => Icons.domain_rounded,
  Role.student => Icons.school_outlined,
  Role.lecturer => Icons.history_edu_rounded,
};

class Brand extends StatelessWidget {
  const Brand({super.key, this.size = 38});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .25),
      boxShadow: [
        BoxShadow(
          color: ocean.withValues(alpha: .13),
          blurRadius: size * .25,
          offset: Offset(0, size * .08),
        ),
      ],
    ),
    child: const CustomPaint(painter: AgahMark()),
  );
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 38, this.paired = false});
  final double size;
  final bool paired;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Brand(size: size),
        SizedBox(width: size * .26),
        Text(
          'Agah',
          style: TextStyle(
            fontSize: size * .55,
            fontWeight: FontWeight.w900,
            letterSpacing: size * .042,
            height: 1.2,
          ),
        ),
        if (paired) ...[
          Container(
            margin: EdgeInsets.symmetric(horizontal: size * .3),
            width: 1,
            height: size * .60,
            color: Theme.of(context).dividerColor,
          ),
          Text(
            'آگاه',
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: size * .55, fontWeight: FontWeight.w800),
          ),
        ],
      ],
    ),
  );
}

class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff193560).withValues(alpha: .04),
            offset: const Offset(0, 6),
            blurRadius: 24,
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class Caption extends StatelessWidget {
  const Caption(this.text, {super.key, this.center = false});
  final String text;
  final bool center;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: center ? TextAlign.center : TextAlign.start,
    style: TextStyle(
      fontSize: 14,
      height: 1.6,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.width = 540,
    this.controller,
    this.center = false,
  });
  final Widget child;
  final double width;
  final bool center;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: center ? Alignment.center : Alignment.topCenter,
      child: SingleChildScrollView(
        controller: controller,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}
