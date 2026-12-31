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
  - `2026_living_rhythm/` — *Living Rhythm* (2026): alternating light, dark and brand-color pages for individual measures, trends and family highlights + 3 collectible PNG poster themes.
- `ui/`
  - `reviews_hub.dart` — Magazine-shelf archive in Settings (responsive 2-column grid on wide web).
  - `review_entry_card.dart` — `ReviewReplayCard` (Today) and `HealthReviewsSettingsGroup` (Settings).

## Profile selection and saved reviews

Today and Settings use `reviewProfile` to resolve the selected member, device user or sole visible member. If no default is available, the hub asks the viewer to choose. A null member ID represents the separate Family archive. Never use it as a fallback for an unavailable personal review.

`data/comparisons.dart` builds one person's measurements at a time. The current period ends at the earlier of the review cutoff and the current time. Weight uses the last reading, home measurements use period averages, and confirmed laboratory tests use the immediately preceding result when units match. The history arrays retain missing calendar periods. Blood pressure has two series on a common scale.

Schema 3 saves personal results and named household contributions separately. Household days are distinct across members. Call `accessible(store)` before displaying or sharing a saved review. It removes unavailable contributions, rebuilds legacy data from visible records, and returns null when the owner is unavailable. Notes and poster selections survive refresh. The current store exposes all local members through `visibleMembers`.

Run `flutter test test/health_review_test.dart test/review_shots_test.dart` to check calculations and navigation and capture phone and widescreen layouts in `build/review_v2_shots`.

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
