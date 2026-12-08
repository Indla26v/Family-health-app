import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/features.dart';
import '../../core/theme.dart';
import '../../data/card_order.dart';
import '../../data/catalog.dart';
import '../../data/health_reading.dart';
import '../../data/models.dart';
import '../../data/reading_metric.dart';
import '../../data/store.dart';
import '../widgets/common.dart';
import '../widgets/health_filters.dart';
import '../widgets/motion.dart';
import '../widgets/pill_menu.dart';
import '../widgets/trend_card.dart';
import 'arrange_cards.dart';
import 'diabetes_detail.dart';
import 'cult_fit.dart';
import 'reading_history.dart';
import 'test_trend.dart';
import 'today.dart';
import 'upload.dart';

/// Health overview for one member: condition cards, every test as a graph tile, check-ups.
/// The display period: from [from] (inclusive) up to [to] (exclusive); null ends are open.
class Span {
  const Span([this.from, this.to]);
  final DateTime? from, to;
  bool get isAll => from == null && to == null;
  bool has(DateTime d) => (from == null || !d.isBefore(from!)) && (to == null || d.isBefore(to!));

  /// 'all', '1y' (the last 12 months) or a calendar year such as '2021'.
  static Span of(String key) {
    final now = DateTime.now();
    final y = int.tryParse(key);
    if (y != null) return Span(DateTime(y), DateTime(y + 1));
    if (key == '1y') return Span(DateTime(now.year - 1, now.month, now.day));
    return const Span();
  }
}

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});
  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen>
    with SingleTickerProviderStateMixin {
  final search = TextEditingController();
  final _bloodScroll = ScrollController(keepScrollOffset: false);
  final _cultScroll = ScrollController(keepScrollOffset: false);
  ScrollController get resultsScroll => cult ? _cultScroll : _bloodScroll;
  String get query => search.text.trim().toLowerCase();
  String period = 'all';
  HealthDateRange? customRange;
  bool cult = false;
  late final _filterMotion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
    value: 1,
  );
  late final _filterOpacity = _filterMotion.drive(
    Tween<double>(begin: .65, end: 1).chain(CurveTween(curve: kEaseOut)),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) _filterMotion.value = 1;
  }

  @override
  void dispose() {
    search.dispose();
    _bloodScroll.dispose();
    _cultScroll.dispose();
    _filterMotion.dispose();
    super.dispose();
  }

  void _showTopResults() {
    if (resultsScroll.hasClients) resultsScroll.jumpTo(0);
  }

  Future<void> _selectPeriod(String value, List<int> years) async {
    FocusScope.of(context).unfocus();
    if (value != 'custom') {
      if (value == period) return;
      _showTopResults();
      setState(() => period = value);
      if (!reduceMotion(context)) _filterMotion.forward(from: 0);
      return;
    }
    final today = DateUtils.dateOnly(DateTime.now());
    final initial =
        customRange ??
        HealthDateRange(
          DateTime(today.year, today.month, today.day - 30),
          today,
        );
    final range = await pickHealthDateRange(
      context,
      initial: initial,
      firstDate: DateTime(
        min(1900, min(initial.start.year, years.lastOrNull ?? 1900)),
      ),
      lastDate: DateTime(
        max(today.year, max(initial.end.year, years.firstOrNull ?? today.year)),
        12,
        31,
      ),
    );
    if (!mounted || range == null) return;
    _showTopResults();
    setState(() {
      customRange = range;
      period = 'custom';
    });
    if (!reduceMotion(context)) _filterMotion.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = watchStore(context);
    final people = s.visibleMembers;
    // The person picked in the header, else whoever uses this phone.
    final m = people.firstWhere(
      (x) => x.id == s.selectedId,
      orElse: () => people.firstWhere(
        (x) => x.id == s.currentUser.id,
        orElse: () => people.first,
      ),
    );
    final labs = s.labs
        .where((row) => row.memberId == m.id && row.confirmed)
        .toList();
    final vitals = s.vitals.where((row) => row.memberId == m.id).toList();
    // Share the period across both tabs, including years with only one kind of data.
    final years = ({
      for (final row in labs) row.date.year,
      for (final row in vitals) row.at.year,
    }.toList()..sort((a, b) => b - a));
    final key =
        period == 'custom' ||
            period == '1y' ||
            years.contains(int.tryParse(period))
        ? period
        : 'all';
    final range = key == 'custom' ? customRange : null;
    final from = range == null
        ? Span.of(key)
        : Span(range.startAt, range.endBefore);
    final labSpan = range == null ? from : Span(range.start, range.dayAfterEnd);

    return Column(
      children: [
        ScreenHeader(
          title: tr('Health'),
          big: true,
          trailing: headerActions(
            MemberPicker(
              members: people,
              selectedId: m.id,
              onSelect: s.selectMember,
            ),
          ),
        ),
        HealthDataTabs(
          cult: cult,
          onChanged: (value) {
            if (value == cult) return;
            FocusScope.of(context).unfocus();
            _filterMotion.value = 1;
            setState(() => cult = value);
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kSide, 4, kSide, 0),
          child: LayoutBuilder(
            builder: (context, box) {
              return Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: search,
                      onChanged: (_) {
                        _showTopResults();
                        setState(() {});
                      },
                      textInputAction: TextInputAction.search,
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      decoration: InputDecoration(
                        hintText: 'Search',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: context.c.textSecondary,
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 38,
                        ),
                        suffixIcon: search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  search.clear();
                                  _showTopResults();
                                  setState(() {});
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: min(200, box.maxWidth * .48),
                    ),
                    child: PillMenu<String>(
                      label: 'Time period',
                      icon: Icons.calendar_today_outlined,
                      options: [
                        ('all', 'All time'),
                        ('1y', '12 months'),
                        for (final year in years) ('$year', '$year'),
                        ('custom', 'Custom range'),
                      ],
                      value: key,
                      onSelected: (value) => _selectPeriod(value, years),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (range != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(kSide, 6, kSide, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${_rangeBoundary(range.start, range.startTime)} – ${_rangeBoundary(range.end, range.endTime)}',
                style: TextStyle(fontSize: 13, color: context.c.textSecondary),
              ),
            ),
          ),
        Expanded(
          child: FadeTransition(
            opacity: _filterOpacity,
            child: AnimatedSwitcher(
              key: ValueKey(m.id),
              duration: reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              switchInCurve: kEaseOut,
              transitionBuilder: _fadeAndLift,
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [
                  for (final child in previous)
                    ExcludeFocus(
                      child: ExcludeSemantics(
                        child: IgnorePointer(child: child),
                      ),
                    ),
                  ?current,
                ],
              ),
              child: KeyedSubtree(
                key: ValueKey(cult),
                child: cult
                    ? CultFitPanel(
                        member: m,
                        query: query,
                        scrollController: resultsScroll,
                        allRows: s
                            .readingsFor(m.id, ReadingMetric.weight)
                            .where((row) => row.cultFit != null)
                            .toList(),
                        includesDate: from.has,
                      )
                    : _bloodData(
                        context,
                        s,
                        m,
                        labs,
                        vitals.isNotEmpty,
                        from,
                        labSpan,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _fadeAndLift(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, (1 - animation.value) * 6),
            child: child,
          ),
          child: child,
        ),
      );

  String _rangeBoundary(DateTime date, TimeOfDay? time) =>
      time == null ? fmtDate(date) : '${fmtDate(date)} ${time.format(context)}';

  Widget _bloodData(
    BuildContext context,
    AppStore s,
    Member m,
    List<LabResult> labs,
    bool hasVitals,
    Span from,
    Span labSpan,
  ) {
    final searching = query.isNotEmpty;
    final testsInPeriod = {
      for (final row in labs)
        if (labSpan.has(row.date)) row.testKey,
    };
    final labKeys = {for (final row in labs) row.testKey};
    final allConditions = m.conditions
        .where((id) => id != 'bp')
        .map(conditionById)
        .toList();
    final conds = byUserOrder(
      allConditions.where(
        (condition) =>
            matchesHealthSearch(query, [condition.en, condition.te]) ||
            (condition.id != 'diabetes' && _matchesTest(condition.keyTest)),
      ),
      (c) => 'cond:${c.id}',
      (c) => c.en,
      s.prefs.healthOrder,
    );
    final skip = {
      for (final cd in conds)
        if (cd.id != 'diabetes' &&
            cd.keyTest != null &&
            labKeys.contains(cd.keyTest))
          cd.keyTest!,
    };
    final tests = byUserOrder(
      labKeys
          .difference(skip)
          .where(_matchesTest)
          .map(testByKey)
          .whereType<TestDef>(),
      (t) => 'test:${t.key}',
      (t) => t.name,
      s.prefs.healthOrder,
    );
    final shown = tests
        .where((test) => testsInPeriod.contains(test.key))
        .toList();
    final readings = {
      for (final metric in ReadingMetric.values)
        if (matchesHealthSearch(query, _readingNames(metric)))
          metric: s
              .readingsFor(m.id, metric)
              .where((row) => from.has(row.at))
              .toList(),
    };
    final hasReadings = readings.values.any((rows) => rows.isNotEmpty);
    final checks = kCheckupsEnabled ? s.checkupsOf(m.id) : const <Checkup>[];

    return ListView(
      controller: resultsScroll,
      padding: const EdgeInsets.fromLTRB(kSide, 12, kSide, 108),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (searching && !hasReadings && conds.isEmpty && shown.isEmpty)
          const SurfaceCard(
            child: Text('No health data matches your search in this period.'),
          ),
        if (!searching && allConditions.isEmpty && labs.isEmpty && !hasVitals)
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No results yet for ${m.name}', style: AppText.title),
                const SizedBox(height: 12),
                BigButton(
                  label: 'Upload a report',
                  icon: Icons.upload_rounded,
                  onTap: () => pushPage(context, UploadScreen(memberId: m.id)),
                ),
              ],
            ),
          ),
        if (!searching || hasReadings) ...[
          SectionTitle(
            'Home readings',
            action: 'History',
            onAction: () =>
                pushPage(context, ReadingHistoryScreen(memberId: m.id)),
          ),
          const SizedBox(height: 8),
          if (!hasReadings)
            SurfaceCard(
              child: Text(
                from.isAll
                    ? 'No home readings yet.'
                    : 'No home readings in this period.',
              ),
            )
          else
            CardColumn(
              children: [
                for (final entry in readings.entries)
                  if (entry.value.isNotEmpty)
                    vitalTrendCard(context, m, entry.key, entry.value),
              ],
            ),
        ],
        if (conds.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionTitle('Conditions'),
          const SizedBox(height: 8),
          CardColumn(
            children: [
              for (final cd in conds)
                _ConditionCard(store: s, member: m, def: cd, from: labSpan),
            ],
          ),
        ],
        if (shown.isNotEmpty || (!searching && tests.isNotEmpty)) ...[
          const SizedBox(height: 16),
          _AllTests(
            store: s,
            member: m,
            from: labSpan,
            tests: shown,
            otherTests: skip.isNotEmpty,
            hidden: searching ? 0 : tests.length - shown.length,
          ),
        ],
        if (kCheckupsEnabled && !searching) ...[
          const SizedBox(height: 4),
          const SectionTitle('Check-ups'),
          const SizedBox(height: 8),
          if (checks.isEmpty)
            SurfaceCard(
              child: Text(
                'No check-ups listed.',
                style: TextStyle(fontSize: 15, color: context.c.textSecondary),
              ),
            )
          else
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  for (var i = 0; i < checks.length; i++) ...[
                    if (i > 0) const Divider1(),
                    CheckupRow(checkup: checks[i]),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }

  bool _matchesTest(String? key) {
    final test = key == null ? null : testByKey(key);
    return test != null &&
        matchesHealthSearch(query, [test.name, test.key, ...test.aliases]);
  }

  Iterable<String> _readingNames(ReadingMetric metric) => [
    metric.label,
    tr(metric.label),
    ...switch (metric) {
      ReadingMetric.bp => ['BP'],
      ReadingMetric.fasting => ['FBS', 'blood sugar'],
      ReadingMetric.post => ['PPBS', 'blood sugar'],
      _ => <String>[],
    },
  ];
}

/// Status of a check-up: Due now / Done / due month.
({String label, String tone, IconData? icon}) checkupState(Checkup c) {
  final now = DateTime.now();
  if (c.last == null) return (label: 'Due now', tone: 'warn', icon: null);
  if (!c.due!.isAfter(now)) return (label: 'Due now', tone: 'warn', icon: null);
  if (now.difference(c.last!).inDays <= 60) return (label: 'Done', tone: 'ok', icon: null);
  const mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return (label: '${mo[c.due!.month - 1]} ${c.due!.year}', tone: 'info', icon: Icons.info_rounded);
}

class CheckupRow extends StatelessWidget {
  const CheckupRow({super.key, required this.checkup});
  final Checkup checkup;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final st = checkupState(checkup);
    return InkWell(
      onTap: () async {
        final s = readStore(context);
        final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2015), lastDate: DateTime.now(), helpText: 'When was ${checkup.name} done?');
        if (d != null) s.markCheckupDone(checkup, d);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(checkup.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                Text(checkup.last == null ? 'Not recorded yet' : 'Last: ${fmtDate(checkup.last!)}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
              ]),
            ),
            StatusPill(label: st.label, tone: st.tone, icon: st.icon),
          ]),
        ),
      ),
    );
  }
}

