import 'package:flutter_test/flutter_test.dart';
import 'package:medicationreminder/core/l10n/strings.dart';

/// The shared chrome table is written from one template file into every app, so
/// a key that names one app's subject would appear in all of them. This list is
/// the contract: if a key is added that is not generic, this fails.
const _genericKeys = {
  'app_language', 'english', 'arabic', 'home', 'today', 'programme', 'log',
  'guide', 'settings', 'about', 'sources', 'disclaimer', 'start_here',
  'your_progress', 'example_title', 'example_body', 'example_clear', 'week_n',
  'day_n', 'mark_done', 'done', 'not_started', 'add_entry', 'save', 'cancel',
  'delete', 'history', 'no_entries', 'stats', 'share_report', 'reset',
  'reset_confirm', 'reset_done', 'offline_note', 'open_source', 'entries',
  'completed', 'read_more', 'read_less', 'search', 'nothing_found', 'step',
  'notes', 'optional', 'required', 'saved', 'red_flags', 'quick_actions',
  'week_of', 'streak', 'contact', 'understood', 'average', 'of_word',
  'pro_title', 'pro_body', 'pro_no_ads', 'pro_sheet', 'pro_open', 'pro_active',
  'pro_restore', 'pro_unavailable', 'pro_thanks', 'not_now', 'sheet_title',
  'sheet_tile_body', 'sheet_prepared', 'sheet_medicines', 'sheet_record',
  'sheet_ask', 'sheet_locked_title', 'sheet_locked_body', 'ads_note',
  'steps_word', 'pick_date', 'pick_date_f', 'example_clear_f', 'add_entry_f',
  'read_more_f', 'share_report_f', 'open_source_f', 'items',
};

void main() {
  test('the shared chrome table holds only generic keys', () {
    final extra = uiStrings.keys.where((key) => !_genericKeys.contains(key)).toList();
    expect(extra, isEmpty,
        reason: 'app-specific copy in the shared table reaches every app: $extra');
  });

  test('every shared key exists in both languages', () {
    for (final entry in uiStrings.entries) {
      expect(entry.value['en']?.trim().isNotEmpty, isTrue, reason: '${entry.key} has no English');
      expect(entry.value['ar']?.trim().isNotEmpty, isTrue, reason: '${entry.key} has no Arabic');
    }
  });
}
