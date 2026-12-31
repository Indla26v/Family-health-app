import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/strings.dart';
import '../../../ui/widgets/common.dart';
import '../../../ui/widgets/motion.dart';
import '../data/health_review.dart';
import '../edition_contract.dart';
import '../editions/active_edition.dart';
import 'poster_exporter.dart';
import 'review_transitions.dart';

/// Opens the modular Health Review story for any [ReviewEdition].
Future<void> openHealthReviewStory(BuildContext context, HealthReview review, {bool autoSave = true, ReviewEdition? edition}) {
  final active = edition ?? resolveReviewEdition(editionId: review.editionId, year: review.year);
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: motion(context, const Duration(milliseconds: 360)),
      reverseTransitionDuration: motion(context, const Duration(milliseconds: 240)),
      pageBuilder: (_, _, _) => HealthReviewStoryScreen(review: review, edition: active, autoSave: autoSave),
      transitionsBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved), child: child),
        );
      },
    ),
  );
}

/// Edition-agnostic story engine:
/// - Mobile (`< 900px`): full-bleed alternating-world cinema story
/// - Web / Desktop (`>= 900px`): asymmetric editorial split stage with clickable chapter rail
class HealthReviewStoryScreen extends StatelessWidget {
  const HealthReviewStoryScreen({
    super.key,
    required this.review,
    this.edition,
    this.autoSave = true,
    this.initialSlide = 0,
    this.autoPlay = true,
  });

  final HealthReview review;
  final ReviewEdition? edition;
  final bool autoSave;
  final int initialSlide;
  final bool autoPlay;

  @override
  Widget build(BuildContext context) {
    final store = watchStore(context);
    final safe = review.accessible(store);
    if (safe == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Review unavailable')),
      );
    }
    return _Story(
      key: ValueKey((safe.id, store.visibleMembers.map((m) => m.id).join('|'))),
      review: safe,
      edition: edition,
      autoSave: autoSave,
      initialSlide: initialSlide,
      autoPlay: autoPlay,
    );
  }
}

class _Story extends StatefulWidget {
  const _Story({
    super.key,
    required this.review,
    required this.edition,
    required this.autoSave,
    required this.initialSlide,
    required this.autoPlay,
  });
  final HealthReview review;
  final ReviewEdition? edition;
  final bool autoSave;
  final int initialSlide;
  final bool autoPlay;
  @override
  State<_Story> createState() => _HealthReviewStoryScreenState();
}

class _HealthReviewStoryScreenState extends State<_Story> with TickerProviderStateMixin {
  late final ReviewEdition _edition = widget.edition ?? resolveReviewEdition(editionId: widget.review.editionId, year: widget.review.year);
  late final List<ReviewChapterSpec> _chapters = _edition.chaptersFor(widget.review);

  late final AnimationController _storyTimer = AnimationController(
    vsync: this,
    duration: _chapters[_index].autoAdvance ?? _edition.autoAdvance,
  );
  late final AnimationController _transition = AnimationController(vsync: this, duration: const Duration(milliseconds: 460), value: 1);
  late final FocusNode _focus = FocusNode();

  late int _index = widget.initialSlide.clamp(0, _chapters.length - 1);
  int _prevIndex = 0;
  late bool _playing = widget.autoPlay;
  bool _pausedByHold = false;
  bool _saved = false;
  bool _exporting = false;
  bool _didInit = false;
  late String _posterThemeId = widget.review.posterThemeId ?? _edition.posters.first.id;
  late String _userNote = widget.review.userNote;