class _ConditionCard extends StatelessWidget {
  const _ConditionCard({required this.store, required this.member, required this.def, this.from = const Span()});
  final AppStore store;
  final Member member;
  final ConditionDef def;

  /// Show only results on or after this day (null = all time).
  final Span from;

  void _open(BuildContext context) {
    switch (def.id) {
      case 'diabetes':
        pushPage(context, DiabetesDetailScreen(memberId: member.id));
      default:
        if (def.keyTest != null && store.latestResult(member.id, def.keyTest!) != null) {
          pushPage(context, TestTrendScreen(memberId: member.id, testKey: def.keyTest!));
        } else {
          pushPage(context, UploadScreen(memberId: member.id));
        }
    }
  }

  /// No data yet: one compact row.
  Widget _empty(BuildContext context, String title, String hint, String action, VoidCallback onTap) {
    final c = context.c;
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      semanticLabel: '$title. $hint. $action',
      child: ExcludeSemantics(
        child: Row(children: [
          Icon(def.icon, size: 18, color: c.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '$title  ', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              TextSpan(text: hint, style: TextStyle(fontSize: 13, color: c.textSecondary)),
            ])),
          ),
          TextLink(action, onTap: onTap),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = tr(def.en);
    if (def.id == 'diabetes') {
      return _empty(context, title, 'Glucose and lab results', 'View', () => _open(context));
    }
    final key = def.keyTest;
    final t = key == null ? null : testByKey(key);
    final r = key == null ? <HealthReading>[] : inPeriod(store.healthReadingsOf(member.id, key), from);
    if (t == null || r.isEmpty) return _empty(context, title, from.isAll ? def.emptyHint : 'No results in this period', 'Add report', () => pushPage(context, UploadScreen(memberId: member.id)));
    return labTrendCard(context, store, member, t, title: '$title · ${t.key == 'hba1c' ? 'HbA1c' : t.name}', icon: def.icon, from: from, onTap: () => _open(context));
  }
}

