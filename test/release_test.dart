import 'dart:io';

import 'package:agah/core/localization/strings.dart';
import 'package:agah/core/models/planner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'design_test.dart' show boot, fixture, k, press;

void main() {
  for (final lang in Language.values) {
    testWidgets(
      'Privacy before enrolment and in saved profile in ${lang.name}',
      (tester) async {
        final db = await fixture();
        await boot(tester, db, width: 320, height: 578);
        await press(tester, 'welcome-${lang.name}');
        await press(tester, 'privacy-open');
        final title = Strings(lang).say('Privacy', 'حریم خصوصی', 'محرمیت');
        expect(find.text(title), findsOneWidget);
        expect(find.textContaining('.agah'), findsOneWidget);
        await tester.ensureVisible(k('legal-notices'));
        await tester.pumpAndSettle();
        // pageBack() searches for the English tooltip, even in RTL locales.
        expect(find.byType(BackButton), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect((await db.read()).profile, isNull);
        await tester.pumpWidget(const SizedBox());
        final enrolled = db;
        await enrolled.saveProfile(
          Profile(
            role: Role.teacher,
            language: lang,
            name: 'Farah',
            detail: 'Math',
            grades: [10],
          ),
        );
        await enrolled.saveLesson(
          Lesson(
            title: 'Mathematics',
            day: DateTime.now().weekday,
            start: 420,
            end: 470,
            group: '10 A',
          ),
        );
        await boot(tester, enrolled, width: 355, height: 651);
        await press(tester, 'privacy-open');
        expect(find.text(title), findsOneWidget);
        // pageBack() searches for the English tooltip, even in RTL locales.
        expect(find.byType(BackButton), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect((await enrolled.read()).lessons.single.title, 'Mathematics');
        expect(tester.takeException(), isNull);
      },
    );
  }
  test('Android release separates previews, denies automatic backup and uses no debug signing', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final xml = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(gradle, contains('applicationIdSuffix = ".preview"'));
    expect(gradle, contains('applicationIdSuffix = ".mint"'));
    expect(gradle, contains('versionNameSuffix = "-mint"'));
    expect(gradle, contains('signingConfig = null'));
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
    expect(xml, contains('android:allowBackup="false"'));
    expect(xml, isNot(contains('android.permission.INTERNET')));
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final domain in [
      'database',
      'file',
      'root',
      'sharedpref',
      'external',
    ]) {
      expect('domain="$domain"'.allMatches(rules), hasLength(2));
    }
  });
}
