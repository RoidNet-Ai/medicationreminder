import 'dart:convert';
import 'package:clock/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ScheduleKind { daily, weekdays, interval, asNeeded }

ScheduleKind scheduleKindFrom(String? raw) => switch (raw) {
      'weekdays' => ScheduleKind.weekdays,
      'interval' => ScheduleKind.interval,
      'asNeeded' => ScheduleKind.asNeeded,
      _ => ScheduleKind.daily,
    };

class Profile {
  const Profile({required this.id, required this.name, this.colorIndex = 0});
  final String id;
  final String name;
  final int colorIndex;
  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'colorIndex': colorIndex};
  static Profile fromJson(Map<String, Object?> j) => Profile(
      id: j['id'] as String? ?? 'me',
      name: j['name'] as String? ?? '',
      colorIndex: (j['colorIndex'] as num?)?.toInt() ?? 0);
}

/// A medicine exactly as the user entered it. The missed-dose rule is theirs,
/// from their doctor or pharmacist; the app never chooses it.
class Medicine {
  const Medicine({
    required this.name,
    required this.rule,
    this.times = const [],
    this.id = '',
    this.profileId = 'me',
    this.form = 'tablet',
    this.colorIndex = 0,
    this.doseText = '',
    this.schedule = ScheduleKind.daily,
    this.weekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.intervalHours = 8,
    this.stock,
    this.refillAt,
    this.expiry,
    this.notes = '',
    this.archived = false,
  });
  final String name;
  final String rule;
  final List<String> times;
  final String id;
  final String profileId;
  final String form;
  final int colorIndex;
  final String doseText;
  final ScheduleKind schedule;
  final List<int> weekdays;
  final int intervalHours;
  final int? stock;
  final int? refillAt;
  final String? expiry;
  final String notes;
  final bool archived;

  String get stableId => id.isNotEmpty
      ? id
      : '${profileId}_${name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_')}';
  bool get lowStock => stock != null && refillAt != null && stock! <= refillAt!;

  bool dueOn(DateTime day) {
    if (archived || schedule == ScheduleKind.asNeeded) return false;
    if (schedule == ScheduleKind.weekdays) return weekdays.contains(day.weekday);
    return true;
  }

  List<String> timesForDay(DateTime day) {
    if (!dueOn(day) || times.isEmpty) return const [];
    if (schedule != ScheduleKind.interval) return times;
    final first = parseClock(times.first);
    if (first == null) return const [];
    final step = intervalHours.clamp(1, 24);
    final out = <String>[];
    var minutes = first.$1 * 60 + first.$2;
    while (minutes < 1440) {
      out.add(formatClock(minutes ~/ 60, minutes % 60));
      minutes += step * 60;
    }
    return out;
  }

  Medicine copyWith({
    String? name,
    String? rule,
    List<String>? times,
    String? id,
    String? profileId,
    String? form,
    int? colorIndex,
    String? doseText,
    ScheduleKind? schedule,
    List<int>? weekdays,
    int? intervalHours,
    int? stock,
    bool clearStock = false,
    int? refillAt,
    bool clearRefillAt = false,
    String? expiry,
    bool clearExpiry = false,
    String? notes,
    bool? archived,
  }) =>
      Medicine(
        name: name ?? this.name,
        rule: rule ?? this.rule,
        times: times ?? this.times,
        id: id ?? this.id,
        profileId: profileId ?? this.profileId,
        form: form ?? this.form,
        colorIndex: colorIndex ?? this.colorIndex,
        doseText: doseText ?? this.doseText,
        schedule: schedule ?? this.schedule,
        weekdays: weekdays ?? this.weekdays,
        intervalHours: intervalHours ?? this.intervalHours,
        stock: clearStock ? null : (stock ?? this.stock),
        refillAt: clearRefillAt ? null : (refillAt ?? this.refillAt),
        expiry: clearExpiry ? null : (expiry ?? this.expiry),
        notes: notes ?? this.notes,
        archived: archived ?? this.archived,
      );

  Map<String, Object?> toJson() => {
        'name': name,
        'rule': rule,
        'times': times,
        'id': stableId,
        'profileId': profileId,
        'form': form,
        'colorIndex': colorIndex,
        'doseText': doseText,
        'schedule': schedule.name,
        'weekdays': weekdays,
        'intervalHours': intervalHours,
        'stock': stock,
        'refillAt': refillAt,
        'expiry': expiry,
        'notes': notes,
        'archived': archived,
      };

  static Medicine fromJson(Map<String, Object?> j) => Medicine(
        name: j['name'] as String? ?? '',
        rule: j['rule'] as String? ?? '',
        times: normaliseTimes((j['times'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())),
        id: j['id'] as String? ?? '',
        profileId: j['profileId'] as String? ?? 'me',
        form: j['form'] as String? ?? 'tablet',
        colorIndex: (j['colorIndex'] as num?)?.toInt() ?? 0,
        doseText: j['doseText'] as String? ?? '',
        schedule: scheduleKindFrom(j['schedule'] as String?),
        weekdays: (j['weekdays'] as List<dynamic>? ??
                const [1, 2, 3, 4, 5, 6, 7])
            .map((e) => (e as num).toInt())
            .where((e) => e >= 1 && e <= 7)
            .toList(),
        intervalHours: ((j['intervalHours'] as num?)?.toInt() ?? 8).clamp(1, 24),
        stock: (j['stock'] as num?)?.toInt(),
        refillAt: (j['refillAt'] as num?)?.toInt(),
        expiry: j['expiry'] as String?,
        notes: j['notes'] as String? ?? '',
        archived: j['archived'] as bool? ?? false,
      );
}