/// Results dated inside [span] (all of them when null).
List<HealthReading> inPeriod(List<HealthReading> r, Span? span) => span == null || span.isAll ? r : r.where((x) => span.has(x.date)).toList();

/// A lab test as a [TrendCard]: every confirmed result (since [from]), normal range
/// shaded; tap it for the full history and each result's report.
Widget labTrendCard(BuildContext context, AppStore store, Member member, TestDef t, {String? title, IconData? icon, VoidCallback? onTap, Span? from}) {
  final r = inPeriod(store.healthReadingsOf(member.id, t.key).where((row) => !row.isHome).toList(), from);
  bool outside(HealthReading reading) {
    final l = healthReadingStatus(reading, t, member.sex).level;
    return l != Level.normal && l != Level.none;
  }

  return TrendCard(
    title: title ?? t.name,
    source: t.key == 'fbs' || t.key == 'ppbs' ? r.last.source : null,
    icon: icon,
    unit: t.unit,
    status: healthReadingStatus(r.last, t, member.sex),
    low: t.lowFor(member.sex),
    high: t.highFor(member.sex),
    points: [for (final x in r) TrendPoint(date: x.date, value: x.value, label: fmtVal(t, x.value), outside: outside(x), docId: x.docId)],
    onTap: onTap ?? () => pushPage(context, TestTrendScreen(memberId: member.id, testKey: t.key)),
  );
}

