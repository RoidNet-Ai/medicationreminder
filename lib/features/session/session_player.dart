import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/arabic.dart';

/// One exercise inside a guided session: what it is called, the dose, the one
/// cue that keeps it safe, and how long the person spends on it.
class SessionStep {
  const SessionStep({
    required this.nameEn,
    required this.nameAr,
    required this.doseEn,
    required this.doseAr,
    required this.cueEn,
    required this.cueAr,
    required this.seconds,
  });

  final String nameEn;
  final String nameAr;
  final String doseEn;
  final String doseAr;
  final String cueEn;
  final String cueAr;
  final int seconds;

  String name(bool ar) => ar ? nameAr : nameEn;
  String dose(bool ar) => ar ? doseAr : doseEn;
  String cue(bool ar) => ar ? cueAr : cueEn;
}

/// A guided session: one exercise at a time, a clock that counts the work as
/// it happens, a rest, and the cue on screen for the whole of it. Built because
/// the thing the exercise apps do well is walk you through the session, not
/// list it.
class SessionPlayer extends StatefulWidget {
  const SessionPlayer({
    super.key,
    required this.steps,
    required this.arabic,
    this.restSeconds = 30,
  });

  final List<SessionStep> steps;
  final bool arabic;
  final int restSeconds;

  @override
  State<SessionPlayer> createState() => _SessionPlayerState();
}

class _SessionPlayerState extends State<SessionPlayer> {
  int _index = 0;
  int _elapsed = 0;
  int _restLeft = 0;
  bool _running = false;
  bool _resting = false;
  Timer? _timer;

  bool get _ar => widget.arabic;
  SessionStep get _step => widget.steps[_index];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_resting) {
        if (_restLeft > 1) {
          setState(() => _restLeft--);
        } else {
          _skipRest();
        }
        return;
      }
      // The clock counts up from zero, so what is on screen is time spent, not
      // a duration pretending to be a countdown. When it reaches the dose the
      // exercise is over and the rest starts by itself.
      if (_elapsed + 1 >= _step.seconds) {
        _advance();
      } else {
        setState(() => _elapsed++);
      }
    });
  }

  void _advance() {
    _timer?.cancel();
    if (_index + 1 >= widget.steps.length) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _resting = true;
      _running = false;
      _restLeft = widget.restSeconds;
      _elapsed = 0;
    });
  }

  void _skipRest() {
    _timer?.cancel();
    setState(() {
      _resting = false;
      _index++;
      _elapsed = 0;
      _running = false;
      _restLeft = 0;
    });
  }

  String _clock(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    // Latin digits in both languages, as everywhere else in these apps.
    return '$m:$s';
  }

  String _doseWithTime(bool ar) {
    final seconds = _step.seconds;
    final minutes = seconds ~/ 60;
    final time = seconds >= 60
        ? countWithUnit(minutes, ar ? 'ar' : 'en',
            one: 'دقيقة واحدة', two: 'دقيقتان', few: 'دقائق', many: 'دقيقة',
            singular: 'min', plural: 'min')
        : countWithUnit(seconds, ar ? 'ar' : 'en',
            one: 'ثانية واحدة', two: 'ثانيتان', few: 'ثوانٍ', many: 'ثانية',
            singular: 's', plural: 's');
    return '${_step.dose(ar)} · $time';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = widget.steps.length;
    final nextIndex = _index + 1;
    final hasNext = nextIndex < total;

    return Scaffold(
      appBar: AppBar(
        title: Text(_ar ? 'الجلسة' : 'Session', maxLines: 2, overflow: TextOverflow.ellipsis),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: _ar ? 'إغلاق' : 'Close',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(value: _index / total, minHeight: 6),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    _ar ? 'التمرين ${_index + 1} من $total' : 'Exercise ${_index + 1} of $total',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  Text(
                    _resting
                        ? (_ar ? 'راحة' : 'Rest')
                        : (hasNext
                            ? (_ar ? 'التالي: ${widget.steps[nextIndex].name(true)}'
                                : 'Next: ${widget.steps[nextIndex].name(false)}')
                            : (_ar ? 'الأخير في الجلسة' : 'Last in the session')),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_resting) ...[
                Text(_ar ? 'راحة' : 'Rest',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  _ar
                      ? 'قف، تنفّس، ولا تجلس في وضع واحد.'
                      : 'Stand up, breathe, do not sit still.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Text(
                  _clock(_restLeft),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: scheme.primary,
                      ),
                ),
                Text(
                  _ar ? 'ثانية حتى التمرين التالي' : 'seconds to the next exercise',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else ...[
                Text(
                  _step.name(_ar),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _doseWithTime(_ar),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: scheme.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  _clock(_elapsed),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: 96,
                        height: 1.05,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  _running
                      ? (_ar ? 'الوقت الجاري' : 'time on this exercise')
                      : (_ar ? 'الوقت يبدأ عند الضغط على ابدأ' : 'the clock starts when you press Start'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: _step.seconds == 0
                      ? 0
                      : (_elapsed / _step.seconds).clamp(0.0, 1.0),
                  minHeight: 6,
                ),
              ],
              const SizedBox(height: 18),
              if (!_resting)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 20, color: scheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _step.cue(_ar),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              if (_resting)
                FilledButton(
                  onPressed: _skipRest,
                  child: Text(_ar ? 'التمرين التالي' : 'Next exercise'),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _toggle,
                        icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                        label: Text(_running
                            ? (_ar ? 'إيقاف مؤقت' : 'Pause')
                            : (_elapsed == 0
                                ? (_ar ? 'ابدأ' : 'Start')
                                : (_ar ? 'أكمل' : 'Resume'))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _advance,
                        child: Text(_ar ? 'تم، التالي' : 'Done, next'),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(_ar ? 'إنهاء الجلسة' : 'End the session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
