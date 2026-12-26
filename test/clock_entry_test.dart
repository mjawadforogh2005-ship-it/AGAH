import 'package:agah/core/models/clock_draft.dart';
import 'package:agah/core/models/planner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show by, mount, tap, TestStore;
import 'access_test.dart' show background;

void main() {
  test('Every stored minute round-trips, including midnight, noon and the 24:00 boundary', () {
    final start = ClockDraft(), end = ClockDraft(null, true);
    addTearDown(start.dispose);
    addTearDown(end.dispose);
    for (int n = 0; n <= 1440; n++) {
      final d = n == 1440 ? end : start;
      d.setMinutes(n);
      d.format(true);
      expect(d.value, n);
      expect(d.pm, n >= 720 && n < 1440);
      d.format(false);
      expect(d.value, n);
    }
    start.clear();
    start.format(true);
    start.paste('۰۸:۳۰');
    expect(start.value, 510);
    start.paste('16:45');
    expect(start.value, 1005);
    start.paste('25:12');
    expect(start.value, isNull);
    start.paste('٠٠:٠٠');
    expect(start.value, 0);
    end.format(true);
    end.paste('12:00');
    expect(end.value, 1440);
  });
  for (final language in Language.values) {
    testWidgets(
      'Noon to 2 PM in ${language.name}, automatic minute focus and Home preserves the draft',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 780);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final store = TestStore();
        await store.saveProfile(
          Profile(
            name: 'Test',
            role: Role.teacher,
            language: language,
            grades: [10],
            detail: 'Web Technology 2',
          ),
        );
        await mount(tester, store);
        await tap(tester, 'day-1');
        await tap(tester, 'add-lesson');
        String content(String id) =>
            tester.widget<TextField>(by(id)).controller!.text;
        await tester.enterText(by('group'), 'Korkem campus (209)');
        await tester.enterText(
          by('from'),
          language == Language.fa ? '۱۲' : '12',
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(by('from-minute')).focusNode!.hasFocus,
          isTrue,
        );
        expect(
          tester
              .widget<TextField>(by('from-minute'))
              .controller!
              .selection
              .textInside(content('from-minute')),
          '00',
        );
        await tester.enterText(by('from-minute'), '00');
        await tap(tester, 'from-pm');
        await tester.enterText(by('to'), '02');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(by('to-minute')).focusNode!.hasFocus,
          isTrue,
        );
        await tester.enterText(by('to-minute'), '٠٠');
        await tap(tester, 'to-am');
        await tap(tester, 'save-lesson');
        expect(store.value.lessons, isEmpty);
        await tap(tester, 'to-pm');
        await background(tester);
        expect(by('entry-code'), findsNothing);
        expect(find.text('Korkem campus (209)'), findsOneWidget);
        await tap(tester, 'format-24');
        expect(content('from'), '12');
        expect(content('to'), '14');
        expect(by('to-pm'), findsNothing);
        await tap(tester, 'format-12');
        expect(content('to'), '02');
        await tap(tester, 'save-lesson');
        final item = store.value.lessons.single;
        expect(item.start, 720);
        expect(item.end, 840);
        expect(item.group, 'Korkem campus (209)');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