Widget vitalTrendCard(BuildContext context, Member member, ReadingMetric metric, List<Vital> rows) {
  final last = rows.last;
  final recent = rows.skip(max(0, rows.length - 20));
  return TrendCard(
    title: metric.label,
    unit: metric.unit,
    icon: metric.icon,
    status: VitalRanges.ofVital(last),
    showSinglePoint: true,
    measurementTime: true,
    points: [
      for (final row in recent)
        TrendPoint(date: row.at, value: row.a, label: metric.format(row),
          outside: const [Level.high, Level.low].contains(VitalRanges.ofVital(row).level)),
    ],
    onTap: () => openReadingTrend(context, member.id, metric.type, afterMeal: metric.afterMeal ?? false),
  );
}

/// Cards stacked in one column on a phone; side by side when there is room (tablets).
class CardColumn extends StatelessWidget {
  const CardColumn({super.key, required this.children, this.cardWidth = 380, this.gap = 10});
  final List<Widget> children;
  final double cardWidth, gap;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = max(1, (box.maxWidth / cardWidth).floor());
      final w = (box.maxWidth - gap * (cols - 1)) / cols;
      return Padding(
        padding: EdgeInsets.only(bottom: gap),
        child: Wrap(spacing: gap, runSpacing: gap, children: [for (final ch in children) SizedBox(width: w, child: ch)]),
      );
    });
  }
}

/// Every other test with confirmed results (the ones not already shown as a condition).
class _AllTests extends StatelessWidget {
  const _AllTests({
    required this.store,
    required this.member,
    required this.tests,
    required this.otherTests,
    required this.hidden,
    required this.from,
  });
  final AppStore store;
  final Member member;
  final List<TestDef> tests;
  final bool otherTests;
  final int hidden;
  final Span from;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          otherTests ? 'Other tests' : 'All tests',
          action: 'Arrange',
          onAction: () =>
              pushPage(context, ArrangeCardsScreen(memberId: member.id)),
        ),
        if (hidden > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
            child: Text(
              '$hidden ${hidden == 1 ? 'test has' : 'tests have'} no results in this period',
              style: TextStyle(fontSize: 13, color: context.c.textSecondary),
            ),
          ),
        const SizedBox(height: 8),
        CardColumn(
          children: [
            for (final t in tests)
              labTrendCard(context, store, member, t, from: from),
          ],
        ),
      ],
    );
  }
}
