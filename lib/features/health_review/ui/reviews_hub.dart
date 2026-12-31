import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/strings.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../ui/widgets/common.dart';
import '../../../ui/widgets/motion.dart';
import '../data/health_review.dart';
import '../editions/active_edition.dart';
import '../engine/review_story_shell.dart';
import '../engine/review_transitions.dart';

/// Magazine-shelf hub inside Settings for creating, filtering, replaying,
/// refreshing, copying, and managing saved Monthly & Yearly Health Reviews.
class ReviewsHubScreen extends StatefulWidget {
  const ReviewsHubScreen({super.key, this.initialKind = ReviewKind.yearly, this.initialMemberId});

  final ReviewKind initialKind;
  final String? initialMemberId;

  @override
  State<ReviewsHubScreen> createState() => _ReviewsHubScreenState();
}

class _ReviewsHubScreenState extends State<ReviewsHubScreen> {
  late ReviewKind _kind = widget.initialKind;
  String? _chosen;
  String? _memberId;
  bool _familyArchive = false;
  int? _year;
  int? _month;
  late String _filter = widget.initialKind.name;

  static const _shortMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _periodChipLabel((int, int?) p) => p.$2 == null ? '${p.$1}' : '${_shortMonths[(p.$2! - 1).clamp(0, 11)]} ${p.$1}';

  void _ensurePeriod(List<(int, int?)> periods) {
    if (periods.isEmpty) return;
    final ok = periods.any((p) => p.$1 == _year && (_kind == ReviewKind.yearly || p.$2 == _month));
    if (!ok) {
      _year = periods.first.$1;
      _month = periods.first.$2;
    }
  }

  void _launchReview(AppStore s) {
    if (!s.visibleMembers.any((m) => m.id == _memberId)) return;
    final periods = availableReviewPeriods(s, _kind, memberId: _memberId);
    _ensurePeriod(periods);
    final now = DateTime.now();
    final review = buildHealthReview(
      s,
      kind: _kind,
      memberId: _memberId,
      year: _year ?? now.year,
      month: _kind == ReviewKind.monthly ? (_month ?? now.month) : null,
      editionId: kActiveReviewEdition.id,
    );
    openHealthReviewStory(context, review, autoSave: true);
  }

  void _refreshSaved(AppStore s, HealthReview old) {
    if (old.accessible(s) == null) return;
    final updated = buildHealthReview(
      s,
      kind: old.kind,
      memberId: old.memberId,
      year: old.year,
      month: old.month,
      editionId: kActiveReviewEdition.id,
    );
    s.saveReview(updated);
    toast(context, 'Review updated from latest data', ok: true);
  }

  Future<void> _copySaved(HealthReview r) async {
    final safe = r.accessible(readStore(context));
    if (safe == null) return;
    await Clipboard.setData(ClipboardData(text: safe.shareSummaryText()));
    if (!mounted) return;
    toast(context, 'Review summary copied', ok: true);
  }

