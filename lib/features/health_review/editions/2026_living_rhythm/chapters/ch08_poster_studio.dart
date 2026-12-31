import 'package:flutter/material.dart';

import '../../../data/health_review.dart';
import '../../../edition_contract.dart';
import '../../../engine/review_transitions.dart';

/// Chapter 08 — Darkroom Poster Studio: 3 live selectable collectible poster themes,
/// real 1080×1920 PNG export (app & web), clipboard copy, and editable keepsake note
/// persisted inside Settings.
class Ch08PosterStudio extends StatefulWidget {
  const Ch08PosterStudio({
    super.key,
    required this.review,
    required this.active,
    required this.edition,
    required this.callbacks,
  });

  final HealthReview review;
  final bool active;
  final ReviewEdition edition;
  final ReviewChapterCallbacks callbacks;

  @override
  State<Ch08PosterStudio> createState() => _Ch08PosterStudioState();
}

class _Ch08PosterStudioState extends State<Ch08PosterStudio> {
  final GlobalKey _posterKey = GlobalKey();
  late final TextEditingController _noteCtl = TextEditingController(text: widget.callbacks.userNote);
  bool _editingNote = false;

  @override
  void didUpdateWidget(Ch08PosterStudio old) {
    super.didUpdateWidget(old);
    if (!_editingNote && _noteCtl.text != widget.callbacks.userNote) {
      _noteCtl.text = widget.callbacks.userNote;
    }
  }

  @override
  void dispose() {
    _noteCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.edition.palette;
    final t = widget.edition.typography;
    final cb = widget.callbacks;
    final poster = widget.edition.posterById(cb.posterThemeId);

    return ColoredBox(
      color: p.ink,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const GrainTextureOverlay(opacity: 0.04),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 78, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 30,
                    child: Text(
                      'COLLECTIBLE POSTER',
                      style: t.monoLabel(size: 10, color: p.tealBright, letterSpacing: 1.8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Real PNG export capture target
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 90,
                    child: RepaintBoundary(
                      key: _posterKey,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: KeyedSubtree(
                          key: ValueKey('${poster.id}-${cb.userNote}'),
                          child: poster.builder(context, widget.review, widget.edition, cb.userNote),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Live poster theme swatches
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 180,
                    child: Row(
                      children: [
                        for (var i = 0; i < widget.edition.posters.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: _swatch(widget.edition.posters[i], poster.id, t, p)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Optional personal keepsake note saved to Settings
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 240,
                    child: _editingNote
                        ? Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _noteCtl,
                                  maxLength: 80,
                                  autofocus: true,
                                  style: const TextStyle(color: Colors.white, fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: 'Add a memory from this ${widget.review.isYearly ? 'year' : 'month'}…',
                                    hintStyle: TextStyle(color: p.inkMuted.withValues(alpha: 0.7), fontSize: 13),
                                    counterText: '',
                                    filled: true,
                                    fillColor: Colors.white.withValues(alpha: 0.08),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: p.tealBright.withValues(alpha: 0.45)),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Save note',
                                onPressed: () {
                                  cb.onSaveNote(_noteCtl.text);
                                  setState(() => _editingNote = false);
                                },
                                style: IconButton.styleFrom(backgroundColor: p.tealBright, foregroundColor: p.ink),
                                icon: const Icon(Icons.check_rounded, size: 20),
                              ),
                            ],
                          )
                        : InkWell(
                            onTap: () => setState(() => _editingNote = true),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.edit_note_rounded, size: 18, color: p.tealBright),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      cb.userNote.isEmpty ? 'Add a keepsake note for Settings' : cb.userNote,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: cb.userNote.isEmpty ? p.inkMuted : p.paper,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 14),
                  // Real PNG Export + Copy + Save status
                  EditorialReveal(
                    active: widget.active,
                    delayMs: 300,
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: cb.exporting ? null : () => cb.onExportPng(_posterKey),
                            style: FilledButton.styleFrom(
                              backgroundColor: p.tealBright,
                              foregroundColor: p.ink,
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: cb.exporting
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: p.ink),
                                  )
                                : const Icon(Icons.download_rounded, size: 18),
                            label: Text(
                              cb.exporting ? 'Saving PNG…' : 'Save poster PNG',
                              style: t.display(size: 13, color: p.ink, letterSpacing: -0.1),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Copy text summary',
                          onPressed: cb.onCopySummary,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.12),
                            foregroundColor: p.paper,
                            minimumSize: const Size(46, 46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: cb.onToggleSave,
                          child: Text(
                            cb.saved ? 'Saved in Settings' : 'Save to Settings',
                            style: t.monoLabel(size: 11, color: p.tealBright, letterSpacing: 0.6),
                          ),
                        ),
                        Text('·', style: TextStyle(color: p.inkMuted)),
                        TextButton(
                          onPressed: cb.onClose,
                          child: Text(
                            'Done',
                            style: t.monoLabel(size: 11, color: p.inkMuted, letterSpacing: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Center(
                    child: Text(
                      'Insights describe recorded trends only. Not medical advice.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: p.inkMuted.withValues(alpha: 0.72)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _swatch(ReviewPosterTemplate tpl, String activeId, ReviewTypography t, ReviewEditionPalette p) {
    final selected = tpl.id == activeId;
    return GestureDetector(
      onTap: () => widget.callbacks.onSelectPosterTheme(tpl.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: selected ? p.tealBright : Colors.white.withValues(alpha: 0.14),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tpl.swatch,
                border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                tpl.name.split(' ').first,
                style: t.monoLabel(size: 10, color: selected ? p.paper : p.inkMuted, letterSpacing: 0.4),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
