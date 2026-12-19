import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One medicine and the rule that applies when its dose is late. The rule is
/// the person's own, taken from their prescriber or pharmacist, because the
/// half-way rule is not the same for every medicine.
class Medicine {
  const Medicine({required this.name, required this.rule});

  final String name;
  final String rule;

  Map<String, Object?> toJson() => {'name': name, 'rule': rule};

  static Medicine fromJson(Map<String, Object?> json) => Medicine(
        name: json['name'] as String? ?? '',
        rule: json['rule'] as String? ?? '',
      );
}

class MedicineStore {
  static const _key = 'medicines';

  final List<Medicine> _items = [];
  SharedPreferences? _prefs;
  bool _loaded = false;

  List<Medicine> get items => List.unmodifiable(_items);
  bool get loaded => _loaded;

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

  Future<void> save(String name, String rule) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final index = _items.indexWhere(
        (item) => item.name.toLowerCase() == trimmed.toLowerCase());
    final medicine = Medicine(name: trimmed, rule: rule.trim());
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
