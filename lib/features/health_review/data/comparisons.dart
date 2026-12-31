part of 'health_review.dart';

String _date(DateTime d) => '${d.day} ${_shortMonths[d.month - 1]} ${d.year}';

String? reviewProfile(AppStore s, [String? selected]) {
  final ids = s.visibleMembers.map((m) => m.id).toSet();
  for (final id in [selected, s.selectedId, s.prefs.deviceUserId]) {
    if (id != null && ids.contains(id)) return id;
  }
  return ids.length == 1 ? ids.single : null;
}

String _count(int n, String noun) => '$n $noun${n == 1 ? "" : "s"}';

extension ReviewAccess on HealthReview {
  HealthReview? accessible(AppStore s) {
    final ids = s.visibleMembers.map((m) => m.id).toSet();
    if (ids.isEmpty || memberId != null && !ids.contains(memberId)) return null;
    final allowed = familyContributions.where((a) => ids.contains(a.memberId)).toList();
    // Old snapshots can contain pooled readings. Never replay those values.
    if (schema < 3 || memberId == null && allowed.length != familyContributions.length) {
      return buildHealthReview(
        s,
        kind: kind,
        year: year,
        month: month,
        memberId: memberId,
        editionId: editionId,
      ).copyWith(userNote: userNote, posterThemeId: posterThemeId);
    }
    return allowed.length == familyContributions.length ? this : copyWith(household: allowed);
  }

  String get householdSummary {
    int sum(int Function(ReviewMemberArc) f) => familyContributions.fold(0, (n, a) => n + f(a));
    final days = familyContributions.expand((a) => a.days).toSet().length;
    final prior = familyContributions.expand((a) => a.priorDays).toSet().length;
    return 'Household · ${_count(sum((a) => a.checkIns), "check-in")}, ${_count(days, "active day")}, ${_count(sum((a) => a.reports), "report")}\nPrevious ${isYearly ? "year" : "month"} · ${_count(sum((a) => a.priorCheckIns), "check-in")}, ${_count(prior, "active day")}, ${_count(sum((a) => a.priorReports), "report")}';
  }
}

extension MemberSummary on ReviewMemberArc {
  String get summary => '$name · ${_count(checkIns, "check-in")} across ${_count(activeDays, "day")}${change.isEmpty ? "" : "\n$change"}';
}

extension MetricSummary on ReviewMetricSpotlight {
  String get summary =>
      '$label · ${previousText.isEmpty ? "" : "$previousText → "}$latestText $unit${deltaText.isEmpty ? "" : " ($deltaText)"} · $dates';
}

List<ReviewMemberArc> _household(
  AppStore s,
  String? memberId,
  List<ReviewMetricSpotlight> personal,
  ReviewKind kind,
  DateTime start,
  DateTime end,
  DateTime prevStart,
) {
  final arcs = <ReviewMemberArc>[];
  if (s.visibleMembers.length < 2) return arcs;
  for (final m in s.visibleMembers) {
    final current = <String>{}, prior = <String>{};
    var checks = 0, previous = 0, reports = 0, previousReports = 0;
    void record(DateTime date, {bool report = false, bool lab = false}) {
      if (!date.isBefore(end) || date.isBefore(prevStart)) return;
      if (!date.isBefore(start)) {
        current.add(dayKey(date));
        if (!lab) checks++;
        if (report) reports++;
      } else {
        prior.add(dayKey(date));
        if (!lab) previous++;
        if (report) previousReports++;
      }
    }

    for (final d in s.docs.where((d) => d.memberId == m.id)) {
      record(d.date, report: true);
    }
    for (final v in s.vitals.where((v) => v.memberId == m.id)) {
      record(v.at);
    }
    for (final l in s.labs.where((l) => l.memberId == m.id && l.confirmed)) {
      record(l.date, lab: true);
    }
    final metrics = m.id == memberId ? personal : _metrics(s, m.id, kind, start, end);
    final changes = metrics.where((x) => x.previousText.isNotEmpty);
    arcs.add(
      ReviewMemberArc(
        memberId: m.id,
        name: m.name,
        initial: m.initial,
        colorValue: m.color.toARGB32(),
        days: current.toList(),
        priorDays: prior.toList(),
        checkIns: checks,
        priorCheckIns: previous,
        reports: reports,
        priorReports: previousReports,
        activeDays: current.length,
        shortChange: changes.isEmpty
            ? ''
            : '${changes.first.label} ${changes.first.previousText} → ${changes.first.latestText} ${changes.first.unit}',
        change: changes.isEmpty ? '' : changes.first.summary,
      ),
    );
  }
  return arcs;
}

