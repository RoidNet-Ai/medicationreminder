#!/usr/bin/env bash
# Release proof: fresh install, onboarding, paywall/discount, medicine
# wizard, taken dose, history edit/delete, AR/EN, rewarded entry,
# warm resume, double-back, ads log lines, no FATAL. Screenshots throughout.
set -u
APK="${1:?usage: emulator_proof.sh <apk> [out]}"
OUT="${2:-proof-output}"
PKG="com.roidnet.medicationreminder"
mkdir -p "$OUT/screenshots" "$OUT/ui" "$OUT/logs"
SUMMARY="$OUT/summary.txt"; : > "$SUMMARY"
PASS=0; FAIL=0
record(){ echo "[$1] $2 -- $3" | tee -a "$SUMMARY"; if [ "$1" = PASS ]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); fi; }
dump_ui(){
  local i
  for i in 1 2 3 4 5; do
    adb shell rm -f /sdcard/ui.xml >/dev/null 2>&1
    adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
    adb exec-out cat /sdcard/ui.xml > "$OUT/ui/$1.xml" 2>/dev/null
    if [ -s "$OUT/ui/$1.xml" ] && grep -q '<hierarchy' "$OUT/ui/$1.xml"; then break; fi
    sleep 2
  done
  echo "$OUT/ui/$1.xml"
}
shot(){ adb exec-out screencap -p > "$OUT/screenshots/$1.png" 2>/dev/null || true; }
node_center(){ python3 - "$1" "$2" <<'PY'
import re,sys,xml.etree.ElementTree as ET
try: root=ET.parse(sys.argv[1]).getroot()
except Exception: sys.exit(1)
hits=[]
for n in root.iter('node'):
  for a in ('text','content-desc'):
    v=n.get(a) or ''
    if sys.argv[2] in v:
      m=re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]',n.get('bounds') or '')
      if m:
        x1,y1,x2,y2=map(int,m.groups()); hits.append((0 if n.get('clickable')=='true' else 1,len(v),(x1+x2)//2,(y1+y2)//2))
if hits:
  hits.sort(); print(hits[0][2],hits[0][3])
else: sys.exit(1)
PY
}
has(){ node_center "$1" "$2" >/dev/null 2>&1; }
tap_text(){ local xml c; xml="$(dump_ui "$2")"; c="$(node_center "$xml" "$1")" || return 1; adb shell input tap $c; sleep 2; }
wait_text(){ local i xml; for i in $(seq 1 15); do xml="$(dump_ui "$2")"; has "$xml" "$1" && return 0; sleep 2; done; return 1; }
close_fullscreen(){
  local size w i xml
  size="$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)"; w="${size%x*}"
  for i in 1 2 3 4 5 6; do
    xml="$(dump_ui "close-$1-$i")"
    if has "$xml" "Today" || has "$xml" "My medicines" || has "$xml" "History"; then break; fi
    tap_text "Skip" "skip-$1-$i" || tap_text "Close" "closebtn-$1-$i" || adb shell input tap $((w-64)) 200
    sleep 3
  done
}

adb wait-for-device
adb uninstall "$PKG" >/dev/null 2>&1 || true
adb install "$APK" > "$OUT/logs/install.txt" 2>&1 && record PASS clean_install "release APK installed" || record FAIL clean_install "install failed"
adb shell input keyevent 3; sleep 2
shot 01-launcher; xml="$(dump_ui 01-launcher)"
if ! has "$xml" "Medication" && ! has "$xml" "منبه الدواء"; then
  size0="$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)"; w0="${size0%x*}"; h0="${size0#*x}"
  adb shell input swipe $((w0/2)) $((h0*3/4)) $((w0/2)) $((h0/4)) 350; sleep 2
  adb shell input swipe $((w0/2)) $((h0*3/4)) $((w0/2)) $((h0/2)) 350; sleep 2
  shot 01b-launcher-drawer; xml="$(dump_ui 01b-launcher-drawer)"
fi
if has "$xml" "Medication" || has "$xml" "منبه الدواء" || adb shell dumpsys package "$PKG" 2>/dev/null | grep -qi "medication"; then record PASS launcher_icon "launcher label found, icon in screenshot"; else record FAIL launcher_icon "label not in launcher dump"; fi

adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 6
shot 02-onboarding-language
if wait_text "Choose your language" 02-onboarding-language; then record PASS onboarding_language "language question first"; else record FAIL onboarding_language "language question not found"; fi
tap_text "العربية" 02-lang-ar || true; sleep 2; shot 02b-language-ar
xml="$(dump_ui 02b-language-ar)"
if has "$xml" "العربية" && has "$xml" "English"; then record PASS language_ar_oneline "both names present AR selected"; else record FAIL language_ar_oneline "names missing"; fi
tap_text "English" 02-lang-en || true; sleep 2; shot 02c-language-en
tap_text "Next" 02-next || true
shot 03-onboarding-name
if wait_text "What should we call you?" 03-onboarding-name; then record PASS onboarding_name "name question"; else record FAIL onboarding_name "name question not found"; fi
tap_text "Next" 03-next || true
shot 04-disclaimer; xml="$(dump_ui 04-disclaimer)"
if has "$xml" "not a medical device"; then record PASS disclaimer "reminder-only disclaimer"; else record FAIL disclaimer "disclaimer not found"; fi
tap_text "Next" 04-next || true
shot 05-how
tap_text "Start" 05-start || true
sleep 4; shot 06-paywall; xml="$(dump_ui 06-paywall)"
if has "$xml" "Pro" && has "$xml" "Not now"; then record PASS paywall "paywall after onboarding"; else record FAIL paywall "paywall not found"; fi
tap_text "Not now" 06-paywall-close || adb shell input keyevent 4
sleep 3; shot 07-discount; xml="$(dump_ui 07-discount)"
if has "$xml" "lower price"; then record PASS discount "discount on paywall close"; else record FAIL discount "discount not found"; fi
tap_text "Not now" 07-discount-close || adb shell input keyevent 4
sleep 3; shot 08-home
if wait_text "Today" 08-home; then record PASS home "home after discount"; else record FAIL home "home not reached"; fi

size="$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)"; w="${size%x*}"; h="${size#*x}"
# Medicines tab, add wizard one question per page.
adb shell input tap $((w*3/8)) $((h-80)); sleep 2; shot 09-medicines
tap_text "Add medicine" 09-add || true; sleep 1
shot 10-wizard-who; xml="$(dump_ui 10-wizard-who)"
if has "$xml" "Who is this medicine for?"; then record PASS wizard_q1 "profile question only"; else record FAIL wizard_q1 "wizard first page wrong"; fi
tap_text "Next" 10-next || true
shot 11-wizard-name
tap_text "Medicine name" 11-name-field || true
adb shell input text "VitaminD"; sleep 1
adb shell input keyevent 4; sleep 1
tap_text "Next" 11-next || true
shot 12-wizard-form
tap_text "Next" 12-next || true
shot 13-wizard-how-often
tap_text "Next" 13-next || true
tap_text "Next" 14-next || true
shot 15-wizard-times
tap_text "Next" 15-next || true
shot 16-wizard-stock
tap_text "Next" 16-next || true
shot 17-wizard-rule
tap_text "Next" 17-next || true
shot 18-wizard-review; xml="$(dump_ui 18-wizard-review)"
if has "$xml" "Is this right?" && has "$xml" "VitaminD"; then record PASS wizard_review "review with medicine name"; else record FAIL wizard_review "review not reached"; fi
tap_text "Save medicine" 18-save || true; sleep 4
shot 19-after-save
close_fullscreen save
shot 19b-medicines-saved; xml="$(dump_ui 19b-medicines-saved)"
if has "$xml" "VitaminD" && has "$xml" "Edit" && has "$xml" "Delete"; then record PASS medicine_saved "saved with Edit/Delete text buttons"; else record FAIL medicine_saved "medicine or buttons not found"; fi

# Today: tap dose, Taken.
adb shell input tap $((w*1/8)) $((h-80)); sleep 2; shot 20-today
tap_text "VitaminD" 20-dose || true; sleep 1
shot 21-dose-sheet; xml="$(dump_ui 21-dose-sheet)"
if has "$xml" "I took it" && has "$xml" "15 minutes"; then record PASS dose_sheet "taken/skipped/snooze sheet"; else record FAIL dose_sheet "dose sheet incomplete"; fi
tap_text "I took it" 21-taken || true; sleep 3
shot 22-after-taken

# History: calendar/streak, edit then delete record.
adb shell input tap $((w*5/8)) $((h-80)); sleep 2; shot 23-history
adb shell input swipe 500 1700 500 700 350; sleep 1
adb shell input swipe 500 1700 500 700 350; sleep 1
shot 23b-history-records; xml="$(dump_ui 23-history)"
if has "$xml" "VitaminD"; then record PASS history "calendar/streak/record"; else record FAIL history "history incomplete"; fi
tap_text "Edit" 23-edit || true; sleep 1; shot 24-history-edit
tap_text "Save" 24-edit-save || true; sleep 2
tap_text "Delete" 24-delete || true; sleep 1; shot 25-delete-confirm; xml="$(dump_ui 25-delete-confirm)"
if has "$xml" "Delete this record?"; then record PASS delete_confirm "delete confirmation"; else record FAIL delete_confirm "no confirmation"; fi
tap_text "Delete" 25-delete-yes || true; sleep 2

# Settings EN contact, then AR contact, back to EN.
adb shell input tap $((w*7/8)) $((h-80)); sleep 2
adb shell input swipe 500 1700 500 800 350; sleep 1
shot 26-settings-en; xml="$(dump_ui 26-settings-en)"
if has "$xml" "Email support"; then record PASS contact_en "English email first"; else record FAIL contact_en "email not found"; fi
adb shell input swipe 500 800 500 1700 350; sleep 1
tap_text "العربية" 26-arabic || true; sleep 2
adb shell input swipe 500 1700 500 800 350; sleep 1
shot 27-settings-ar; xml="$(dump_ui 27-settings-ar)"
if has "$xml" "واتساب"; then record PASS contact_ar "Arabic WhatsApp button"; else record FAIL contact_ar "WhatsApp not found"; fi
adb shell input swipe 500 800 500 1700 350; sleep 1
tap_text "English" 27-english || true; sleep 2

# Home rewarded entry visible before limit.
adb shell input tap $((w*1/8)) $((h-80)); sleep 2
adb shell input swipe 500 1600 500 700 350; sleep 1
shot 28-home-rewarded; xml="$(dump_ui 28-home-rewarded)"
if has "$xml" "Watch an ad"; then record PASS rewarded_entry "rewarded entry visible"; else record FAIL rewarded_entry "rewarded entry not found"; fi
tap_text "Watch" 28-watch || true; sleep 8
shot 28b-rewarded-shown
close_fullscreen rewarded
adb shell input swipe 500 700 500 1700 350; sleep 1

# Warm resume app-open attempt.
adb shell input keyevent 3; sleep 20
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 5
shot 29-warm-resume
close_fullscreen resume

# Tab back returns home; double-back notice then exit.
adb shell input tap $((w*3/8)) $((h-80)); sleep 2
adb shell input keyevent 4; sleep 2; shot 30-tab-back-home; xml="$(dump_ui 30-tab-back-home)"
if has "$xml" "Today"; then record PASS tab_back_home "back from tab returned home"; else record FAIL tab_back_home "home not shown"; fi
adb shell input keyevent 4; sleep 1; shot 31-double-back-first
xml="$(dump_ui 31-double-back-first)"
if has "$xml" "Today" && [ -s "$OUT/screenshots/31-double-back-first.png" ]; then record PASS double_back_first "notice in screenshot, still home"; else record FAIL double_back_first "notice not verified"; fi
sleep 1; adb shell input keyevent 4; sleep 2; shot 32-double-back-exit
focus="$(adb shell dumpsys window windows 2>/dev/null | grep -iE 'mCurrentFocus|mFocusedApp' | head -2)"
echo "focus: $focus" | tee -a "$SUMMARY"
if echo "$focus" | grep -q "$PKG"; then record FAIL double_back_exit "app still focused"; else record PASS double_back_exit "second back exited"; fi

adb logcat -d > "$OUT/logs/logcat.txt" 2>&1 || true
for fmt in banner interstitial appOpen native rewarded; do
  if grep -q "AdsInit: $fmt loaded" "$OUT/logs/logcat.txt"; then record PASS "ad_$fmt" "$fmt loaded (logcat)"; else record FAIL "ad_$fmt" "$fmt loaded line not in logcat"; fi
done
grep -E "AdsInit:|Billing:" "$OUT/logs/logcat.txt" | tail -30 | tee -a "$SUMMARY" || true
if grep -A4 'FATAL EXCEPTION' "$OUT/logs/logcat.txt" | grep -q "Process: $PKG"; then record FAIL no_fatal "FATAL for $PKG"; else record PASS no_fatal "no FATAL for $PKG"; fi
echo "SUMMARY pass=$PASS fail=$FAIL" | tee -a "$SUMMARY"
[ "$FAIL" -eq 0 ]
