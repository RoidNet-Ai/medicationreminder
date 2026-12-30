import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_spec.dart';
import '../../spec.dart';
import 'package:clock/clock.dart';

class LogEntry {
  LogEntry({required this.date, required this.values, this.note = ''});

  final DateTime date;
  final Map<String, Object?> values;
  final String note;

  Map<String, Object?> toJson() => {
        'date': date.toIso8601String(),
        'values': values,
        'note': note,
      };

  /// A copy of this entry that names the dose it answers, with every other
  /// value, the note and the time kept as they were.
  LogEntry copyWithDose(String key) => LogEntry(
        date: date,
        values: {...values, 'dose': key},
        note: note,
      );

  static LogEntry fromJson(Map<String, Object?> json) => LogEntry(
        date: DateTime.parse(json['date'] as String),
        values: Map<String, Object?>.from(json['values'] as Map? ?? const {}),
        note: json['note'] as String? ?? '',
      );
}

class AppState extends ChangeNotifier {
  static const _localeKey = 'locale';
  static const _entriesKey = 'entries';
  static const _stepsKey = 'steps';
  static const _onboardedKey = 'onboarded';
  static const _flagsKey = 'flags';
  static const _exampleKey = 'example_cleared';

  SharedPreferences? _prefs;
  String _locale = 'en';
  List<LogEntry> _entries = [];
  Set<String> _doneSteps = {};
  bool _onboarded = false;
  Map<String, String> _flags = {};
  bool _exampleCleared = false;

  String get localeCode => _locale;
  Locale get locale => Locale(_locale);
  String get lang => _locale;
  List<LogEntry> get entries => List.unmodifiable(_entries);
  Set<String> get doneSteps => Set.unmodifiable(_doneSteps);
  bool get onboarded => _onboarded;

  /// True when nothing has been logged yet and the person has not cleared the
  /// sample: the signature screens then draw a labelled example so the first
  /// thing anyone sees is the screen working, not an empty box.
  bool get showExample => _entries.isEmpty && !_exampleCleared;

  List<LogEntry> get displayEntries => showExample ? exampleEntries() : entries;

  int get displayDoneSteps =>
      showExample ? (spec.stepCount ~/ 4) : _doneSteps.length;

  Future<void> dismissExample() async {
    _exampleCleared = true;
    await _prefs?.setBool(_exampleKey, true);
    notifyListeners();
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _locale = _prefs?.getString(_localeKey) ?? 'en';
    final rawEntries = _prefs?.getString(_entriesKey);
    if (rawEntries != null && rawEntries.isNotEmpty) {
      final list = jsonDecode(rawEntries) as List<dynamic>;
      _entries = list
          .map((item) => LogEntry.fromJson(Map<String, Object?>.from(item as Map)))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    }
    final rawSteps = _prefs?.getStringList(_stepsKey);
    _doneSteps = rawSteps == null ? <String>{} : rawSteps.toSet();
    _onboarded = _prefs?.getBool(_onboardedKey) ?? false;
    _exampleCleared = _prefs?.getBool(_exampleKey) ?? false;
    final rawFlags = _prefs?.getString(_flagsKey);
    if (rawFlags != null && rawFlags.isNotEmpty) {
      _flags = Map<String, String>.from(jsonDecode(rawFlags) as Map);
    }
  }

  String? flag(String key) => _flags[key];

