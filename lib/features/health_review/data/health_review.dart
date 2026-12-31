import 'dart:math';

import 'package:flutter/material.dart';

import '../../../data/catalog.dart';
import '../../../data/models.dart';
import '../../../data/store.dart';

enum ReviewKind { monthly, yearly }

const _shortMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _fullMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// One bar / point in a review's rhythm chart (months in a year, weeks in a month).
class ReviewSeriesPoint {
  const ReviewSeriesPoint({
    required this.label,
    required this.count,
    this.detail = '',
    this.reports = 0,
    this.vitals = 0,
  });

  final String label;
  final int count;
  final String detail;
  final int reports;
  final int vitals;

  Map<String, dynamic> toJson() => {
        'label': label,
        'count': count,
        'detail': detail,
        'reports': reports,
        'vitals': vitals,
      };

  factory ReviewSeriesPoint.fromJson(Map<String, dynamic> j) => ReviewSeriesPoint(
        label: j['label'] as String? ?? '',
        count: (j['count'] as num?)?.toInt() ?? 0,
        detail: j['detail'] as String? ?? '',
        reports: (j['reports'] as num?)?.toInt() ?? 0,
        vitals: (j['vitals'] as num?)?.toInt() ?? 0,
      );
}

/// Quarterly / seasonal summary for the "Four Seasons of Care" chapter.
class ReviewSeasonSummary {
  const ReviewSeasonSummary({
    required this.id,
    required this.label,
    required this.span,
    required this.count,
    required this.reports,
    required this.vitals,
  });

  final String id;
  final String label;
  final String span;
  final int count;
  final int reports;
  final int vitals;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'span': span,
        'count': count,
        'reports': reports,
        'vitals': vitals,
      };

  factory ReviewSeasonSummary.fromJson(Map<String, dynamic> j) => ReviewSeasonSummary(
        id: j['id'] as String? ?? '',
        label: j['label'] as String? ?? '',
        span: j['span'] as String? ?? '',
        count: (j['count'] as num?)?.toInt() ?? 0,
        reports: (j['reports'] as num?)?.toInt() ?? 0,
        vitals: (j['vitals'] as num?)?.toInt() ?? 0,
      );
}

/// One year along the member or family's multi-year trajectory.
class ReviewYearPoint {
  const ReviewYearPoint({
    required this.year,
    required this.checkIns,
    required this.reports,
    this.keyMetricLabel = '',
    this.keyMetricValue,
    this.keyMetricUnit = '',
  });

  final int year;
  final int checkIns;
  final int reports;
  final String keyMetricLabel;
  final double? keyMetricValue;
  final String keyMetricUnit;

  Map<String, dynamic> toJson() => {
        'year': year,
        'checkIns': checkIns,
        'reports': reports,
        'keyMetricLabel': keyMetricLabel,
        'keyMetricValue': keyMetricValue,
        'keyMetricUnit': keyMetricUnit,
      };

  factory ReviewYearPoint.fromJson(Map<String, dynamic> j) => ReviewYearPoint(
        year: (j['year'] as num?)?.toInt() ?? 0,
        checkIns: (j['checkIns'] as num?)?.toInt() ?? 0,
        reports: (j['reports'] as num?)?.toInt() ?? 0,
        keyMetricLabel: j['keyMetricLabel'] as String? ?? '',
        keyMetricValue: (j['keyMetricValue'] as num?)?.toDouble(),
        keyMetricUnit: j['keyMetricUnit'] as String? ?? '',
      );
}

/// Non-competitive household snapshot for the Family Constellation chapter.
class ReviewMemberArc {
  const ReviewMemberArc({
    required this.memberId,
    required this.name,
    required this.initial,
    required this.colorValue,
    required this.checkIns,
    required this.activeDays,
    required this.reports,
  });

  final String memberId;
  final String name;
  final String initial;
  final int colorValue;
  final int checkIns;
  final int activeDays;
  final int reports;

  Color get color => Color(colorValue);

  Map<String, dynamic> toJson() => {
        'memberId': memberId,
        'name': name,
        'initial': initial,
        'colorValue': colorValue,
        'checkIns': checkIns,
        'activeDays': activeDays,
        'reports': reports,
      };

  factory ReviewMemberArc.fromJson(Map<String, dynamic> j) => ReviewMemberArc(
        memberId: j['memberId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        initial: j['initial'] as String? ?? '?',
        colorValue: (j['colorValue'] as num?)?.toInt() ?? 0xFF0F766E,
        checkIns: (j['checkIns'] as num?)?.toInt() ?? 0,
        activeDays: (j['activeDays'] as num?)?.toInt() ?? 0,
        reports: (j['reports'] as num?)?.toInt() ?? 0,
      );
}

/// Spotlight card for a lab marker or vital trend inside the review.
class ReviewMetricSpotlight {
  const ReviewMetricSpotlight({
    required this.key,
    required this.label,
    required this.latestText,
    required this.unit,
    required this.statusWord,
    required this.tone,
    this.previousText = '',
    this.deltaText = '',
    this.values = const [],
  });

  final String key;
  final String label;
  final String latestText;
  final String unit;
  final String statusWord;

  /// `'ok' | 'warn' | 'danger' | 'info'`
  final String tone;
  final String previousText;
  final String deltaText;
  final List<double> values;

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'latestText': latestText,
        'unit': unit,
        'statusWord': statusWord,
        'tone': tone,
        'previousText': previousText,
        'deltaText': deltaText,
        'values': values,
      };

