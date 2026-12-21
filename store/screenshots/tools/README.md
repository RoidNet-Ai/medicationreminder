# Store screenshot generator: Pill Schedule & Dose Log

This builds the store set from the app's own captures. No screen is ever drawn
here: each frame is a real PNG from `store/captures`, placed inside a frame with
a caption. If a capture is missing, the build stops and names the missing file.

The captures come from `test/store_shots_test.dart`, which writes them at
commit **36c8b9b** and is not a regression golden: it exists to produce store
art, and it is skipped unless it is asked for (see "Capturing" below).

## Files

| File | What it is |
|------|------------|
| `render.py` | Entry point. Finds the repo, points the Arabic face at the app's own fonts, builds every frame and the two graphics. |
| `set_config.py` | The set: app name and palette, and one line per frame - which capture, how far it is scrolled, where it is cut, and the caption in both languages. Edit this to change a frame. |
| `canvas2.py` | The frame itself: gradient, brand line, caption block, phone card, and the two store profiles (Apple 1290x2796, Play 1080x1920). Every number of the layout lives in `PROFILES`. |
| `framelib.py` | Palette maths, the SVG motif set, and the Arabic font-face block. |

## Run

Needs python3 and `google-chrome` on PATH (`CHROME=/path/to/chrome` to override).

```
cd store/screenshots/tools
python3 render.py                     # everything, into ./out
python3 render.py --langs ar          # one language
python3 render.py --profile play      # one store
python3 render.py --out /tmp/set      # somewhere else
```

Delete `__pycache__` after editing `set_config.py`: a stale bytecode file is
how a render silently uses the previous app's frame list.

## Capturing

```
flutter test --dart-define=CAPTURE_MODE=true test/store_shots_test.dart
```

Without `CAPTURE_MODE` the test skips itself with a printed reason, so a plain
`flutter test` cannot rewrite the tracked PNGs. Delete `store/captures/*.png`
before a re-shoot: the harness skips a file that already exists, so an old
frame survives a run that never wrote it.

The capture harness needs a font for the tick character the home screen prints
(`U+2713`, in the line "tap ✓ to log it right away"). The app draws that
character as text, and it ships no Latin glyph font of its own; on a phone the
platform fallback supplies the glyph. The test environment has no such fallback,
so the harness loads DejaVu Sans as its own family and appends it to the theme's
`fontFamilyFallback`, after the app's two Arabic families. Without it the frame
ships a tofu box where the phone shows a tick.

This is a capture-environment fix, not an app requirement. The app does not
need DejaVu and must not ship it: the only thing being replaced is the platform
fallback that the test renderer does not have.

## The frames

`set_config.py` holds the list. Each entry is:

```
("home", 178, "English caption", "التعليق العربي",
                {"apple": (2309, 2309), "play": (1800, 1800)})
```

- first item: the capture name in `store/captures` (the `_ar` file is picked
  automatically for Arabic)
- second: how far the capture is scrolled up inside the card, in rows of the
  capture itself, cropped with PIL before the card is built. Use it only when a
  frame should open below the page header; a css margin puts the cut at a
  position that depends on the card's scale, so the same number lands inside the
  heading in one language and in the gap above it in the other.
- then the two captions
- last: the bottom cut, per store and per language. The Play canvas is shorter
  than the App Store one, so the same screen stops at a different row. Measure
  it separately for Arabic: the Arabic page runs taller (medicine names and
  paragraphs wrap to more lines), so its blocks sit lower in the capture and a
  row measured on the English file lands inside a line of Arabic text. That is
  exactly what happened here: the Arabic program frame first used the English
  number and cut the closing paragraph in half. Find the blank band above the
  block you are dropping, per language, and cut there.

Current set (five frames per language; Play carries the same five):

| # | Capture | English caption |
|---|---------|-----------------|
| 01 | home | The whole day's doses, and which ones are already taken |
| 02 | log | Every entry keeps the side effects and the notes with it |
| 03 | program | Seven days of doses, counted the way they actually happened |
| 04 | report | The whole fortnight on one page, ready to read out |
| 05 | guide | The rules that matter when a dose slips |

Settings earns no frame: it is a settings list, and it also prints the free
version's banner-ad notice, which does not belong in a store image.

## Rules the set follows

- One language per image; a frame never mixes Arabic and English. Arabic frames
  run right to left.
- A caption states the app's promise and does not repeat a phrase printed on the
  card below it, and never repeats the app's name, which the brand line carries.
- Numbers on a card are the app's own example data, never invented. No frame
  ships with an empty or half-empty screen.
- Every cut lands in a blank band between blocks, measured on this app's
  captures: a cut inside a row slices text, and a card cut at its top edge looks
  broken. Cut in the gap above a floating button rather than under it.
- Before shooting a screen, check it is reachable from the app's own navigation.
  A frame of a dead screen is worse than no frame, and a defect in dead code is
  not a defect worth reporting.

## Changing the app

When a capture changes, re-run the build; when a screen is added, add a line to
`set_config.py` and a matching capture test in `test/`. The generator has no copy
of the app's data and cannot invent a screen, which is what keeps the set honest.
