import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../ui/widgets/common.dart';
import '../../../ui/widgets/motion.dart';
import '../data/health_review.dart';
import '../editions/active_edition.dart';
import '../engine/review_story_shell.dart';
import '../engine/review_transitions.dart';
import 'reviews_hub.dart';

/// Compact editorial replay banner for the Today screen.
/// Reads its palette, typography, and edition name straight from [kActiveReviewEdition].
class ReviewReplayCard extends StatelessWidget {
  const ReviewReplayCard({
    super.key,
    required this.store,
    required this.year,
    required this.memberName,
    this.memberId,
  });

  final AppStore store;
  final int year;
  final String memberName;
  final String? memberId;

  @override
  Widget build(BuildContext context) {
    final edition = kActiveReviewEdition;
    final p = edition.palette;
    final t = edition.typography;
    final savedCount = store.savedReviews.length;

    return Pressable(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.tealDeep, const Color(0xFF0A3236), p.indigoDeep],
            ),
            boxShadow: context.c.cardShadow,
          ),
          child: Stack(
            children: [
              Positioned(
                right: -10,
                top: -18,
                child: IgnorePointer(
                  child: Text(
                    '$year',
                    style: t.display(
                      size: 86,
                      color: Colors.white.withValues(alpha: 0.08),
                      letterSpacing: -4,
                    ),
                  ),
                ),
              ),
              const Positioned.fill(child: GrainTextureOverlay(opacity: 0.045)),
              InkWell(
                onTap: () {
                  final rev = buildHealthReview(
                    store,
                    kind: ReviewKind.yearly,
                    memberId: memberId,
                    year: year,
                    editionId: edition.id,
                  );
                  openHealthReviewStory(context, rev, autoSave: true);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.tealBright,
                        ),
                        child: Icon(Icons.play_arrow_rounded, size: 22, color: p.ink),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$year Year in Review',
                              style: t.display(size: 16, color: Colors.white, letterSpacing: -0.3),
                            ),
                            Text(
                              savedCount > 0
                                  ? '$memberName · $savedCount saved in Settings'
                                  : '$memberName · ${edition.name}',
                              style: t.editorial(size: 17, color: p.tealBright.withValues(alpha: 0.92)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ReviewsHubScreen(initialKind: ReviewKind.monthly, initialMemberId: memberId),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text('All', style: t.display(size: 13, color: p.tealBright, letterSpacing: 0)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Self-contained Settings group listing the Reviews Hub and latest saved reviews.
class HealthReviewsSettingsGroup extends StatelessWidget {
  const HealthReviewsSettingsGroup({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final saved = store.savedReviewsFor();

    Widget row(IconData icon, String title, String sub, VoidCallback onTap, {Widget? trailing}) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              children: [
                IconBadge(icon, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(title), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(sub, style: TextStyle(fontSize: 13, color: c.textSecondary, height: 18 / 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                ?trailing,
                Icon(Icons.chevron_right_rounded, color: c.textSecondary),
              ],
            ),
          ),
        );

    final rows = <Widget>[
      row(
        Icons.auto_awesome_rounded,
        'Monthly & yearly reviews',
        saved.isEmpty
            ? '${kActiveReviewEdition.name} · create recaps'
            : 'Replay, refresh or create new',
        () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ReviewsHubScreen()),
        ),
        trailing: saved.isEmpty
            ? const StatusPill(label: 'New', tone: 'info')
            : StatusPill(label: '${saved.length} saved', tone: 'ok'),
      ),
      for (final rev in saved.take(2))
        row(
          rev.kind == ReviewKind.yearly ? Icons.workspace_premium_rounded : Icons.calendar_month_rounded,
          rev.title,
          rev.userNote.isNotEmpty
              ? '${rev.memberName} · "${rev.userNote}"'
              : '${rev.memberName} · ${rev.personaTitle}',
          () => openHealthReviewStory(context, rev, autoSave: false),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            tr('Health reviews').toUpperCase(),
            style: TextStyle(fontSize: 12, letterSpacing: .6, fontWeight: FontWeight.w700, color: c.textSecondary),
          ),
        ),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider1(),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
