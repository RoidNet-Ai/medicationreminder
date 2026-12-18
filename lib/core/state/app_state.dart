import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  SharedPreferences? _prefs;
  String _locale = 'en';
  List<LogEntry> _entries = [];
  Set<String> _doneSteps = {};
  bool _onboarded = false;

  String get localeCode => _locale;
  Locale get locale => Locale(_locale);
  String get lang => _locale;
  List<LogEntry> get entries => List.unmodifiable(_entries);
  Set<String> get doneSteps => Set.unmodifiable(_doneSteps);
  bool get onboarded => _onboarded;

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
    notifyListeners();
  }

  Future<void> _persistEntries() async {
    final encoded = jsonEncode(_entries.map((entry) => entry.toJson()).toList());
    await _prefs?.setString(_entriesKey, encoded);
  }
}
