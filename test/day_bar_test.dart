import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/data/app_spec.dart';
import 'package:medicationreminder/features/program/program_page.dart';

Widget _host(Widget page, String lang) {
  const size = Size(390, 844);
  return MaterialApp(
    theme: buildTheme(spec),
    home: MediaQuery(
      data: const MediaQueryData(size: size),
      child: Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: page,
      ),
    ),
  );
}

void main() {
  testWidgets('a logged day draws a filled bar, not a blank row', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 8);
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'en',
      'flags': '{}',
      'medicines': jsonEncode([
        {
          'name': 'Ramipril',
          'rule': 'Take it as soon as you remember.',
          'times': ['08:00'],
        },
      ]),
      'entries': jsonEncode([
        {
          'date': today.toIso8601String(),
          'values': {
            'dose': '08:00|ramipril',
            'medicine': 'Ramipril',
            'taken': 1,
          },
          'note': '',
        },
      ]),
    });
    final state = AppState();
    await state.load();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(ProgramPage(state: state), 'en'));
    await tester.pump(const Duration(milliseconds: 400));

    final primary = buildTheme(spec).colorScheme.primary;
    final bars = <RenderBox>[];
    var primaryBars = 0;
    for (final element in find.byType(ColoredBox).evaluate()) {
      final widget = element.widget as ColoredBox;
      final box = element.renderObject! as RenderBox;
      if (box.size.height != 8) continue;
      bars.add(box);
      if (widget.color == primary) primaryBars++;
    }
    // Seven day rows, each drawn: a bar that collapsed to nothing is the bug
    // this guards, and it looked like an empty row rather than an error.
    expect(bars, hasLength(7));
    expect(bars.every((box) => box.size.width > 0), isTrue);
    expect(primaryBars, 1);
    expect(find.text('1 of 1 taken'), findsOneWidget);
  });

  testWidgets('with no times set the week says so instead of counting zeros',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'en',
      'flags': '{}',
    });
    final state = AppState();
    await state.load();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(ProgramPage(state: state), 'en'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('No times yet'), findsOneWidget);
    expect(find.textContaining('of 0 doses'), findsNothing);
    expect(find.textContaining('of 0 taken'), findsNothing);
  });
}