  factory ReviewMetricSpotlight.fromJson(Map<String, dynamic> j) => ReviewMetricSpotlight(
        key: j['key'] as String? ?? '',
        label: j['label'] as String? ?? '',
        latestText: j['latestText'] as String? ?? '',
        unit: j['unit'] as String? ?? '',
        statusWord: j['statusWord'] as String? ?? '',
        tone: j['tone'] as String? ?? 'info',
        previousText: j['previousText'] as String? ?? '',
        deltaText: j['deltaText'] as String? ?? '',
        values: (j['values'] as List? ?? []).map((e) => (e as num).toDouble()).toList(),
      );
}

/// One highlight / milestone card inside the story and summary.
class ReviewHighlight {
  const ReviewHighlight({
    required this.title,
    required this.valueText,
    required this.detail,
    required this.iconKey,
    this.tone = 'info',
  });

  final String title;
  final String valueText;
  final String detail;
  final String iconKey;
  final String tone;

  Map<String, dynamic> toJson() => {
        'title': title,
        'valueText': valueText,
        'detail': detail,
        'iconKey': iconKey,
        'tone': tone,
      };

  factory ReviewHighlight.fromJson(Map<String, dynamic> j) => ReviewHighlight(
        title: j['title'] as String? ?? '',
        valueText: j['valueText'] as String? ?? '',
        detail: j['detail'] as String? ?? '',
        iconKey: j['iconKey'] as String? ?? 'star',
        tone: j['tone'] as String? ?? 'info',
      );
}

/// Persisted snapshot of a Monthly or Yearly Health Review.
/// Saved locally in `AppStore.savedReviews` so Settings keeps every past edition intact.
class HealthReview {
  const HealthReview({
    required this.id,
    this.editionId,
    required this.kind,
    required this.memberId,
    required this.memberName,
    required this.memberInitial,
    required this.memberColor,
    required this.year,
    this.month,
    required this.createdAt,
    required this.updatedAt,
    required this.personaTitle,
    required this.personaSubtitle,
    required this.totalCheckIns,
    required this.reportsCount,
    required this.labsConfirmedCount,
    required this.labsInRangeCount,
    required this.labsTotalWithRangeCount,
    required this.vitalsCount,
    required this.bpReadingsCount,
    required this.sugarReadingsCount,
    required this.weightReadingsCount,
    required this.spo2ReadingsCount,
    required this.cultFitCount,
    required this.activeDays,
    required this.longestStreakDays,
    required this.peakPeriodLabel,
    required this.peakPeriodCount,
    required this.prevPeriodCheckIns,
    this.avgBpSys,
    this.avgBpDia,
    this.avgFastingSugar,
    this.latestWeight,
    this.weightDelta,
    this.avgSpo2,
    this.rhythm = const [],
    this.seasons = const [],
    this.multiYearArc = const [],
    this.familyContributions = const [],
    this.activeDayKeys = const [],
    this.spotlights = const [],
    this.highlights = const [],
    this.favoriteLabs = const [],
    this.userNote = '',
    this.posterThemeId,
  });

  final String id;
  final String? editionId;
  final ReviewKind kind;

  /// Null means whole family.
  final String? memberId;
  final String memberName;
  final String memberInitial;
  final int memberColor;
  final int year;
  final int? month;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String personaTitle;
  final String personaSubtitle;
  final int totalCheckIns;
  final int reportsCount;
  final int labsConfirmedCount;
  final int labsInRangeCount;
  final int labsTotalWithRangeCount;
  final int vitalsCount;
  final int bpReadingsCount;
  final int sugarReadingsCount;
  final int weightReadingsCount;
  final int spo2ReadingsCount;
  final int cultFitCount;
  final int activeDays;
  final int longestStreakDays;
  final String peakPeriodLabel;
  final int peakPeriodCount;
  final int prevPeriodCheckIns;
  final double? avgBpSys;
  final double? avgBpDia;
  final double? avgFastingSugar;
  final double? latestWeight;
  final double? weightDelta;
  final double? avgSpo2;
  final List<ReviewSeriesPoint> rhythm;
  final List<ReviewSeasonSummary> seasons;
  final List<ReviewYearPoint> multiYearArc;
  final List<ReviewMemberArc> familyContributions;
  final List<String> activeDayKeys;
  final List<ReviewMetricSpotlight> spotlights;
  final List<ReviewHighlight> highlights;
  final List<String> favoriteLabs;
  final String userNote;
  final String? posterThemeId;

  Color get color => Color(memberColor);
  bool get isYearly => kind == ReviewKind.yearly;
  bool get hasActivity => totalCheckIns > 0 || labsConfirmedCount > 0;
  bool get hasMultiYear => multiYearArc.length >= 2;
  bool get hasFamilyConstellation => familyContributions.length >= 2;

  double get inRangeFraction =>
      labsTotalWithRangeCount == 0 ? 0 : (labsInRangeCount / labsTotalWithRangeCount).clamp(0.0, 1.0);

  String get periodLabel =>
      isYearly ? '$year' : '${_fullMonths[(month ?? 1).clamp(1, 12) - 1]} $year';

  String get periodShort =>
      isYearly ? '$year' : '${_shortMonths[(month ?? 1).clamp(1, 12) - 1]} $year';

  String get periodBadge =>
      isYearly ? '$year · YEARLY' : '${_shortMonths[(month ?? 1).clamp(1, 12) - 1].toUpperCase()} $year';

