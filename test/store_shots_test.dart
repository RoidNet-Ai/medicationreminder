// Store-art captures, not regression goldens.
//
// Each frame is this app's own widget tree drawn at phone size and written
// straight to PNG through RepaintBoundary.toImage, so nothing is compared by
// the suite and nothing is redrawn by hand.
//
//   flutter test --dart-define=CAPTURE_MODE=true test/store_shots_test.dart --plain-name "capture en home"
//
// CAPTURE_MODE keeps the ad banner out of a screenshot (AdConfig.captureMode).
// Data is seeded through the same prefs keys AppState reads.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/features/guide/guide_page.dart';
import 'package:medicationreminder/features/home/home_page.dart';
import 'package:medicationreminder/features/log/log_page.dart';
import 'package:medicationreminder/features/program/program_page.dart';
import 'package:medicationreminder/features/report/report_page.dart';
import 'package:medicationreminder/features/settings/settings_page.dart';
import 'package:medicationreminder/data/app_spec.dart';
import 'package:medicationreminder/spec.dart';

Map<String, Object?> _entry(String date, String medicine, int taken, int missed,
        int side, String mood, String note) =>
    {
      'date': '${date}T09:00:00.000',
      'values': {
        'medicine': medicine,
        'taken': taken,
        'missed': missed,
        'side': side,
        'mood': mood,
      },
      'note': note,
    };

final _entriesEn = [
  _entry('2026-12-19', 'Metformin 500', 2, 0, 2, 'ok', 'After breakfast and dinner.'),
  _entry('2026-12-18', 'Metformin 500', 2, 0, 3, 'ok', 'Mild stomach ache in the morning.'),
  _entry('2026-12-17', 'Metformin 500', 1, 1, 5, 'hard', 'Missed the evening dose, was out.'),
  _entry('2026-12-16', 'Metformin 500', 2, 0, 1, 'easy', ''),
  _entry('2026-12-15', 'Metformin 500', 2, 0, 2, 'easy', 'Walked after dinner.'),
  _entry('2026-12-14', 'Metformin 500', 2, 0, 4, 'ok', ''),
  _entry('2026-12-13', 'Atorvastatin 20', 1, 0, 0, 'easy', 'Night dose.'),
  _entry('2026-12-12', 'Atorvastatin 20', 1, 0, 1, 'easy', ''),
];

final _entriesAr = [
  _entry('2026-12-19', 'ميتفورمين 500', 2, 0, 2, 'ok', 'بعد الفطور والعشاء.'),
  _entry('2026-12-18', 'ميتفورمين 500', 2, 0, 3, 'ok', 'ألم خفيف في المعدة صباحاً.'),
  _entry('2026-12-17', 'ميتفورمين 500', 1, 1, 5, 'hard', 'فاتتني جرعة المساء، كنت خارج البيت.'),
  _entry('2026-12-16', 'ميتفورمين 500', 2, 0, 1, 'easy', ''),
  _entry('2026-12-15', 'ميتفورمين 500', 2, 0, 2, 'easy', 'مشيت بعد العشاء.'),
  _entry('2026-12-14', 'ميتفورمين 500', 2, 0, 4, 'ok', ''),
  _entry('2026-12-13', 'أتورفاستاتين 20', 1, 0, 0, 'easy', 'جرعة الليل.'),
  _entry('2026-12-12', 'أتورفاستاتين 20', 1, 0, 1, 'easy', ''),
];

/// Where the frames go: the first ancestor holding a store/ directory.
String captureDir() {
  var d = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (Directory('${d.path}/store').existsSync()) return '${d.path}/store/captures';
    d = d.parent;
  }
  return 'store/captures';
}

/// This app bundles no fonts: on a device it draws with the platform's Roboto
/// and falls back to Noto Sans Arabic for Arabic. The test engine has neither,
/// so load the same two families from the SDK and the system, or every frame
/// comes out as black boxes.
Future<ByteData> _fileFont(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.view(bytes.buffer);
}

Future<void> _loadFonts() async {
  const sdk = '/tmp/flutter/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto')
    ..addFont(_fileFont('$sdk/Roboto-Regular.ttf'))
    ..addFont(_fileFont('$sdk/Roboto-Medium.ttf'))
    ..addFont(_fileFont('$sdk/Roboto-Bold.ttf'));
  await roboto.load();
  final arabic = FontLoader('Noto Sans Arabic')
    ..addFont(_fileFont('/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf'));
  await arabic.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(_fileFont('$sdk/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<AppState> _boot({required bool arabic}) async {
  SharedPreferences.setMockInitialValues({
    'entries': jsonEncode(arabic ? _entriesAr : _entriesEn),
    'medicines': jsonEncode(arabic
        ? [
            {'name': 'ميتفورمين 500', 'rule': 'بعد الفطور وبعد العشاء', 'times': ['08:00', '20:00']},
            {'name': 'أتورفاستاتين 20', 'rule': 'ليلاً', 'times': ['22:00']},
            {'name': 'فيتامين د', 'rule': 'مرة أسبوعياً، الأحد', 'times': ['09:00']},
          ]
        : [
            {'name': 'Metformin 500', 'rule': 'After breakfast and after dinner', 'times': ['08:00', '20:00']},
            {'name': 'Atorvastatin 20', 'rule': 'At night', 'times': ['22:00']},
            {'name': 'Vitamin D', 'rule': 'Once a week, Sunday', 'times': ['09:00']},
          ]),
    'steps': <String>['w1s1', 'w1s2', 'w2s1'],
    'onboarded': true,
    'example_cleared': true,
    'locale': arabic ? 'ar' : 'en',
  });
  final state = AppState();
  await state.load();
  return state;
}

void main() {
  setUpAll(() async {
    Directory(captureDir()).createSync(recursive: true);
    await _loadFonts();
  });

  for (final arabic in [false, true]) {
    final screens = <String, Widget Function(AppState)>{
      'home': (s) => HomePage(state: s),
      'log': (s) => LogPage(state: s),
      'program': (s) => ProgramPage(state: s),
      'report': (s) => ReportPage(state: s),
      'guide': (s) => GuidePage(state: s),
      'settings': (s) => SettingsPage(state: s),
    };
    for (final entry in screens.entries) {
      testWidgets('capture ${arabic ? 'ar' : 'en'} ${entry.key}', (tester) async {
        debugDisableShadows = false; // real soft shadows, not solid shapes
        addTearDown(() => debugDisableShadows = true);
        final state = await _boot(arabic: arabic);
        tester.view.physicalSize = const Size(1170, 2900);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildTheme(spec),
              locale: arabic ? const Locale('ar') : const Locale('en'),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: entry.value(state),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 3.0);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('${captureDir()}/${entry.key}${arabic ? '_ar' : ''}.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox.shrink());
      }, timeout: const Timeout(Duration(seconds: 60)));
    }
  }
}
