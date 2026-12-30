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
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/monetize/billing.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/features/clinic/clinic_sheet_page.dart';
import 'package:medicationreminder/features/guide/guide_page.dart';
import 'package:medicationreminder/features/home/home_page.dart';
import 'package:medicationreminder/features/log/log_page.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';
import 'package:medicationreminder/features/medicines/medicines_page.dart';
import 'package:medicationreminder/features/program/program_page.dart';
import 'package:medicationreminder/features/report/report_page.dart';
import 'package:medicationreminder/features/settings/settings_page.dart';
import 'package:medicationreminder/data/app_spec.dart';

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

/// A dose logged the way the app logs it now: one entry per dose, carrying the
/// dose key the rail writes. The dated entries below keep the older shape (one
/// row for a day, no key), which is what every existing user's stored history
/// looks like after the migration.
Map<String, Object?> _dose(String date, String medicine, String clock) => {
      'date': '${date}T$clock:12.000',
      'values': {
        'medicine': medicine,
        'dose': '$clock|${medicine.trim().toLowerCase()}',
        'taken': 1,
        'missed': 0,
      },
      'note': '',
    };

final _entriesEn = [
  // Today, at the shot's own pinned hour: the morning doses are logged and the
  // evening is still ahead, which is the day the app is for. A capture shot at
  // breakfast time printed "0 / 4" over every frame - a zero on the store page.
  _dose('2026-12-22', 'Metformin 500', '08:00'),
  _dose('2026-12-22', 'Vitamin D', '09:00'),
  _dose('2026-12-21', 'Metformin 500', '08:00'),
  _dose('2026-12-21', 'Metformin 500', '20:00'),
  _dose('2026-12-20', 'Metformin 500', '08:00'),
  _dose('2026-12-20', 'Vitamin D', '09:00'),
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
  _dose('2026-12-22', 'ميتفورمين 500', '08:00'),
  _dose('2026-12-22', 'فيتامين د', '09:00'),
  _dose('2026-12-21', 'ميتفورمين 500', '08:00'),
  _dose('2026-12-21', 'ميتفورمين 500', '20:00'),
  _dose('2026-12-20', 'ميتفورمين 500', '08:00'),
  _dose('2026-12-20', 'فيتامين د', '09:00'),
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

/// The SDK that is running this test, not a path that happens to exist on one
/// machine. CI keeps Flutter in a toolcache, so a hardcoded /tmp/flutter made
/// every run there fail in setUpAll before a single frame was drawn.
String? _sdkFontDir() {
  final candidates = <String>[
    if (Platform.environment['FLUTTER_ROOT'] case final root?) '$root/bin/cache/artifacts/material_fonts',
    '/tmp/flutter/bin/cache/artifacts/material_fonts',
  ];
  for (final dir in candidates) {
    if (Directory(dir).existsSync()) return dir;
  }
  return null;
}

/// Set when the fonts cannot be found. A missing font is a skipped capture, not
/// a red suite: the app itself is fine, this machine just cannot draw it.
String? _skipReason;

/// The instant every frame is drawn at - a literal, not today at 07:00, so a run
/// next week draws the same day as a run today. The app prints "today's" dose state and
/// a prepared-on line, so a capture taken on the wall clock asserts the hour it
/// ran: shot at 08:15 the rail reads "not due yet" on all four doses, shot at
/// 14:36 it reads "2 missed" with the notes open, and the two sets differ in 30%
/// of their pixels with no commit to blame. lib/ reads the clock through
/// clock.now(); this pins it to the clean morning the store set is meant to show.
///
/// Refresh this literal at each deliberate re-shoot: a set re-shot for a real
/// reason is shot on that day, not on a date carried over from an older shoot, so
/// the art does not accumulate age. Changing the line moves every frame that
/// prints a date, which is the point - it is a decision made on purpose and
/// visible in the diff.
final DateTime kShotAt = DateTime(2026, 12, 22, 21, 30);

const _captureMode = bool.fromEnvironment('CAPTURE_MODE');

Future<void> _loadFonts(String sdk) async {
  // DejaVu rides in the Roboto family as the glyph fallback: the app prints a
  // tick in one instruction line, and the SDK's Roboto has no U+2713, so
  // without it the frame ships a tofu box where the phone shows a tick.
  final roboto = FontLoader('Roboto')
    ..addFont(_fileFont('$sdk/Roboto-Regular.ttf'))
    ..addFont(_fileFont('$sdk/Roboto-Medium.ttf'))
    ..addFont(_fileFont('$sdk/Roboto-Bold.ttf'));
  await roboto.load();
  final symbols = FontLoader('DejaVu Sans')
    ..addFont(_fileFont('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'));
  await symbols.load();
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
    if (!_captureMode) {
      // A plain `flutter test` must not write into tracked store art. The
      // captures are only rebuilt on purpose, with -DCAPTURE_MODE=true.
      _skipReason = 'capture run only: --dart-define=CAPTURE_MODE=true';
      return;
    }
    final sdk = _sdkFontDir();
    if (sdk == null) {
      _skipReason = 'no Flutter SDK font directory: set FLUTTER_ROOT';
      return;
    }
    Directory(captureDir()).createSync(recursive: true);
    await _loadFonts(sdk);
  });

  // Two canvases. The phone the phone frames need, and a tablet the iPad frames
  // need: a phone capture scaled up is not a tablet layout, and the iPad frame is
  // its own composition, so the set gets a capture taken at tablet size.
  const layouts = [
    (suffix: '', size: Size(1170, 2900), ratio: 3.0),
    (suffix: '_tablet', size: Size(2064, 2752), ratio: 2.0),
  ];
  for (final layout in layouts) {
  for (final arabic in [false, true]) {
    // The medicines page draws the store it is handed, and a store that was
    // never loaded draws the empty note - the first shoot shipped that frame.
    MedicineStore? loaded;
    final screens = <String, Widget Function(AppState)>{
      'home': (s) => HomePage(state: s),
      'medicines': (s) => MedicinesPage(store: loaded!, arabic: arabic),
      'medicines_add': (s) => MedicinesPage(store: loaded!, arabic: arabic),
      'log': (s) => LogPage(state: s),
      'program': (s) => ProgramPage(state: s),
      'report': (s) => ReportPage(state: s),
      'clinic': (s) => ClinicSheetPage(state: s),
      'guide': (s) => GuidePage(state: s),
      'settings': (s) => SettingsPage(state: s),
    };
    // Pro is a state a person reaches by buying it, and the free version's
    // settings page carries the paywall's price line. A store frame may not
    // print a price, so every frame in this set is shot on the paid app.
    Billing.debugSetPro(true);
    // A screen that only exists after a tap is opened here, on the real widget,
    // rather than drawn twice: the dialog is the app's own add form.
    final afterPump = <String, Future<void> Function(WidgetTester)>{
      'log': (tester) async {
        // The form at the top of this page is empty by definition - a blank dose
        // count and a zero on the side-effect scale - and an empty form is not a
        // store frame. The history under it is the record the app is for.
        await tester.drag(find.byType(ListView).first, const Offset(0, -860));
        await tester.pump(const Duration(milliseconds: 400));
      },
      'medicines_add': (tester) async {
        await tester.tap(find.text(arabic ? 'أضف دواءً' : 'Add a medicine').first);
        await tester.pump(const Duration(milliseconds: 600));
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0),
            arabic ? 'ميتفورمين 500' : 'Metformin 500');
        await tester.enterText(fields.at(1),
            arabic ? 'بعد الفطور وبعد العشاء' : 'After breakfast and after dinner');
        await tester.pump(const Duration(milliseconds: 400));
      },
    };
    for (final entry in screens.entries) {
      testWidgets('capture ${arabic ? 'ar' : 'en'} ${entry.key}${layout.suffix}',
          (tester) => withClock(Clock.fixed(kShotAt), () async {
        if (_skipReason != null) {
          markTestSkipped(_skipReason!);
          return;
        }
        debugDisableShadows = false; // real soft shadows, not solid shapes
        addTearDown(() => debugDisableShadows = true);
        final state = await _boot(arabic: arabic);
        if (entry.key.startsWith('medicines')) {
          final store = MedicineStore();
          await store.load();
          loaded = store;
        }
        tester.view.physicalSize = layout.size;
        tester.view.devicePixelRatio = layout.ratio;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildTheme(spec).copyWith(
                textTheme: buildTheme(spec)
                    .textTheme
                    .apply(fontFamilyFallback: const [
                      'DejaVu Sans',
                      'Noto Sans Arabic',
                      'Noto Naskh Arabic',
                    ]),
              ),
              locale: arabic ? const Locale('ar') : const Locale('en'),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: entry.value(state),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        final open = afterPump[entry.key];
        if (open != null) await open(tester);
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: layout.ratio);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('${captureDir()}/${entry.key}${arabic ? '_ar' : ''}${layout.suffix}.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox.shrink());
      }), timeout: const Timeout(Duration(seconds: 60)));
    }
  }
  }
}