  String get title => isYearly ? '$year Year in Review' : '$periodLabel Review';

  String get comparisonLabel {
    final prevName = isYearly
        ? '${year - 1}'
        : _shortMonths[(((month ?? 1) - 2) % 12 + 12) % 12];
    if (prevPeriodCheckIns == 0) {
      return totalCheckIns > 0 ? 'First active ${isYearly ? 'year' : 'month'} logged' : 'Ready to start tracking';
    }
    final diff = totalCheckIns - prevPeriodCheckIns;
    if (diff == 0) return 'Same pace as $prevName';
    final pct = ((diff.abs() / prevPeriodCheckIns) * 100).round();
    if (diff > 0 && pct > 300) return '+$diff more than $prevName';
    return diff > 0 ? '+$pct% vs $prevName' : '-$pct% vs $prevName';
  }

  /// Four plausible choices for the interactive "Guess your peak" mini-game.
  List<String> peakQuizOptions() {
    if (rhythm.isEmpty || peakPeriodCount == 0) return const [];
    final ranked = [...rhythm]..sort((a, b) => b.count.compareTo(a.count));
    final winner = isYearly
        ? (ranked.first.detail.isNotEmpty ? ranked.first.detail : ranked.first.label)
        : peakPeriodLabel;
    final picks = <String>[winner];
    for (final p in ranked.skip(1)) {
      final candidate = isYearly ? (p.detail.isNotEmpty ? p.detail : p.label) : p.label.replaceFirst('W', 'Week ');
      if (!picks.contains(candidate)) picks.add(candidate);
      if (picks.length >= 4) break;
    }
    if (picks.length < 4 && isYearly) {
      for (final m in const ['March', 'June', 'September', 'December']) {
        if (!picks.contains(m)) picks.add(m);
        if (picks.length >= 4) break;
      }
    }
    // Deterministic shuffle so the winning tile isn't always first.
    final seed = year * 31 + (month ?? 7) + totalCheckIns;
    picks.sort((a, b) => ((a.hashCode ^ seed) & 0xFFFF).compareTo((b.hashCode ^ seed) & 0xFFFF));
    return picks;
  }

  String shareSummaryText() {
    final lines = <String>[
      '${isYearly ? 'Family Health — $year Year in Review' : 'Family Health — $periodLabel Review'}',
      '$memberName · $personaTitle',
      if (userNote.trim().isNotEmpty) '"${userNote.trim()}"',
      '',
      '• Total check-ins: $totalCheckIns ($reportsCount reports, $vitalsCount readings)',
      '• Active days: $activeDays (best streak: $longestStreakDays day${longestStreakDays == 1 ? '' : 's'})',
      if (peakPeriodCount > 0) '• Peak ${isYearly ? 'month' : 'week'}: $peakPeriodLabel ($peakPeriodCount check-ins)',
      if (labsTotalWithRangeCount > 0)
        '• Lab values inside range: ${(inRangeFraction * 100).round()}% ($labsInRangeCount/$labsTotalWithRangeCount)',
      if (avgBpSys != null && avgBpDia != null) '• Average BP: ${avgBpSys!.round()}/${avgBpDia!.round()} mmHg',
      if (avgFastingSugar != null) '• Avg fasting sugar: ${avgFastingSugar!.round()} mg/dL',
      if (latestWeight != null)
        '• Weight: ${latestWeight!.toStringAsFixed(1)} kg${weightDelta == null || weightDelta!.abs() < 0.05 ? '' : ' (${weightDelta! > 0 ? '+' : ''}${weightDelta!.toStringAsFixed(1)} kg)'}',
      if (avgSpo2 != null) '• Avg oxygen (SpO2): ${avgSpo2!.round()}%',
      if (spotlights.isNotEmpty) ...[
        '',
        'Key shifts:',
        for (final s in spotlights.take(3))
          '• ${s.label}: ${s.latestText} ${s.unit}${s.deltaText.isEmpty ? '' : ' (${s.deltaText})'}',
      ],
      '',
      'Trends describe recorded data only. Not medical advice.',
    ];
    return lines.join('\n');
  }

  bool sameSlot(ReviewKind k, String? mId, int y, int? m) =>
      kind == k && memberId == mId && year == y && (k == ReviewKind.yearly || month == m);