List<String> normaliseTimes(Iterable<String> input) {
  final out = <String>[];
  for (final raw in input) {
    final p = parseClock(raw);
    if (p == null) continue;
    final t = formatClock(p.$1, p.$2);
    if (!out.contains(t)) out.add(t);
  }
  out.sort();
  return out;
}

(int, int)? parseClock(String raw) {
  final parts = raw.trim().split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return (h, m);
}

String formatClock(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

class MedicineStore {
  static const _key = 'medicines';
  static const _profilesKey = 'medicine_profiles';
  static const _selectedKey = 'medicine_profile_selected';
  static const _rewardedKey = 'rewarded_medicine_slots_until';
  final List<Medicine> _items = [];
  final List<Profile> _profiles = [];
  String _selectedProfileId = 'me';
  DateTime? _rewardedUntil;
  SharedPreferences? _prefs;
  bool _loaded = false;

  List<Medicine> get items => List.unmodifiable(_items);
  List<Medicine> get activeItems =>
      List.unmodifiable(_items.where((e) => !e.archived));
  List<Profile> get profiles => List.unmodifiable(_profiles);
  String get selectedProfileId => _selectedProfileId;
  bool get loaded => _loaded;
  bool get hasTimes =>
      activeItems.any((e) => e.timesForDay(clock.now()).isNotEmpty);
  int get rewardedExtraSlots =>
      (_rewardedUntil != null && _rewardedUntil!.isAfter(clock.now()))
          ? 2
          : 0;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      _items
        ..clear()
        ..addAll((jsonDecode(raw) as List<dynamic>).map(
            (e) => Medicine.fromJson(Map<String, Object?>.from(e as Map))));
    }
    _profiles.clear();
    final rawProfiles = _prefs?.getString(_profilesKey);
    if (rawProfiles != null && rawProfiles.isNotEmpty) {
      _profiles.addAll((jsonDecode(rawProfiles) as List<dynamic>).map(
          (e) => Profile.fromJson(Map<String, Object?>.from(e as Map))));
    }
    if (_profiles.isEmpty) _profiles.add(const Profile(id: 'me', name: ''));
    _selectedProfileId = _prefs?.getString(_selectedKey) ?? 'me';
    if (!_profiles.any((p) => p.id == _selectedProfileId)) {
      _selectedProfileId = _profiles.first.id;
    }
    final rewarded = _prefs?.getString(_rewardedKey);
    _rewardedUntil = rewarded == null ? null : DateTime.tryParse(rewarded);
    _loaded = true;
  }

  Future<void> selectProfile(String id) async {
    _selectedProfileId = id;
    await _prefs?.setString(_selectedKey, id);
  }

  Future<Profile> addProfile(String name) async {
    final profile = Profile(
        id: 'p${clock.now().microsecondsSinceEpoch}',
        name: name.trim(),
        colorIndex: _profiles.length % 6);
    _profiles.add(profile);
    await _persistProfiles();
    await selectProfile(profile.id);
    return profile;
  }

  Future<void> renameProfile(String id, String name) async {
    final i = _profiles.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final old = _profiles[i];
    _profiles[i] =
        Profile(id: old.id, name: name.trim(), colorIndex: old.colorIndex);
    await _persistProfiles();
  }

  Future<void> removeProfile(String id) async {
    if (_profiles.length <= 1) return;
    _profiles.removeWhere((p) => p.id == id);
    _items.removeWhere((m) => m.profileId == id);
    if (_selectedProfileId == id) _selectedProfileId = _profiles.first.id;
    await _persistProfiles();
    await _persist();
    await _prefs?.setString(_selectedKey, _selectedProfileId);
  }

  Future<void> grantRewardedSlots() async {
    _rewardedUntil = clock.now().add(const Duration(days: 7));
    await _prefs?.setString(_rewardedKey, _rewardedUntil!.toIso8601String());
  }

  Future<void> save(String name, String rule, {List<String>? times}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final i = _items
        .indexWhere((e) => e.name.toLowerCase() == trimmed.toLowerCase());
    if (i == -1) {
      _items.add(Medicine(
          name: trimmed,
          rule: rule.trim(),
          times: normaliseTimes(times ?? const []),
          profileId: _selectedProfileId));
    } else {
      _items[i] = _items[i].copyWith(
          name: trimmed,
          rule: rule.trim(),
          times: times == null ? null : normaliseTimes(times));
    }
    await _persist();
  }

  Future<void> upsert(Medicine medicine) async {
    final clean = medicine.copyWith(
        name: medicine.name.trim(),
        rule: medicine.rule.trim(),
        times: normaliseTimes(medicine.times),
        id: medicine.stableId);
    if (clean.name.isEmpty) return;
    final i = _items.indexWhere((e) => e.stableId == clean.stableId);
    if (i == -1) {
      _items.add(clean);
    } else {
      _items[i] = clean;
    }
    await _persist();
  }

  Future<void> remove(String name) async {
    final wanted = name.trim().toLowerCase();
    _items.removeWhere((e) => e.name.toLowerCase() == wanted);
    await _persist();
  }

  Future<void> removeById(String id) async {
    _items.removeWhere((e) => e.stableId == id);
    await _persist();
  }

  Future<void> setArchived(String id, bool archived) async {
    final i = _items.indexWhere((e) => e.stableId == id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(archived: archived);
    await _persist();
  }

  Future<void> decrementStock(String id) async {
    final i = _items.indexWhere((e) => e.stableId == id);
    if (i < 0) return;
    final stock = _items[i].stock;
    if (stock == null || stock <= 0) return;
    _items[i] = _items[i].copyWith(stock: stock - 1);
    await _persist();
  }

  String? ruleFor(String name) {
    final wanted = name.trim().toLowerCase();
    for (final item in _items) {
      if (item.name.toLowerCase() == wanted && item.rule.isNotEmpty) {
        return item.rule;
      }
    }
    return null;
  }

  Map<String, Object?> exportData() => {
        'app': 'medicationreminder',
        'version': 2,
        'profiles': _profiles.map((e) => e.toJson()).toList(),
        'medicines': _items.map((e) => e.toJson()).toList(),
      };

  Future<void> clearAll() async {
    _items.clear();
    _profiles
      ..clear()
      ..add(const Profile(id: 'me', name: ''));
    _selectedProfileId = 'me';
    _rewardedUntil = null;
    await _persist();
    await _persistProfiles();
    await _prefs?.setString(_selectedKey, _selectedProfileId);
    await _prefs?.remove(_rewardedKey);
  }

  Future<void> importData(Map<String, Object?> data) async {
    final profiles = data['profiles'] as List<dynamic>? ?? const [];
    final medicines = data['medicines'] as List<dynamic>? ?? const [];
    if (profiles.isNotEmpty) {
      _profiles
        ..clear()
        ..addAll(profiles.map(
            (e) => Profile.fromJson(Map<String, Object?>.from(e as Map))));
    }
    _items
      ..clear()
      ..addAll(medicines.map(
          (e) => Medicine.fromJson(Map<String, Object?>.from(e as Map))));
    if (_profiles.isEmpty) _profiles.add(const Profile(id: 'me', name: ''));
    _selectedProfileId = _profiles.first.id;
    await _persistProfiles();
    await _persist();
    await _prefs?.setString(_selectedKey, _selectedProfileId);
  }

  Future<void> _persistProfiles() async => _prefs?.setString(
      _profilesKey, jsonEncode(_profiles.map((e) => e.toJson()).toList()));

  Future<void> _persist() async => _prefs?.setString(
      _key, jsonEncode(_items.map((e) => e.toJson()).toList()));
}
