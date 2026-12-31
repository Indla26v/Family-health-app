# Health Review Module (`lib/features/health_review`)

Self-contained, pluggable, cross-platform (**Android, Windows & Web**) editorial review engine. Host app files (`store.dart`, `settings.dart`, `today.dart`) import **only** `health_review_module.dart`.

## Architecture

- `health_review_module.dart` — Single public entrypoint for the host app.
- `edition_contract.dart` — Complete pluggable contract: `ReviewEdition`, `ReviewChapterSpec`, `ReviewPosterTemplate`, `ReviewTypography`, `ReviewEditionPalette`, `ReviewTransitionKind`.
- `data/health_review.dart` — Pure Dart analytics engine, JSON snapshot model (`activeDayKeys`, `seasons`, `multiYearArc`, `familyContributions`, `userNote`, `posterThemeId`, `editionId`).
- `engine/`
  - `review_story_shell.dart` — Full-bleed mobile player + widescreen (`>= 900px`) split editorial stage with clickable chapter rail, keyboard shortcuts (`Left`/`Right`, `Space`, `1–8`), haptics, auto-save, keepsake notes.
  - `review_transitions.dart` — `irisExpand`, `verticalCurtain`, `chromaticWipe`, `parallaxSlide`, `depthScale`, `OdometerNumber`, `EditorialReveal`, `GrainTextureOverlay`.
  - `poster_exporter.dart` — Cross-platform `RepaintBoundary` → high-DPI PNG exporter via `FilePicker.saveFile` (works on Android, Windows & Web with zero `dart:io`).
- `editions/`
  - `active_edition.dart` — **One-line annual switch** (`kActiveReviewEdition`).
  - `2026_living_rhythm/` — *Living Rhythm* (2026): 8 distinct alternating light/dark/brand-color chapters + 3 collectible PNG poster themes.
- `ui/`
  - `reviews_hub.dart` — Magazine-shelf archive in Settings (responsive 2-column grid on wide web).
  - `review_entry_card.dart` — `ReviewReplayCard` (Today) and `HealthReviewsSettingsGroup` (Settings).

## How a Scheduled Yearly Task Replaces the Entire Design

1. Create `lib/features/health_review/editions/<YEAR>_<slug>/` containing:
   - `edition.dart` exporting `final ReviewEdition k<Name><YEAR>`
   - `chapters/*.dart` (brand-new layouts, color worlds, transitions, metaphors!)
   - `posters.dart` (new collectible poster templates!)
2. Optionally add new bundled fonts under `assets/fonts/` (declared in `pubspec.yaml`).
3. Flip the single line in `lib/features/health_review/editions/active_edition.dart`:
   - Register the new edition in `kReviewEditionRegistry`.
   - Set `kActiveReviewEdition = k<Name><YEAR>;`.
4. Verify & deploy:
   ```bash
   dart analyze lib/features/health_review/
   flutter test test/health_review_test.dart
   flutter build web --release
   ```
5. Commit & deploy. Zero edits required to `store.dart`, `settings.dart`, or `today.dart`.