  HealthReview copyWith({
    String? id,
    String? editionId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userNote,
    String? posterThemeId,
  }) =>
      HealthReview(
        id: id ?? this.id,
        editionId: editionId ?? this.editionId,
        kind: kind,
        memberId: memberId,
        memberName: memberName,
        memberInitial: memberInitial,
        memberColor: memberColor,
        year: year,
        month: month,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        personaTitle: personaTitle,
        personaSubtitle: personaSubtitle,
        totalCheckIns: totalCheckIns,
        reportsCount: reportsCount,
        labsConfirmedCount: labsConfirmedCount,
        labsInRangeCount: labsInRangeCount,
        labsTotalWithRangeCount: labsTotalWithRangeCount,
        vitalsCount: vitalsCount,
        bpReadingsCount: bpReadingsCount,
        sugarReadingsCount: sugarReadingsCount,
        weightReadingsCount: weightReadingsCount,
        spo2ReadingsCount: spo2ReadingsCount,
        cultFitCount: cultFitCount,
        activeDays: activeDays,
        longestStreakDays: longestStreakDays,
        peakPeriodLabel: peakPeriodLabel,
        peakPeriodCount: peakPeriodCount,
        prevPeriodCheckIns: prevPeriodCheckIns,
        avgBpSys: avgBpSys,
        avgBpDia: avgBpDia,
        avgFastingSugar: avgFastingSugar,
        latestWeight: latestWeight,
        weightDelta: weightDelta,
        avgSpo2: avgSpo2,
        rhythm: rhythm,
        seasons: seasons,
        multiYearArc: multiYearArc,
        familyContributions: familyContributions,
        activeDayKeys: activeDayKeys,
        spotlights: spotlights,
        highlights: highlights,
        favoriteLabs: favoriteLabs,
        userNote: userNote ?? this.userNote,
        posterThemeId: posterThemeId ?? this.posterThemeId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'editionId': editionId,
        'kind': kind.name,
        'memberId': memberId,
        'memberName': memberName,
        'memberInitial': memberInitial,
        'memberColor': memberColor,
        'year': year,
        'month': month,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'personaTitle': personaTitle,
        'personaSubtitle': personaSubtitle,
        'totalCheckIns': totalCheckIns,
        'reportsCount': reportsCount,
        'labsConfirmedCount': labsConfirmedCount,
        'labsInRangeCount': labsInRangeCount,
        'labsTotalWithRangeCount': labsTotalWithRangeCount,
        'vitalsCount': vitalsCount,
        'bpReadingsCount': bpReadingsCount,
        'sugarReadingsCount': sugarReadingsCount,
        'weightReadingsCount': weightReadingsCount,
        'spo2ReadingsCount': spo2ReadingsCount,
        'cultFitCount': cultFitCount,
        'activeDays': activeDays,
        'longestStreakDays': longestStreakDays,
        'peakPeriodLabel': peakPeriodLabel,
        'peakPeriodCount': peakPeriodCount,
        'prevPeriodCheckIns': prevPeriodCheckIns,
        'avgBpSys': avgBpSys,
        'avgBpDia': avgBpDia,
        'avgFastingSugar': avgFastingSugar,
        'latestWeight': latestWeight,
        'weightDelta': weightDelta,
        'avgSpo2': avgSpo2,
        'rhythm': rhythm.map((e) => e.toJson()).toList(),
        'seasons': seasons.map((e) => e.toJson()).toList(),
        'multiYearArc': multiYearArc.map((e) => e.toJson()).toList(),
        'familyContributions': familyContributions.map((e) => e.toJson()).toList(),
        'activeDayKeys': activeDayKeys,
        'spotlights': spotlights.map((e) => e.toJson()).toList(),
        'highlights': highlights.map((e) => e.toJson()).toList(),
        'favoriteLabs': favoriteLabs,
        'userNote': userNote,
        'posterThemeId': posterThemeId,
      };

