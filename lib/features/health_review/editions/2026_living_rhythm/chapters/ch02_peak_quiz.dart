import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';
import '../background_art.dart';

/// Chapter 02 — Crisp Alabaster Paper world: interactive "Guess your busiest month" quiz
/// inspired by YouTube Music Recap, executed with Swiss flat-ink typography.
class Ch02PeakQuiz extends StatefulWidget {
  const Ch02PeakQuiz({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
    this.initialGuess,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;
  final String? initialGuess;

  @override
  State<Ch02PeakQuiz> createState() => _Ch02PeakQuizState();
}

class _Ch02PeakQuizState extends State<Ch02PeakQuiz> {
  late String? _picked = widget.initialGuess;

  @override
  void didUpdateWidget(Ch02PeakQuiz old) {
    super.didUpdateWidget(old);
    if (!widget.active && old.active) {
      // Keep result if user already guessed; reset only when review changes.
      if (old.review.id != widget.review.id) _picked = widget.initialGuess;
    }
  }

  void _pick(String choice) {
    if (_picked != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _picked = choice);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final r = widget.review;
    final options = r.peakQuizOptions();
    final winner = r.peakPeriodLabel;
    final revealed = _picked != null;
    final gotIt = _picked == winner;

    return ColoredBox(
      color: p.paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReviewBackgroundArt(motif: ReviewBackgroundMotif.weave, color: p.tealDeep),
          const GrainTextureOverlay(isLight: true, opacity: 0.032),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 92, 26, 72),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 30,
                    child: Text(
                      r.isYearly ? 'QUICK GUESS' : 'MOMENT OF FOCUS',
                      style: t.monoLabel(size: 11, color: p.tealDeep, letterSpacing: 1.8),
                    ),
                  ),
                  const SizedBox(height: 14),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 100,
                    child: Text(
                      r.isYearly
                          ? 'Which month did you show up the most?'
                          : 'Which week carried your strongest rhythm?',
                      style: t.display(
                        size: 34,
                        color: p.ink,
                        height: 1.06,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 170,
                    child: Text(
                      revealed
                          ? (gotIt
                              ? 'Spot on — $winner led with ${r.peakPeriodCount} check-ins.'
                              : 'It was $winner — ${r.peakPeriodCount} check-ins logged.')
                          : 'Tap a tile to reveal your peak ${r.isYearly ? 'month' : 'week'}.',
                      style: t.editorial(
                        size: 22,
                        color: revealed ? p.tealDeep : const Color(0xFF475569),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  for (var i = 0; i < options.length; i += 2) ...[
                    if (i > 0) const SizedBox(height: 12),
                    EditorialReveal(
                      active: widget.active,
                      delayMs: 220 + i * 50,
                      child: Row(
                        children: [
                          Expanded(child: _tile(options[i], winner, revealed, p, t)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: i + 1 < options.length
                                ? _tile(options[i + 1], winner, revealed, p, t)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (revealed) ...[
                    const SizedBox(height: 26),
                    EditorialReveal(
                      active: true,
                      delayMs: 40,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: p.tealDeep,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PEAK ${r.isYearly ? 'MONTH' : 'WEEK'}',
                                    style: t.monoLabel(size: 10, color: p.tealBright, letterSpacing: 1.5),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    winner,
                                    style: t.display(size: 26, color: Colors.white, letterSpacing: -0.6),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${r.peakPeriodCount}',
                              style: t.display(size: 38, color: p.tealBright, tabular: true, letterSpacing: -1.4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(String label, String winner, bool revealed, ReviewEditionPalette p, ReviewTypography t) {
    final isWinner = label == winner;
    final isPicked = label == _picked;

    Color bg = Colors.white;
    Color fg = p.ink;
    Color border = p.ink.withValues(alpha: 0.16);
    if (revealed) {
      if (isWinner) {
        bg = p.tealDeep;
        fg = Colors.white;
        border = p.tealDeep;
      } else if (isPicked) {
        bg = p.indigoDeep.withValues(alpha: 0.10);
        fg = p.ink;
        border = p.indigoDeep;
      } else {
        bg = Colors.white.withValues(alpha: 0.55);
        fg = const Color(0xFF94A3B8);
        border = p.ink.withValues(alpha: 0.08);
      }
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: revealed ? null : () => _pick(label),
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: revealed && isWinner ? 2 : 1.2),
          ),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: t.display(size: 19, color: fg, letterSpacing: -0.4),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (revealed && isWinner)
                Icon(Icons.check_rounded, size: 20, color: p.tealBright)
              else if (!revealed)
                Icon(Icons.arrow_outward_rounded, size: 17, color: p.ink.withValues(alpha: 0.32)),
            ],
          ),
        ),
      ),
    );
  }
}
