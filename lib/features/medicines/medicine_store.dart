import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One medicine, the rule that applies when its dose is late, and the clock
/// times it is taken at. The rule is the person's own, taken from their
/// prescriber or pharmacist, because the half-way rule is not the same for
/// every medicine. The times are what the phone is asked to remind him about.
class Medicine {
  const Medicine({required this.name, required this.rule, this.times = const []});

  final String name;
  final String rule;

  /// Clock times as `HH:mm`, sorted, one entry per dose in the day.
  final List<String> times;

  Medicine copyWith({String? name, String? rule, List<String>? times}) => Medicine(
        name: name ?? this.name,
        rule: rule ?? this.rule,
        times: times ?? this.times,
      );

  Map<String, Object?> toJson() => {'name': name, 'rule': rule, 'times': times};

  static Medicine fromJson(Map<String, Object?> json) => Medicine(
        name: json['name'] as String? ?? '',
        rule: json['rule'] as String? ?? '',
        times: normaliseTimes(
            (json['times'] as List<dynamic>? ?? const [])
                .map((item) => item.toString())
                .toList()),
      );
}

/// Keeps the times in clock order and drops anything that is not a real time,
/// so the rail and the schedule always read the same list in the same order.
List<String> normaliseTimes(Iterable<String> input) {
  final out = <String>[];
  for (final raw in input) {
    final parsed = parseClock(raw);
    if (parsed == null) continue;
    final text = formatClock(parsed.$1, parsed.$2);
    if (!out.contains(text)) out.add(text);
  }
  out.sort();
  return out;
}

(int, int)? parseClock(String raw) {
  final parts = raw.trim().split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return (hour, minute);
}

String formatClock(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

class MedicineStore {
  static const _key = 'medicines';

  final List<Medicine> _items = [];
  SharedPreferences? _prefs;
  bool _loaded = false;

  List<Medicine> get items => List.unmodifiable(_items);
  bool get loaded => _loaded;

  /// True when at least one medicine carries a time, which is what the rail
  /// and the reminders are built from.
  bool get hasTimes => _items.any((item) => item.times.isNotEmpty);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      final list = jsonDecode(raw) as List<dynamic>;
      _items
        ..clear()
        ..addAll(list.map(
            (item) => Medicine.fromJson(Map<String, Object?>.from(item as Map))));
    }
    _loaded = true;
  }

  /// Saves the medicine. `times` is left alone when it is not passed, so a
  /// caller that only edits the rule cannot silently wipe the reminder times.
  Future<void> save(String name, String rule, {List<String>? times}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final index = _items.indexWhere(
        (item) => item.name.toLowerCase() == trimmed.toLowerCase());
    final kept = index == -1 ? const <String>[] : _items[index].times;
    final medicine = Medicine(
      name: trimmed,
      rule: rule.trim(),
      times: normaliseTimes(times ?? kept),
    );
    if (index == -1) {
      _items.add(medicine);
    } else {
      _items[index] = medicine;
    }
    await _persist();
  }

  Future<void> remove(String name) async {
    final wanted = name.trim().toLowerCase();
    _items.removeWhere((item) => item.name.toLowerCase() == wanted);
    await _persist();
  }

  /// The rule for a medicine, matched without case or surrounding space, so a
  /// dose logged as "Metformin" finds the rule saved as "metformin".
  String? ruleFor(String name) {
    final wanted = name.trim().toLowerCase();
    for (final item in _items) {
      if (item.name.toLowerCase() == wanted && item.rule.isNotEmpty) {
        return item.rule;
      }
    }
    return null;
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(_items.map((item) => item.toJson()).toList());
    await _prefs?.setString(_key, encoded);
  }
}
