import '../edition_contract.dart';
import '2026_living_rhythm/edition.dart';

/// ONE-LINE ANNUAL SWITCH controlling the active Monthly & Yearly Review design edition.
///
/// Scheduled yearly redesign checklist:
/// 1. Add `editions/<YEAR>_<slug>/` implementing a `ReviewEdition`.
/// 2. Import it here and register it in `kReviewEditionRegistry`.
/// 3. Update `kActiveReviewEdition` below to point to the new edition.
final ReviewEdition kActiveReviewEdition = kLivingRhythm2026;

/// Registry mapping edition IDs and years so saved reviews replay cleanly.
final Map<String, ReviewEdition> kReviewEditionRegistry = {
  'living-rhythm-2026': kLivingRhythm2026,
};

ReviewEdition resolveReviewEdition({String? editionId, int? year}) {
  if (editionId != null) {
    final exact = kReviewEditionRegistry[editionId];
    if (exact != null) return exact;
  }
  if (year != null) {
    for (final edition in kReviewEditionRegistry.values) {
      if (edition.year == year) return edition;
    }
  }
  return kActiveReviewEdition;
}