  @override
  void initState() {
    super.initState();
    _prevIndex = _index;
    _storyTimer.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && _playing && !_pausedByHold) {
        if (_index < _chapters.length - 1) {
          _goTo(_index + 1);
        } else {
          setState(() => _playing = false);
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      _didInit = true;
      final store = readStore(context);
      final existing = store.findSavedReview(
        widget.review.kind,
        memberId: widget.review.memberId,
        year: widget.review.year,
        month: widget.review.month,
      );
      _saved = existing != null;
      if (existing != null) {
        _userNote = existing.userNote.isNotEmpty ? existing.userNote : _userNote;
        _posterThemeId = existing.posterThemeId ?? _posterThemeId;
      }
      if (widget.autoSave && !_saved) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !identical(widget.review.accessible(store), widget.review)) return;
          store.saveReview(_snapshotWithMeta());
          setState(() => _saved = true);
        });
      }
      if (reduceMotion(context)) {
        _playing = false;
        _storyTimer.value = 1;
        _transition.value = 1;
      } else if (_playing) {
        _storyTimer.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _storyTimer.dispose();
    _transition.dispose();
    _focus.dispose();
    super.dispose();
  }

  HealthReview _snapshotWithMeta() => widget.review.copyWith(editionId: _edition.id, userNote: _userNote, posterThemeId: _posterThemeId);

  void _goTo(int target) {
    final next = target.clamp(0, _chapters.length - 1);
    if (next == _index) {
      if (_playing && !reduceMotion(context)) _storyTimer.forward(from: 0);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _prevIndex = _index;
      _index = next;
      _storyTimer.duration = _chapters[next].autoAdvance ?? _edition.autoAdvance;
    });
    if (reduceMotion(context)) {
      _transition.value = 1;
    } else {
      _transition.forward(from: 0);
    }
    if (_playing && !reduceMotion(context)) {
      _storyTimer.forward(from: 0);
    } else {
      _storyTimer.value = 0;
    }
  }

  void _togglePlay() {
    if (reduceMotion(context)) return;
    setState(() => _playing = !_playing);
    if (_playing) {
      if (_index == _chapters.length - 1 && _storyTimer.value >= 1) {
        _goTo(0);
      } else {
        _storyTimer.forward();
      }
    } else {
      _storyTimer.stop();
    }
  }

  void _toggleSave() {
    final store = readStore(context);
    if (_saved) {
      final existing = store.findSavedReview(
        widget.review.kind,
        memberId: widget.review.memberId,
        year: widget.review.year,
        month: widget.review.month,
      );
      if (existing != null) store.deleteReview(existing.id);
      setState(() => _saved = false);
      toast(context, 'Removed from Settings');
    } else {
      HapticFeedback.mediumImpact();
      store.saveReview(_snapshotWithMeta());
      setState(() => _saved = true);
      toast(context, tr('Saved in Settings'), ok: true);
    }
  }

  void _saveNote(String note) {
    setState(() => _userNote = note.trim());
    readStore(context).saveReview(_snapshotWithMeta());
    if (!_saved) setState(() => _saved = true);
    toast(context, 'Note saved to Settings', ok: true);
  }

  void _selectPosterTheme(String themeId) {
    HapticFeedback.selectionClick();
    setState(() => _posterThemeId = themeId);
    if (_saved) {
      readStore(context).saveReview(_snapshotWithMeta());
    }
  }

  Future<void> _exportPng(GlobalKey boundaryKey) async {
    if (_exporting || !identical(widget.review.accessible(readStore(context)), widget.review)) return;
    setState(() => _exporting = true);
    try {
      final slug = widget.review.memberName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
      final period = widget.review.isYearly
          ? '${widget.review.year}'
          : '${widget.review.year}-${(widget.review.month ?? 1).toString().padLeft(2, '0')}';
      final savedPath = await exportPosterPng(
        boundaryKey: boundaryKey,
        canExport: () => mounted && identical(widget.review.accessible(readStore(context)), widget.review),
        fileName: 'family-health-$slug-$period-review.png',
      );
      if (!mounted) return;
      if (savedPath != null) {
        HapticFeedback.mediumImpact();
        toast(context, 'Poster saved as PNG', ok: true);
      }
    } catch (e) {
      debugPrint('Poster export failed: $e');
      if (mounted) toast(context, 'Could not export poster image', ok: false);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _copySummary() async {
    final safe = _snapshotWithMeta().accessible(readStore(context));
    if (safe == null) return;
    await Clipboard.setData(ClipboardData(text: safe.shareSummaryText()));
    if (!mounted) return;
    toast(context, 'Review summary copied', ok: true);
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.arrowRight) {
      if (_index < _chapters.length - 1) _goTo(_index + 1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft) {
      if (_index > 0) _goTo(_index - 1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.space && _focus.hasPrimaryFocus) {
      _togglePlay();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    // Number keys 1..9 jump directly to chapters on web/desktop.
    final idx = k.keyId - LogicalKeyboardKey.digit1.keyId;
    if (idx >= 0 && idx < _chapters.length && _focus.hasPrimaryFocus) {
      _goTo(idx);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final chapter = _chapters[_index];
    final prevChapter = _chapters[_prevIndex.clamp(0, _chapters.length - 1)];
    final callbacks = ReviewChapterCallbacks(
      onAdvance: () {
        if (_index < _chapters.length - 1) _goTo(_index + 1);
      },
      onGoToChapter: _goTo,
      onSaveNote: _saveNote,
      onSelectPosterTheme: _selectPosterTheme,
      onExportPng: _exportPng,
      onCopySummary: _copySummary,
      onToggleSave: _toggleSave,
      onClose: () => Navigator.of(context).maybePop(),
      saved: _saved,
      exporting: _exporting,
      posterThemeId: _posterThemeId,
      userNote: _userNote,
    );

    return Scaffold(
      backgroundColor: chapter.worldColor,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _handleKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isSplitWeb = constraints.maxWidth >= 900;
            final isTablet = constraints.maxWidth >= 560 && !isSplitWeb;
            final stage = _buildStage(chapter, prevChapter, callbacks, framed: isSplitWeb || isTablet);

            if (!isSplitWeb && !isTablet) return stage;

            // Adaptive ambient backdrop color-shifts smoothly with every chapter world!
            final railInk = chapter.isLightWorld ? _edition.palette.ink : _edition.palette.paper;
            final railMuted = chapter.isLightWorld ? const Color(0xFF475569) : _edition.palette.inkMuted;

            return AnimatedContainer(
              duration: motion(context, const Duration(milliseconds: 520)),
              curve: Curves.easeOutCubic,
              color: Color.lerp(chapter.worldColor, chapter.isLightWorld ? Colors.white : Colors.black, chapter.isLightWorld ? 0.25 : 0.35),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GrainTextureOverlay(isLight: chapter.isLightWorld, opacity: 0.035),
                  Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: isSplitWeb ? 48 : 20, vertical: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (isSplitWeb) ...[
                            // True Widescreen Editorial Chapter Rail
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: 320, maxHeight: constraints.maxHeight - 48),
                              child: SingleChildScrollView(
                                child: _WebChapterRail(
                                  review: widget.review,
                                  edition: _edition,
                                  chapters: _chapters,
                                  activeIndex: _index,
                                  ink: railInk,
                                  muted: railMuted,
                                  isLightWorld: chapter.isLightWorld,
                                  onSelect: _goTo,
                                ),
                              ),
                            ),
                            const SizedBox(width: 48),
                          ],
                          // Prev arrow
                          _NavArrow(
                            icon: Icons.chevron_left_rounded,
                            tooltip: 'Previous chapter',
                            enabled: _index > 0,
                            ink: railInk,
                            isLight: chapter.isLightWorld,
                            onTap: () => _goTo(_index - 1),
                          ),
                          const SizedBox(width: 18),
                          // Generous 9:16 cinema canvas
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isSplitWeb ? 448 : 420,
                              maxHeight: (constraints.maxHeight - 56).clamp(480, 860),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(color: railInk.withValues(alpha: chapter.isLightWorld ? 0.14 : 0.18), width: 1.2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: chapter.isLightWorld ? 0.16 : 0.45),
                                    blurRadius: 48,
                                    spreadRadius: -8,
                                    offset: const Offset(0, 22),
                                  ),
                                ],
                              ),
                              child: ClipRRect(borderRadius: BorderRadius.circular(31), child: stage),
                            ),
                          ),
                          const SizedBox(width: 18),
                          _NavArrow(
                            icon: Icons.chevron_right_rounded,
                            tooltip: 'Next chapter',
                            enabled: _index < _chapters.length - 1,
                            ink: railInk,
                            isLight: chapter.isLightWorld,
                            onTap: () => _goTo(_index + 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStage(ReviewChapterSpec chapter, ReviewChapterSpec prevChapter, ReviewChapterCallbacks callbacks, {required bool framed}) {
    final fg = chapter.foregroundColor;
    final muted = chapter.mutedColor;
    final isLight = chapter.isLightWorld;
    final isLast = _index == _chapters.length - 1;
    // Quiz slide (id == 'peak_quiz') should keep its center interactive instead of side tap stealing clicks.
    final interactiveCenter =
        const ['peak_quiz', 'seasons', 'living_pulse', 'multi_year', 'family_arc'].any(chapter.id.startsWith) || isLast;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -250 && _index < _chapters.length - 1) _goTo(_index + 1);
        if (v > 250 && _index > 0) _goTo(_index - 1);
      },
      onLongPressStart: (_) {
        setState(() => _pausedByHold = true);
        _storyTimer.stop();
      },
      onLongPressEnd: (_) {
        setState(() => _pausedByHold = false);
        if (_playing && !reduceMotion(context)) _storyTimer.forward();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Keep the outgoing page only while the transition needs it.
          if (_prevIndex != _index)
            AnimatedBuilder(
              animation: _transition,
              child: TickerMode(
                enabled: false,
                child: IgnorePointer(
                  child: ExcludeSemantics(child: prevChapter.builder(context, widget.review, false, _edition, callbacks)),
                ),
              ),
              builder: (_, child) => _transition.isCompleted ? const SizedBox.shrink() : child!,
            ),
          AnimatedBuilder(
            animation: _transition,
            builder: (_, child) => ChapterTransitionWrapper(
              kind: chapter.transition,
              progress: _transition.value,
              worldColor: chapter.worldColor,
              child: child!,
            ),
            child: KeyedSubtree(
              key: ValueKey('cur-${chapter.id}'),
              child: chapter.builder(context, widget.review, true, _edition, callbacks),
            ),
          ),
          // Side tap zones (kept narrow on interactive slides so quizzes & charts respond freely).
          if (!interactiveCenter) ...[
            Positioned(
              top: 90,
              bottom: 84,
              left: 0,
              width: 64,
              child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: _index > 0 ? () => _goTo(_index - 1) : null),
            ),
            Positioned(
              top: 90,
              bottom: 84,
              right: 0,
              width: 64,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _index < _chapters.length - 1 ? () => _goTo(_index + 1) : null,
              ),
            ),
          ],
          // Adaptive top story chrome (inverts cleanly for light paper vs dark worlds!)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              top: !framed,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, framed ? 14 : 10, 10, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _storyTimer,
                      builder: (_, _) => Row(
                        children: [
                          for (var i = 0; i < _chapters.length; i++) ...[
                            if (i > 0) SizedBox(width: _chapters.length > 20 ? 1 : 4),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _goTo(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Container(
                                    height: 2.5,
                                    decoration: BoxDecoration(color: fg.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(999)),
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: i < _index
                                          ? 1.0
                                          : i == _index
                                          ? (_playing ? _storyTimer.value.clamp(0.06, 1.0) : 1.0)
                                          : 0.0,
                                      child: Container(
                                        decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(999)),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: widget.review.color),
                          child: Text(
                            widget.review.memberInitial,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.review.memberName,
                                style: _edition.typography.display(size: 13, color: fg, letterSpacing: -0.2),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                widget.review.periodBadge,
                                style: _edition.typography.monoLabel(size: 10, color: muted, letterSpacing: 1.0),
                              ),
                            ],
                          ),
                        ),
                        _ChromeBtn(
                          icon: _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          tooltip: _saved ? tr('Saved in Settings') : tr('Save to Settings'),
                          color: _saved ? (isLight ? _edition.palette.tealDeep : _edition.palette.tealBright) : fg,
                          bg: fg.withValues(alpha: 0.10),
                          onTap: _toggleSave,
                        ),
                        if (!reduceMotion(context))
                          _ChromeBtn(
                            icon: _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            tooltip: _playing ? 'Pause story' : 'Play story',
                            color: fg,
                            bg: fg.withValues(alpha: 0.10),
                            onTap: _togglePlay,
                          ),
                        _ChromeBtn(
                          icon: Icons.close_rounded,
                          tooltip: tr('Close'),
                          color: fg,
                          bg: fg.withValues(alpha: 0.10),
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Minimal editorial bottom nav bar
          if (!isLast)
            Positioned(
              left: 20,
              right: 20,
              bottom: 0,
              child: SafeArea(
                top: false,
                bottom: !framed,
                child: Padding(
                  padding: EdgeInsets.only(bottom: framed ? 16 : 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${(_index + 1).toString().padLeft(2, '0')} / ${_chapters.length.toString().padLeft(2, '0')}',
                        style: _edition.typography.monoLabel(size: 11, color: muted, letterSpacing: 1.2),
                      ),
                      TextButton(
                        onPressed: () => _goTo(_index + 1),
                        style: TextButton.styleFrom(
                          foregroundColor: isLight ? _edition.palette.paper : _edition.palette.ink,
                          backgroundColor: isLight ? _edition.palette.ink : _edition.palette.paper,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Next',
                              style: _edition.typography.display(
                                size: 13,
                                color: isLight ? _edition.palette.paper : _edition.palette.ink,
                                letterSpacing: -0.1,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: isLight ? _edition.palette.tealBright : _edition.palette.tealDeep,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChromeBtn extends StatelessWidget {
  const _ChromeBtn({required this.icon, required this.tooltip, required this.color, required this.bg, required this.onTap});
  final IconData icon;
  final String tooltip;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(backgroundColor: bg, shape: const CircleBorder()),
      icon: Icon(icon, size: 18, color: color),
    );
  }
}

class _NavArrow extends StatelessWidget {
  const _NavArrow({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.ink,
    required this.isLight,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final Color ink;
  final bool isLight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: enabled ? 1.0 : 0.25,
      duration: const Duration(milliseconds: 180),
      child: IconButton(
        tooltip: tooltip,
        onPressed: enabled ? onTap : null,
        style: IconButton.styleFrom(
          backgroundColor: ink.withValues(alpha: isLight ? 0.08 : 0.12),
          foregroundColor: ink,
          fixedSize: const Size(46, 46),
        ),
        icon: Icon(icon, size: 26),
      ),
    );
  }
}

class _WebChapterRail extends StatelessWidget {
  const _WebChapterRail({
    required this.review,
    required this.edition,
    required this.chapters,
    required this.activeIndex,
    required this.ink,
    required this.muted,
    required this.isLightWorld,
    required this.onSelect,
  });

  final HealthReview review;
  final ReviewEdition edition;
  final List<ReviewChapterSpec> chapters;
  final int activeIndex;
  final Color ink;
  final Color muted;
  final bool isLightWorld;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(edition.name.toUpperCase(), style: edition.typography.monoLabel(size: 11, color: muted, letterSpacing: 2.0)),
        const SizedBox(height: 10),
        Text(review.title, style: edition.typography.display(size: 32, color: ink, height: 1.05, letterSpacing: -1.0)),
        const SizedBox(height: 6),
        Text('${review.memberName} · ${review.personaTitle}', style: edition.typography.editorial(size: 20, color: muted)),
        const SizedBox(height: 28),
        for (var i = 0; i < chapters.length; i++)
          InkWell(
            onTap: () => onSelect(i),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: i == activeIndex ? 24 : 8,
                    height: 3,
                    decoration: BoxDecoration(
                      color: i == activeIndex ? ink : muted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    (i + 1).toString().padLeft(2, '0'),
                    style: edition.typography.monoLabel(size: 11, color: i == activeIndex ? ink : muted.withValues(alpha: 0.7)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      chapters[i].title,
                      style: edition.typography.display(
                        size: 14,
                        color: i == activeIndex ? ink : muted.withValues(alpha: 0.8),
                        weight: i == activeIndex ? FontWeight.w700 : FontWeight.w500,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
        Text(
          'Keys: Left / Right · Space · 1–${chapters.length.clamp(1, 9)}',
          style: edition.typography.monoLabel(size: 10, color: muted.withValues(alpha: 0.65), letterSpacing: 0.6),
        ),
      ],
    );
  }
}
