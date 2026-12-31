/// Public entrypoint for the modular Monthly & Yearly Health Review feature.
///
/// The host app only imports this single file. To replace the entire review
/// experience each year (layout worlds, chapters, fonts, transitions, posters),
/// update `editions/active_edition.dart`.
library;

export 'data/health_review.dart';
export 'edition_contract.dart';
export 'editions/active_edition.dart';
export 'engine/poster_exporter.dart';
export 'engine/review_story_shell.dart';
export 'engine/review_transitions.dart';
export 'ui/review_entry_card.dart';
export 'ui/reviews_hub.dart';