typedef _Reading = ({DateTime date, double a, double? b});
List<ReviewMetricSpotlight> _metrics(AppStore s, String id, ReviewKind kind, DateTime start, DateTime end) {
  final yearly = kind == ReviewKind.yearly;
  DateTime offset(int i) => yearly ? DateTime(start.year + i) : DateTime(start.year, start.month + i);
  final starts = [for (var i = yearly ? -4 : -5; i <= 0; i++) offset(i)];
  final result = <ReviewMetricSpotlight>[];
  void add(
    String key,
    String label,
    String unit,
    List<_Reading> rows, {
    bool average = false,
    bool lab = false,
    bool compatible = true,
    int decimals = 1,
  }) {
    if (rows.isEmpty) return;
    rows.sort((a, b) => a.date.compareTo(b.date));
    final buckets = [for (final _ in starts) <_Reading>[]];
    for (final row in rows) {
      final index = starts.lastIndexWhere((d) => !row.date.isBefore(d));
      if (index >= 0) buckets[index].add(row);
    }
    final stale = buckets.last.isEmpty;
    if (stale && !lab) return;
    _Reading aggregate(List<_Reading> group) {
      if (!average) return group.last;
      double mean(double Function(_Reading) f) => group.fold<double>(0, (n, r) => n + f(r)) / group.length;
      return (date: group.last.date, a: mean((r) => r.a), b: group.last.b == null ? null : mean((r) => r.b!));
    }

    final latest = stale ? rows.last : aggregate(buckets.last);
    final previous = stale
        ? null
        : lab
        ? (compatible && rows.length > 1 ? rows[rows.length - 2] : null)
        : buckets[buckets.length - 2].isEmpty
        ? null
        : aggregate(buckets[buckets.length - 2]);
    String fmt(double n) => n.toStringAsFixed(decimals);
    String value(_Reading r) => r.b == null ? fmt(r.a) : '${fmt(r.a)}/${fmt(r.b!)}';
    String signed(double n) {
      final v = double.parse(fmt(n));
      return v == 0 ? '0' : '${v > 0 ? "+" : "−"}${fmt(v.abs())}';
    }

    var delta = '';
    if (previous != null) {
      delta = signed(latest.a - previous.a);
      if (latest.b != null) delta += '/${signed(latest.b! - previous.b!)}';
      delta += ' ${key == "hba1c" && unit == "%" ? "percentage points" : unit}';
    }
    String stamp(_Reading r, int index) => average
        ? '${yearly ? starts[index].year : "${_shortMonths[starts[index].month - 1]} ${starts[index].year}"} · ${_count(buckets[index].length, "reading")}'
        : _date(r.date);
    final dates = [
      if (stale) 'Last tested',
      if (previous != null) stamp(previous, starts.length - 2),
      stamp(latest, starts.length - 1),
    ].join(stale ? ' ' : ' → ');
    final series = [for (final group in buckets) group.isEmpty ? null : aggregate(group)];
    result.add(
      ReviewMetricSpotlight(
        key: key,
        label: label,
        unit: unit,
        latestText: value(latest),
        previousText: previous == null ? '' : value(previous),
        deltaText: delta,
        dates: dates,
        statusWord: stale
            ? 'Last tested'
            : average
            ? 'Average'
            : 'Latest',
        tone: 'info',
        history: [for (final point in series) point == null ? '—' : value(point)],
        points: [for (final point in series) point?.a],
        secondary: latest.b == null ? const [] : [for (final point in series) point?.b],
        values: [
          for (final point in series)
            if (point != null) point.a,
        ],
      ),
    );
  }

  final vitals = s.vitals.where((v) => v.memberId == id && v.at.isBefore(end) && !v.at.isBefore(starts.first));
  List<_Reading> readings(VitalType type, {bool after = false}) => [
    for (final v in vitals)
      if (v.type == type && (type != VitalType.sugar || v.afterMeal == after)) (date: v.at, a: v.a, b: type == VitalType.bp ? v.b : null),
  ];
  add('weight', 'Weight', 'kg', readings(VitalType.weight));
  add('bp', 'Average blood pressure', 'mmHg', readings(VitalType.bp), average: true);
  add('fasting', 'Average fasting glucose', 'mg/dL', readings(VitalType.sugar), average: true);
  add('postMeal', 'Average post-meal glucose', 'mg/dL', readings(VitalType.sugar, after: true), average: true);
  add('spo2', 'Average oxygen', '%', readings(VitalType.spo2), average: true);
  final labs = <String, List<LabResult>>{};
  for (final l in s.labs) {
    if (l.memberId == id && l.confirmed && l.date.isBefore(end)) (labs[l.testKey] ??= []).add(l);
  }
  for (final entry in labs.entries) {
    final t = testByKey(entry.key);
    final group = entry.value..sort((a, b) => a.date.compareTo(b.date));
    final unit = group.last.unit.trim();
    add(
      entry.key,
      t?.name ?? entry.key,
      unit,
      [
        for (final l in group)
          if (l.unit.trim() == unit) (date: l.date, a: l.value, b: null),
      ],
      lab: true,
      compatible: unit.isNotEmpty && group.length >= 2 && group[group.length - 2].unit.trim() == unit,
      decimals: t?.unit == unit ? t!.decimals : 2,
    );
  }
  int rank(ReviewMetricSpotlight m) =>
      (m.statusWord == 'Last tested' ? 10 : 0) +
      switch (m.key) {
        'weight' => 0,
        'hba1c' => 1,
        'bp' => 2,
        _ => 3,
      };
  result.sort((a, b) => rank(a) == rank(b) ? a.label.compareTo(b.label) : rank(a).compareTo(rank(b)));
  return result;
}
