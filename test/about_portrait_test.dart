import 'package:agah/core/models/planner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'design_test.dart' show fixture, boot, k, press;

void main() {
  for (final language in Language.values) {
    testWidgets('Portrait only beside developer name, ${language.name}', (
      tester,
    ) async {
      final db = await fixture();
      await boot(tester, db, width: 360, height: 740);
      await press(tester, 'welcome-${language.name}');
      expect(k('developer-portrait'), findsNothing);
      await press(tester, 'about-agah');
      await tester.scrollUntilVisible(
        k('creator'),
        130,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('MJF'), findsNothing);
      expect(k('developer-portrait'), findsOneWidget);
      final region = tester.getRect(k('developer-portrait'));
      expect(region.size, const Size.square(58));
      final name = tester.getRect(k('creator'));
      // The English bio wraps to more lines. The portrait is centred on
      // the complete developer block in both text directions.
      final developerBlock = find
          .ancestor(of: k('creator'), matching: find.byType(Column))
          .first;
      final details = tester.getRect(developerBlock);
      expect(region.center.dy, closeTo(details.center.dy, 1));
      expect(region.overlaps(details), isFalse);
      expect(
        language == Language.en
            ? region.right < name.left
            : region.left > name.right,
        isTrue,
      );
      expect(region.overlaps(name), isFalse);
      expect(
        find.descendant(
          of: k('developer-portrait'),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      final frame = find.descendant(
        of: k('developer-portrait'),
        matching: find.byType(Align),
      );
      final crop = tester.widget<Align>(frame.first);
      expect(crop.alignment, Alignment.topLeft);
      // Reject a regression to the previous 756px face-only crop.
      expect(1865 * crop.widthFactor!, closeTo(1200, 0.001));
      expect(1351 * crop.heightFactor!, closeTo(1200, 0.001));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(k('developer-portrait'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