  /// A date kept as an ISO day, used to work out which week of a programme the
  /// person is in without asking them to count.
  DateTime? dateFlag(String key) {
    final raw = _flags[key];
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> setDateFlag(String key, DateTime date) async {
    _flags[key] = DateTime(date.year, date.month, date.day).toIso8601String();
    await _prefs?.setString(_flagsKey, jsonEncode(_flags));
    notifyListeners();
  }

  Future<void> setFlag(String key, String value) async {
    _flags[key] = value;
    await _prefs?.setString(_flagsKey, jsonEncode(_flags));
    notifyListeners();
  }

  Future<void> setLocale(String code) async {
    _locale = code;
    await _prefs?.setString(_localeKey, code);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _onboarded = true;
    await _prefs?.setBool(_onboardedKey, true);
    notifyListeners();
  }

  Future<void> addEntry(LogEntry entry) async {
    _entries = [entry, ..._entries]..sort((a, b) => b.date.compareTo(a.date));
    await _persistEntries();
    notifyListeners();
  }

  /// Replaces the whole log in one save. Used when a migration rewrites stored
  /// entries - the dose-key backfill - so the rewrite lands once rather than
  /// entry by entry.
  Future<void> replaceEntries(List<LogEntry> entries) async {
    _entries = [...entries]..sort((a, b) => b.date.compareTo(a.date));
    await _persistEntries();
    notifyListeners();
  }

  Future<void> removeEntry(int index) async {
    if (index < 0 || index >= _entries.length) return;
    _entries.removeAt(index);
    await _persistEntries();
    notifyListeners();
  }

  Future<void> toggleStep(String stepKey) async {
    if (_doneSteps.contains(stepKey)) {
      _doneSteps.remove(stepKey);
    } else {
      _doneSteps.add(stepKey);
    }
    await _prefs?.setStringList(_stepsKey, _doneSteps.toList());
    notifyListeners();
  }

  bool isStepDone(String stepKey) => _doneSteps.contains(stepKey);

  Future<void> resetAll() async {
    _entries = [];
    _doneSteps = {};
    await _prefs?.remove(_entriesKey);
    await _prefs?.remove(_stepsKey);
    _flags = {};
    await _prefs?.remove(_flagsKey);
    _exampleCleared = true;
    await _prefs?.setBool(_exampleKey, true);
    notifyListeners();
  }

  /// Plausible sample values for one entry, from the field's kind, with the
  /// keys the signature screens read filled in so the example looks like a
  /// real day rather than a row of zeros.
  Object? _sampleValue(LogField field, int index) {
    const byKey = <String, List<Object>>{
      'taken': [3, 2, 3],
      'missed': [0, 1, 0],
      'systolic': [134, 128, 131],
      'diastolic': [85, 82, 80],
      'pulse': [72, 74, 70],
      // A second reading sits a minute after the first, so the sample has to
      // be a real pair. Without this the example averages a real systolic with
      // a placeholder and shows a number nobody would believe.
      'systolic2': [131, 126, 129],
      'diastolic2': [83, 80, 79],
      'pulse2': [70, 72, 71],
      'pain_before': [5, 4, 4],
      'pain_after': [3, 3, 2],
      'mood': [7, 6, 8],
      'flushes': [4, 6, 3],
      'cigarettes': [0, 0, 0],
      'saved': [12, 13, 14],
      'loudness': [6, 5, 5],
      'distress': [4, 4, 3],
      'zones': ['Left toes, Right heel', 'Left sole', 'Right between toes'],
      'swelling': [2, 1, 1],
    };
    final fixed = byKey[field.key];
    if (fixed != null) return fixed[index % fixed.length];
    switch (field.kind) {
      case FieldKind.scale:
        return [4, 3, 5][index % 3];
      case FieldKind.number:
        // A number field gets a value inside its own range, not a placeholder
        // that reads as a measurement of something else.
        return ((field.min + field.max) / 2).round();
      case FieldKind.text:
        return 'Example';
      case FieldKind.choice:
        return field.choices.isEmpty ? 'example' : field.choices.first.value;
    }
  }

  List<LogEntry> exampleEntries() {
    final now = clock.now();
    return List<LogEntry>.generate(3, (index) {
      final date = DateTime(now.year, now.month, now.day, 8 + index * 4)
          .subtract(Duration(days: index));
      return LogEntry(
        date: date,
        values: {
          for (final field in spec.logFields) field.key: _sampleValue(field, index),
        },
        note: '',
      );
    });
  }

  Future<void> _persistEntries() async {
    final encoded = jsonEncode(_entries.map((entry) => entry.toJson()).toList());
    await _prefs?.setString(_entriesKey, encoded);
  }
}