  factory HealthReview.fromJson(Map<String, dynamic> j) => HealthReview(
        id: j['id'] as String,
        editionId: j['editionId'] as String?,
        kind: ReviewKind.values.byName(j['kind'] as String),
        memberId: j['memberId'] as String?,
        memberName: j['memberName'] as String? ?? 'Family',
        memberInitial: j['memberInitial'] as String? ?? 'F',
        memberColor: (j['memberColor'] as num?)?.toInt() ?? 0xFF0F766E,
        year: (j['year'] as num).toInt(),
        month: (j['month'] as num?)?.toInt(),
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        personaTitle: j['personaTitle'] as String? ?? 'Fresh Start',
        personaSubtitle: j['personaSubtitle'] as String? ?? '',
        totalCheckIns: (j['totalCheckIns'] as num?)?.toInt() ?? 0,
        reportsCount: (j['reportsCount'] as num?)?.toInt() ?? 0,
        labsConfirmedCount: (j['labsConfirmedCount'] as num?)?.toInt() ?? 0,
        labsInRangeCount: (j['labsInRangeCount'] as num?)?.toInt() ?? 0,
        labsTotalWithRangeCount: (j['labsTotalWithRangeCount'] as num?)?.toInt() ?? 0,
        vitalsCount: (j['vitalsCount'] as num?)?.toInt() ?? 0,
        bpReadingsCount: (j['bpReadingsCount'] as num?)?.toInt() ?? 0,
        sugarReadingsCount: (j['sugarReadingsCount'] as num?)?.toInt() ?? 0,
        weightReadingsCount: (j['weightReadingsCount'] as num?)?.toInt() ?? 0,
        spo2ReadingsCount: (j['spo2ReadingsCount'] as num?)?.toInt() ?? 0,
        cultFitCount: (j['cultFitCount'] as num?)?.toInt() ?? 0,
        activeDays: (j['activeDays'] as num?)?.toInt() ?? 0,
        longestStreakDays: (j['longestStreakDays'] as num?)?.toInt() ?? 0,
        peakPeriodLabel: j['peakPeriodLabel'] as String? ?? '—',
        peakPeriodCount: (j['peakPeriodCount'] as num?)?.toInt() ?? 0,
        prevPeriodCheckIns: (j['prevPeriodCheckIns'] as num?)?.toInt() ?? 0,
        avgBpSys: (j['avgBpSys'] as num?)?.toDouble(),
        avgBpDia: (j['avgBpDia'] as num?)?.toDouble(),
        avgFastingSugar: (j['avgFastingSugar'] as num?)?.toDouble(),
        latestWeight: (j['latestWeight'] as num?)?.toDouble(),
        weightDelta: (j['weightDelta'] as num?)?.toDouble(),
        avgSpo2: (j['avgSpo2'] as num?)?.toDouble(),
        rhythm: (j['rhythm'] as List? ?? [])
            .map((e) => ReviewSeriesPoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        seasons: (j['seasons'] as List? ?? [])
            .map((e) => ReviewSeasonSummary.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        multiYearArc: (j['multiYearArc'] as List? ?? [])
            .map((e) => ReviewYearPoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        familyContributions: (j['familyContributions'] as List? ?? [])
            .map((e) => ReviewMemberArc.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        activeDayKeys: List<String>.from(j['activeDayKeys'] ?? const []),
        spotlights: (j['spotlights'] as List? ?? [])
            .map((e) => ReviewMetricSpotlight.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        highlights: (j['highlights'] as List? ?? [])
            .map((e) => ReviewHighlight.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        favoriteLabs: List<String>.from(j['favoriteLabs'] ?? const []),
        userNote: j['userNote'] as String? ?? '',
        posterThemeId: j['posterThemeId'] as String?,
      );
}

List<(int, int?)> availableReviewPeriods(AppStore s, ReviewKind kind, {String? memberId, DateTime? now}) {
  final ref = now ?? DateTime.now();
  final visibleIds = s.visibleMembers.map((m) => m.id).toSet();
  bool match(String mid) => memberId == null ? visibleIds.contains(mid) : mid == memberId;

  if (kind == ReviewKind.yearly) {
    final years = <int>{ref.year};
    for (final d in s.docs) {
      if (match(d.memberId)) years.add(d.date.year);
    }
    for (final l in s.labs) {
      if (l.confirmed && match(l.memberId)) years.add(l.date.year);
    }
    for (final v in s.vitals) {
      if (match(v.memberId)) years.add(v.at.year);
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return [for (final y in sorted) (y, null)];
  }

  final months = <int>{ref.year * 100 + ref.month};
  final prev = DateTime(ref.year, ref.month - 1, 1);
  months.add(prev.year * 100 + prev.month);
  for (final d in s.docs) {
    if (match(d.memberId)) months.add(d.date.year * 100 + d.date.month);
  }
  for (final l in s.labs) {
    if (l.confirmed && match(l.memberId)) months.add(l.date.year * 100 + l.date.month);
  }
  for (final v in s.vitals) {
    if (match(v.memberId)) months.add(v.at.year * 100 + v.at.month);
  }
  final sorted = months.toList()..sort((a, b) => b.compareTo(a));
  return [for (final ym in sorted) (ym ~/ 100, ym % 100)];
}

int _longestStreak(Iterable<DateTime> dates) {
  final unique = {
    for (final d in dates) DateTime.utc(d.year, d.month, d.day),
  }.toList()
    ..sort();
  if (unique.isEmpty) return 0;
  var best = 1;
  var run = 1;
  for (var i = 1; i < unique.length; i++) {
    final diff = unique[i].difference(unique[i - 1]).inDays;
    if (diff == 1) {
      run++;
      if (run > best) best = run;
    } else if (diff > 1) {
      run = 1;
    }
  }
  return best;
}

String _toneOfLevel(Level level) => switch (level) {
      Level.normal => 'ok',
      Level.borderline => 'warn',
      Level.high || Level.low => 'warn', // Calm directional tone on celebratory recap
      Level.none => 'info',
    };

String _calmStatusLabel(Level level, double? diff, TestDef t) {
  if (level == Level.normal) return 'Inside reference range';
  if (diff != null && diff.abs() >= (t.decimals == 0 ? 1 : 0.05)) {
    return diff < 0 ? 'Moving lower' : 'Moving higher';
  }
  return 'Worth checking next visit';
}

/// Computes a rich editorial Monthly or Yearly Health Review snapshot from local data.
HealthReview buildHealthReview(
  AppStore s, {
  required ReviewKind kind,
  String? memberId,
  required int year,
  int? month,
  String? editionId,
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();
  final resolvedMonth = kind == ReviewKind.monthly ? (month ?? refNow.month).clamp(1, 12) : null;
  final start = kind == ReviewKind.yearly ? DateTime(year, 1, 1) : DateTime(year, resolvedMonth!, 1);
  final end = kind == ReviewKind.yearly ? DateTime(year + 1, 1, 1) : DateTime(year, resolvedMonth! + 1, 1);

  final prevStart = kind == ReviewKind.yearly
      ? DateTime(year - 1, 1, 1)
      : DateTime(year, resolvedMonth! - 1, 1);
  final prevEnd = start;

  bool inPeriod(DateTime d) => !d.isBefore(start) && d.isBefore(end);
  bool inPrev(DateTime d) => !d.isBefore(prevStart) && d.isBefore(prevEnd);

  final member = memberId == null ? null : s.member(memberId);
  final visibleIds = s.visibleMembers.map((m) => m.id).toSet();
  bool matchMember(String mid) => member == null ? visibleIds.contains(mid) : mid == member.id;

  final docs = s.docs.where((d) => matchMember(d.memberId) && inPeriod(d.date)).toList();
  final labs = s.labs.where((l) => l.confirmed && matchMember(l.memberId) && inPeriod(l.date)).toList();
  final vitals = s.vitals.where((v) => matchMember(v.memberId) && inPeriod(v.at)).toList();

  final prevCheckIns = s.docs.where((d) => matchMember(d.memberId) && inPrev(d.date)).length +
      s.vitals.where((v) => matchMember(v.memberId) && inPrev(v.at)).length;

  final bp = vitals.where((v) => v.type == VitalType.bp).toList();
  final sugar = vitals.where((v) => v.type == VitalType.sugar).toList();
  final fastingSugar = sugar.where((v) => !v.afterMeal).toList();
  final weight = vitals.where((v) => v.type == VitalType.weight).toList()..sort((a, b) => a.at.compareTo(b.at));
  final spo2 = vitals.where((v) => v.type == VitalType.spo2).toList();
  final cultFit = vitals.where((v) => v.cultFit != null && v.cultFit!.isNotEmpty).toList();

  final totalCheckIns = docs.length + vitals.length;

  final allDates = <DateTime>[
    for (final d in docs) d.date,
    for (final v in vitals) v.at,
    for (final l in labs) l.date,
  ];
  final activeDayKeys = ({for (final d in allDates) dayKey(d)}.toList()..sort());
  final activeDays = activeDayKeys.length;
  final streak = _longestStreak(allDates);

  // Rhythm buckets with reports + vitals split for interactive scrubbing
  final rhythm = <ReviewSeriesPoint>[];
  var peakLabel = '—';
  var peakCount = 0;

  if (kind == ReviewKind.yearly) {
    final docCounts = List<int>.filled(12, 0);
    final vitalCounts = List<int>.filled(12, 0);
    for (final d in docs) {
      docCounts[d.date.month - 1]++;
    }
    for (final v in vitals) {
      vitalCounts[v.at.month - 1]++;
    }
    for (var i = 0; i < 12; i++) {
      final total = docCounts[i] + vitalCounts[i];
      rhythm.add(ReviewSeriesPoint(
        label: _shortMonths[i],
        count: total,
        detail: _fullMonths[i],
        reports: docCounts[i],
        vitals: vitalCounts[i],
      ));
      if (total > peakCount) {
        peakCount = total;
        peakLabel = _fullMonths[i];
      }
    }
  } else {
    final daysInMonth = DateTime(year, resolvedMonth! + 1, 0).day;
    final weekCount = (daysInMonth / 7).ceil();
    final docCounts = List<int>.filled(weekCount, 0);
    final vitalCounts = List<int>.filled(weekCount, 0);
    for (final d in docs) {
      docCounts[((d.date.day - 1) ~/ 7).clamp(0, weekCount - 1)]++;
    }
    for (final v in vitals) {
      vitalCounts[((v.at.day - 1) ~/ 7).clamp(0, weekCount - 1)]++;
    }
    for (var i = 0; i < weekCount; i++) {
      final firstDay = i * 7 + 1;
      final lastDay = min(daysInMonth, (i + 1) * 7);
      final total = docCounts[i] + vitalCounts[i];
      rhythm.add(ReviewSeriesPoint(
        label: 'W${i + 1}',
        count: total,
        detail: 'Days $firstDay–$lastDay',
        reports: docCounts[i],
        vitals: vitalCounts[i],
      ));
      if (total > peakCount) {
        peakCount = total;
        peakLabel = 'Week ${i + 1}';
      }
    }
  }

  // Quarterly / Seasonal breakdown (for yearly reviews)
  final seasons = <ReviewSeasonSummary>[];
  if (kind == ReviewKind.yearly && rhythm.length == 12) {
    const defs = [
      ('q1', 'Early Year', 'Jan–Mar', [0, 1, 2]),
      ('q2', 'Mid-Year Rise', 'Apr–Jun', [3, 4, 5]),
      ('q3', 'Steady Season', 'Jul–Sep', [6, 7, 8]),
      ('q4', 'Year-End Arc', 'Oct–Dec', [9, 10, 11]),
    ];
    for (final (sid, label, span, idx) in defs) {
      var cnt = 0, rep = 0, vit = 0;
      for (final i in idx) {
        cnt += rhythm[i].count;
        rep += rhythm[i].reports;
        vit += rhythm[i].vitals;
      }
      seasons.add(ReviewSeasonSummary(id: sid, label: label, span: span, count: cnt, reports: rep, vitals: vit));
    }
  }

  // Multi-Year Elevation Arc (every year with history up to current review year)
  final allYearSet = <int>{};
  for (final d in s.docs) {
    if (matchMember(d.memberId) && d.date.year <= year) allYearSet.add(d.date.year);
  }
  for (final v in s.vitals) {
    if (matchMember(v.memberId) && v.at.year <= year) allYearSet.add(v.at.year);
  }
  final sortedYears = allYearSet.toList()..sort();
  // Prefer HbA1c if tracked across years, otherwise LDL, else null.
  String anchorKey = '';
  for (final k in const ['hba1c', 'ldl', 'fbs', 'tsh']) {
    final yrs = {
      for (final l in s.labs)
        if (l.confirmed && l.testKey == k && matchMember(l.memberId) && l.date.year <= year) l.date.year,
    };
    if (yrs.length >= 2) {
      anchorKey = k;
      break;
    }
  }
  final anchorDef = anchorKey.isEmpty ? null : testByKey(anchorKey);
  final multiYearArc = <ReviewYearPoint>[];
  for (final y in sortedYears) {
    final yDocs = s.docs.where((d) => matchMember(d.memberId) && d.date.year == y).length;
    final yVitals = s.vitals.where((v) => matchMember(v.memberId) && v.at.year == y).length;
    double? metricVal;
    if (anchorDef != null) {
      final matches = s.labs
          .where((l) => l.confirmed && l.testKey == anchorKey && matchMember(l.memberId) && l.date.year == y)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      if (matches.isNotEmpty) metricVal = matches.last.value;
    }
    multiYearArc.add(ReviewYearPoint(
      year: y,
      checkIns: yDocs + yVitals,
      reports: yDocs,
      keyMetricLabel: anchorDef?.name ?? '',
      keyMetricValue: metricVal,
      keyMetricUnit: anchorDef?.unit ?? '',
    ));
  }

  // Family Constellation (non-competitive household care snapshot)
  final familyContributions = <ReviewMemberArc>[];
  if (member == null && s.visibleMembers.length >= 2) {
    for (final m in s.visibleMembers) {
      final mDocs = docs.where((d) => d.memberId == m.id).toList();
      final mVitals = vitals.where((v) => v.memberId == m.id).toList();
      final mDays = {
        for (final d in mDocs) dayKey(d.date),
        for (final v in mVitals) dayKey(v.at),
      }.length;
      familyContributions.add(ReviewMemberArc(
        memberId: m.id,
        name: m.name,
        initial: m.initial,
        colorValue: m.color.toARGB32(),
        checkIns: mDocs.length + mVitals.length,
        activeDays: mDays,
        reports: mDocs.length,
      ));
    }
  }

  // Lab reference balance
  var labsInRange = 0;
  var labsWithRange = 0;
  for (final l in labs) {
    final t = testByKey(l.testKey);
    final m = s.member(l.memberId);
    if (t == null || m == null) continue;
    final lv = t.levelOf(l.value, m.sex);
    if (lv == Level.none) continue;
    labsWithRange++;
    if (lv == Level.normal) labsInRange++;
  }

  // Favorite diagnostic labs
  final labCounts = <String, int>{};
  for (final d in docs) {
    final name = d.lab.trim();
    if (name.isEmpty || name.toLowerCase().contains('prescription')) continue;
    labCounts[name] = (labCounts[name] ?? 0) + 1;
  }
  final sortedLabs = labCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final favoriteLabs = sortedLabs.take(3).map((e) => e.key).toList();

  double? avgOf(Iterable<double> xs) {
    final list = xs.toList();
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a + b) / list.length;
  }

  final avgBpSys = avgOf(bp.map((v) => v.a));
  final avgBpDia = avgOf(bp.map((v) => v.b));
  final avgFastingSugar = avgOf(fastingSugar.map((v) => v.a));
  final avgSpo2 = avgOf(spo2.map((v) => v.a));
  final latestWeight = weight.isEmpty ? null : weight.last.a;
  final weightDelta = weight.length >= 2 ? weight.last.a - weight.first.a : null;

  // Spotlights
  const priority = ['hba1c', 'fbs', 'ppbs', 'ldl', 'hdl', 'tsh', 'vitd', 'b12', 'hb', 'creat'];
  final byTest = <String, List<LabResult>>{};
  for (final l in labs) {
    byTest.putIfAbsent(l.testKey, () => []).add(l);
  }
  final spotlightKeys = byTest.keys.toList()
    ..sort((a, b) {
      final pa = priority.indexOf(a);
      final pb = priority.indexOf(b);
      if (pa >= 0 && pb >= 0) return pa.compareTo(pb);
      if (pa >= 0) return -1;
      if (pb >= 0) return 1;
      return (byTest[b]!.length).compareTo(byTest[a]!.length);
    });

  final spotlights = <ReviewMetricSpotlight>[];
  String? bestShiftLine;
  for (final key in spotlightKeys) {
    if (spotlights.length >= 4) break;
    final t = testByKey(key);
    if (t == null) continue;
    final rows = byTest[key]!..sort((a, b) => a.date.compareTo(b.date));
    final latest = rows.last;
    final m = s.member(latest.memberId);
    final sex = m?.sex ?? Sex.male;
    final lv = t.levelOf(latest.value, sex);

    final fullSeries = s.resultsOf(latest.memberId, key).where((r) => r.date.isBefore(end)).toList();
    final priorRows = fullSeries.where((r) => r.date.isBefore(start)).toList();
    final prev = rows.length >= 2 ? rows.first : (priorRows.isEmpty ? null : priorRows.last);
    final sparkRows = fullSeries.length > 10 ? fullSeries.sublist(fullSeries.length - 10) : fullSeries;

    var deltaText = '';
    var prevText = '';
    double? diff;
    String fmt(double v) => v.toStringAsFixed(t.decimals);
    if (prev != null) {
      prevText = fmt(prev.value);
      diff = latest.value - prev.value;
      if (diff.abs() >= (t.decimals == 0 ? 1 : 0.05)) {
        final sign = diff > 0 ? '+' : '';
        deltaText = '$sign${fmt(diff)} ${t.unit}';
        bestShiftLine ??= '${t.name}: $prevText to ${fmt(latest.value)} ${t.unit}';
      } else {
        deltaText = 'Steady';
      }
    }

    spotlights.add(ReviewMetricSpotlight(
      key: key,
      label: t.name,
      latestText: fmt(latest.value),
      unit: t.unit,
      statusWord: _calmStatusLabel(lv, diff, t),
      tone: _toneOfLevel(lv),
      previousText: prevText,
      deltaText: deltaText,
      values: [for (final r in sparkRows) r.value],
    ));
  }

  // Highlights
  final highlights = <ReviewHighlight>[];
  if (peakCount > 0) {
    highlights.add(ReviewHighlight(
      title: kind == ReviewKind.yearly ? 'Most active month' : 'Most active week',
      valueText: peakLabel,
      detail: '$peakCount check-in${peakCount == 1 ? '' : 's'} logged',
      iconKey: 'bolt',
      tone: 'accent',
    ));
  }
  if (streak >= 2) {
    highlights.add(ReviewHighlight(
      title: 'Longest streak',
      valueText: '$streak days',
      detail: 'Quiet consistency, one day at a time',
      iconKey: 'flame',
      tone: 'warn',
    ));
  }
  if (labsWithRange > 0) {
    final pct = ((labsInRange / labsWithRange) * 100).round();
    highlights.add(ReviewHighlight(
      title: 'In-range balance',
      valueText: '$pct%',
      detail: '$labsInRange of $labsWithRange confirmed values inside reference range',
      iconKey: 'check',
      tone: pct >= 70 ? 'ok' : 'info',
    ));
  }
  if (bestShiftLine != null) {
    highlights.add(ReviewHighlight(
      title: 'Notable shift',
      valueText: bestShiftLine.split(': ').last,
      detail: bestShiftLine.split(': ').first,
      iconKey: 'trend',
      tone: 'info',
    ));
  }
  if (favoriteLabs.isNotEmpty) {
    highlights.add(ReviewHighlight(
      title: 'Most visited lab',
      valueText: favoriteLabs.first,
      detail: '${labCounts[favoriteLabs.first]} report${labCounts[favoriteLabs.first] == 1 ? '' : 's'} archived',
      iconKey: 'lab',
      tone: 'info',
    ));
  }
  if (cultFit.isNotEmpty) {
    highlights.add(ReviewHighlight(
      title: 'Body scans',
      valueText: '${cultFit.length} scan${cultFit.length == 1 ? '' : 's'}',
      detail: 'Cult Smart Scale measurements tracked',
      iconKey: 'scale',
      tone: 'accent',
    ));
  }

  // Human, warm archetype headline
  final inRangeFrac = labsWithRange == 0 ? 0.0 : labsInRange / labsWithRange;
  String personaTitle;
  String personaSubtitle;
  if (totalCheckIns == 0 && labs.isEmpty) {
    personaTitle = 'Open Chapter';
    personaSubtitle = 'Add your first report or reading whenever you are ready.';
  } else if (streak >= 21 || activeDays >= (kind == ReviewKind.yearly ? 90 : 20)) {
    personaTitle = 'Quietly Relentless';
    personaSubtitle = 'Showing up on ordinary days turned data into real clarity.';
  } else if (labsWithRange >= 4 && inRangeFrac >= 0.75) {
    personaTitle = 'Steady Compass';
    personaSubtitle = 'Most recorded lab markers stayed right inside reference range.';
  } else if (docs.length >= (kind == ReviewKind.yearly ? 4 : 2)) {
    personaTitle = 'Care Archivist';
    personaSubtitle = 'Every saved report preserves another clear chapter for your family.';
  } else if (vitals.length >= (kind == ReviewKind.yearly ? 20 : 6)) {
    personaTitle = 'Daily Rhythm';
    personaSubtitle = 'Regular home check-ins gave you context between clinic visits.';
  } else {
    personaTitle = 'Building Momentum';
    personaSubtitle = 'Small check-ins quietly compound into lasting awareness.';
  }

  final name = member?.name ?? 'Family';
  final initial = member?.initial ?? 'F';
  final colorValue = (member?.color ?? const Color(0xFF0F766E)).toARGB32();
  final existing = s.findSavedReview(kind, memberId: member?.id, year: year, month: resolvedMonth);

  return HealthReview(
    id: existing?.id ?? s.newId('rev'),
    editionId: editionId ?? existing?.editionId,
    kind: kind,
    memberId: member?.id,
    memberName: name,
    memberInitial: initial,
    memberColor: colorValue,
    year: year,
    month: resolvedMonth,
    createdAt: existing?.createdAt ?? refNow,
    updatedAt: refNow,
    personaTitle: personaTitle,
    personaSubtitle: personaSubtitle,
    totalCheckIns: totalCheckIns,
    reportsCount: docs.length,
    labsConfirmedCount: labs.length,
    labsInRangeCount: labsInRange,
    labsTotalWithRangeCount: labsWithRange,
    vitalsCount: vitals.length,
    bpReadingsCount: bp.length,
    sugarReadingsCount: sugar.length,
    weightReadingsCount: weight.length,
    spo2ReadingsCount: spo2.length,
    cultFitCount: cultFit.length,
    activeDays: activeDays,
    longestStreakDays: streak,
    peakPeriodLabel: peakLabel,
    peakPeriodCount: peakCount,
    prevPeriodCheckIns: prevCheckIns,
    avgBpSys: avgBpSys,
    avgBpDia: avgBpDia,
    avgFastingSugar: avgFastingSugar,
    latestWeight: latestWeight,
    weightDelta: weightDelta,
    avgSpo2: avgSpo2,
    rhythm: rhythm,
    seasons: seasons,
    multiYearArc: multiYearArc,
    familyContributions: familyContributions,
    activeDayKeys: activeDayKeys,
    spotlights: spotlights,
    highlights: highlights.take(5).toList(),
    favoriteLabs: favoriteLabs,
    userNote: existing?.userNote ?? '',
    posterThemeId: existing?.posterThemeId,
  );
}