  Future<void> _deleteSaved(AppStore s, HealthReview r) async {
    final ok = await confirmDialog(
      context,
      'Delete saved review?',
      'Remove "${r.title}" for ${r.memberName} from Settings? Your health records stay untouched.',
      yes: 'Delete',
    );
    if (ok && mounted) {
      s.deleteReview(r.id);
      toast(context, 'Review deleted', ok: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = watchStore(context);
    final c = context.c;
    final edition = kActiveReviewEdition;
    final p = edition.palette;
    final t = edition.typography;
    final visible = s.visibleMembers;
    _memberId = reviewProfile(s, _chosen ?? widget.initialMemberId);

    final periods = availableReviewPeriods(s, _kind, memberId: _memberId);
    _ensurePeriod(periods);

    final filterKind = switch (_filter) {
      'yearly' => ReviewKind.yearly,
      'monthly' => ReviewKind.monthly,
      _ => null,
    };
    final saved = !_familyArchive && _memberId == null
        ? <HealthReview>[]
        : s
              .savedReviewsFor(kind: filterKind, memberId: _familyArchive ? null : _memberId, filterByMember: true)
              .map((review) => review.accessible(s))
              .whereType<HealthReview>()
              .toList();

    final children = <Widget>[
      // ---- Editorial creator hero
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _kind == ReviewKind.yearly
                ? [p.tealDeep, const Color(0xFF0A3236), p.indigoDeep]
                : [p.indigoDeep, const Color(0xFF1A2557), p.tealDeep],
          ),
          boxShadow: c.glow(AppPalette.light.accent2, 0.22),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -26,
              child: IgnorePointer(
                child: Text(
                  _kind == ReviewKind.yearly
                      ? '${_year ?? DateTime.now().year}'
                      : _shortMonths[((_month ?? DateTime.now().month) - 1).clamp(0, 11)].toUpperCase(),
                  style: t.display(size: 132, color: Colors.white.withValues(alpha: 0.08), letterSpacing: -6, height: 0.9),
                ),
              ),
            ),
            const Positioned.fill(child: GrainTextureOverlay(opacity: 0.05)),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(width: 20, height: 2, color: p.tealBright),
                      const SizedBox(width: 8),
                      Text(edition.name.toUpperCase(), style: t.monoLabel(size: 10, color: p.tealBright, letterSpacing: 1.6)),
                      const Spacer(),
                      Text(
                        'Saved in Settings',
                        style: t.monoLabel(size: 10, color: Colors.white.withValues(alpha: 0.68), letterSpacing: 0.6),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _kind == ReviewKind.yearly ? 'Replay your year.' : 'Replay your month.',
                    style: t.display(size: 32, color: Colors.white, letterSpacing: -1.1, height: 1.05),
                  ),
                  const SizedBox(height: 4),
                  Text(edition.tagline, style: t.editorial(size: 20, color: Colors.white.withValues(alpha: 0.82), height: 1.18)),
                  const SizedBox(height: 18),
                  SegmentedPill<String>(
                    options: const [('yearly', 'Yearly'), ('monthly', 'Monthly')],
                    value: _kind.name,
                    height: 40,
                    fontSize: 13,
                    onChanged: (v) => setState(() {
                      _kind = ReviewKind.values.byName(v);
                      _filter = v;
                      _year = null;
                      _month = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  if (visible.length > 1) ...[
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final m in visible) ...[
                            const SizedBox(width: 8),
                            _EditionChip(
                              label: m.name,
                              selected: _memberId == m.id,
                              accent: m.color,
                              onTap: () => setState(() {
                                _chosen = m.id;
                                _familyArchive = false;
                              }),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var i = 0; i < periods.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _EditionChip(
                            label: _periodChipLabel(periods[i]),
                            selected: _year == periods[i].$1 && (_kind == ReviewKind.yearly || _month == periods[i].$2),
                            accent: p.tealBright,
                            onTap: () => setState(() {
                              _year = periods[i].$1;
                              _month = periods[i].$2;
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _memberId == null ? null : () => _launchReview(s),
                      style: FilledButton.styleFrom(
                        backgroundColor: p.tealBright,
                        foregroundColor: p.ink,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 22),
                      label: Text(
                        _memberId == null
                            ? 'Choose a profile'
                            : _kind == ReviewKind.yearly
                            ? 'Open ${_year ?? DateTime.now().year} edition'
                            : 'Open ${_shortMonths[((_month ?? DateTime.now().month) - 1).clamp(0, 11)]} ${_year ?? DateTime.now().year} edition',
                        style: t.display(size: 15, color: p.ink, letterSpacing: -0.2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // ---- Archive shelf
      Row(
        children: [
          Expanded(
            child: Text(tr('Saved reviews'), style: t.display(size: 20, color: c.text, letterSpacing: -0.4)),
          ),
          Text('${saved.length}', style: t.monoLabel(size: 13, color: c.textSecondary, letterSpacing: 0.4)),
        ],
      ),
      if (s.savedReviewsFor(memberId: null, filterByMember: true).isNotEmpty)
        SegmentedPill<String>(
          options: const [('personal', 'Personal'), ('family', 'Family archive')],
          value: _familyArchive ? 'family' : 'personal',
          height: 38,
          fontSize: 13,
          onChanged: (v) => setState(() => _familyArchive = v == 'family'),
        ),
      SegmentedPill<String>(
        options: const [('all', 'All'), ('yearly', 'Yearly'), ('monthly', 'Monthly')],
        value: _filter,
        height: 38,
        fontSize: 13,
        onChanged: (v) => setState(() => _filter = v),
      ),
      if (saved.isEmpty)
        SurfaceCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                IconBadge(Icons.bookmark_border_rounded, size: 48, color: c.accent, tint: c.accentTint),
                const SizedBox(height: 12),
                Text('No saved editions yet', style: AppText.title),
                const SizedBox(height: 4),
                Text(
                  'Open a monthly or yearly edition above and it will be archived here automatically.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: c.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
        )
      else
        LayoutBuilder(
          builder: (context, box) {
            final twoCol = box.maxWidth >= 600;
            if (!twoCol) {
              return Column(
                children: [
                  for (var i = 0; i < saved.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _ArchiveCard(
                      review: saved[i],
                      onReplay: () => openHealthReviewStory(context, saved[i], autoSave: false),
                      onRefresh: () => _refreshSaved(s, saved[i]),
                      onCopy: () => _copySaved(saved[i]),
                      onDelete: () => _deleteSaved(s, saved[i]),
                    ),
                  ],
                ],
              );
            }
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final r in saved)
                  SizedBox(
                    width: (box.maxWidth - 14) / 2,
                    child: _ArchiveCard(
                      review: r,
                      onReplay: () => openHealthReviewStory(context, r, autoSave: false),
                      onRefresh: () => _refreshSaved(s, r),
                      onCopy: () => _copySaved(r),
                      onDelete: () => _deleteSaved(s, r),
                    ),
                  ),
              ],
            );
          },
        ),
      Text('Insights describe recorded trends only. Not medical advice.', style: TextStyle(fontSize: 13, color: c.textSecondary)),
    ];

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Column(
              children: [
                ScreenHeader(title: tr('Monthly & yearly reviews'), back: true),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(kSide, 8, kSide, 28),
                    itemCount: children.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 18),
                    itemBuilder: (_, i) => i < 3 ? FadeSlideIn(index: i, child: children[i]) : children[i],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditionChip extends StatelessWidget {
  const _EditionChip({required this.label, required this.selected, required this.accent, required this.onTap});
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: motion(context),
        curve: kEaseOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? Colors.white : Colors.white.withValues(alpha: 0.20)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFF090E1A) : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ArchiveCard extends StatelessWidget {
  const _ArchiveCard({required this.review, required this.onReplay, required this.onRefresh, required this.onCopy, required this.onDelete});

  final HealthReview review;
  final VoidCallback onReplay;
  final VoidCallback onRefresh;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final ed = resolveReviewEdition(editionId: review.editionId, year: review.year);
    final tpl = ed.posterById(review.posterThemeId);
    final t = ed.typography;
    final coverBg = review.isYearly ? ed.palette.tealDeep : ed.palette.indigoDeep;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 222),
      child: SurfaceCard(
        padding: EdgeInsets.zero,
        onTap: onReplay,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 86,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: coverBg),
              child: Stack(
                children: [
                  Positioned(
                    right: -10,
                    top: -12,
                    child: Text(
                      review.isYearly ? '${review.year}' : review.periodShort.split(' ').first.toUpperCase(),
                      style: t.display(size: 72, color: Colors.white.withValues(alpha: 0.11), letterSpacing: -3),
                    ),
                  ),
                  const Positioned.fill(child: GrainTextureOverlay(opacity: 0.045)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(review.periodBadge, style: t.monoLabel(size: 10, color: ed.palette.tealBright, letterSpacing: 1.2)),
                              const SizedBox(height: 3),
                              Text(
                                review.personaTitle,
                                style: t.display(size: 20, color: Colors.white, letterSpacing: -0.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Review options',
                          icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                          onSelected: (value) {
                            switch (value) {
                              case 'replay':
                                onReplay();
                              case 'refresh':
                                onRefresh();
                              case 'copy':
                                onCopy();
                              case 'delete':
                                onDelete();
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'replay', child: Text('Replay edition')),
                            PopupMenuItem(value: 'refresh', child: Text('Refresh from latest data')),
                            PopupMenuItem(value: 'copy', child: Text('Copy summary')),
                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: review.color),
                        child: Text(
                          review.memberInitial,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(review.memberName, style: t.display(size: 14, color: c.text, letterSpacing: -0.2)),
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tpl.swatch,
                          border: Border.all(color: c.border),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(ago(review.updatedAt), style: TextStyle(fontSize: 12, color: c.textSecondary)),
                    ],
                  ),
                  if (review.userNote.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      '"${review.userNote.trim()}"',
                      style: t.editorial(size: 16, color: c.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    '${review.activeDays} active ${review.activeDays == 1 ? "day" : "days"}',
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
