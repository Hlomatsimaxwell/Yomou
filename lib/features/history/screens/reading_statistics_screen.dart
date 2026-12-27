import 'dart:math' as math;

import 'package:intl/intl.dart' as intl;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yomou/core/database/database_helper.dart';
import 'package:yomou/data/providers/sources_provider.dart';
import 'package:yomou/core/theme/amoled.dart';
import 'package:yomou/core/widgets/empty_state.dart';
import 'package:yomou/core/widgets/ios/ios_press.dart';
import 'package:yomou/core/widgets/ios/ios_sheet.dart';
import 'package:yomou/core/widgets/ios/ios_toast.dart';
import 'package:yomou/features/history/providers/history_provider.dart';
import 'package:yomou/features/history/providers/reading_statistics_demo.dart';
import 'package:yomou/features/history/providers/reading_statistics_provider.dart';
import 'package:yomou/features/history/widgets/manga_stats_sheet.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';
import 'package:yomou/widgets/cached_manga_image.dart';

/// Kotatsu-style "Expressive Bento" reading statistics dashboard: period and
/// category filters, a hero bento of reading time / streak / pages, compact
/// metric tiles, a 7-day activity chart and a top-series list.
///
/// Everything is derived from real `reading_time` and `reading_progress` data.
/// Yomou does not record page counts or session boundaries, so those two
/// metrics show an honest placeholder rather than invented numbers.
class ReadingStatisticsScreen extends ConsumerStatefulWidget {
  const ReadingStatisticsScreen({super.key});

  @override
  ConsumerState<ReadingStatisticsScreen> createState() =>
      _ReadingStatisticsScreenState();
}

class _ReadingStatisticsScreenState
    extends ConsumerState<ReadingStatisticsScreen> {
  static const double _gap = 10;

  bool get _dark => Theme.of(context).brightness == Brightness.dark;
  Color get _ink => _dark ? Colors.white : const Color(0xFF1C1B1F);
  Color get _muted => _dark ? const Color(0xFF9E9E9E) : const Color(0xFF5F6368);
  Color get _softMuted =>
      _dark ? const Color(0xFF8C8C8C) : const Color(0xFF6E7270);
  Color get _neutralCard =>
      _dark ? const Color(0xFF121512) : const Color(0xFFEFF2EF);

  Widget _menuRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Colors.white : const Color(0xFF1C1B1F);
    return AppPress(
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            Icon(icon, color: fg, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOverflowMenu() {
    final l = AppLocalizations.of(context);

    showIosSheet(
      context,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _menuRow(
                icon: MdiIcons.deleteOutline,
                label: l.statsClear,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _confirmClearStatistics();
                },
              ),
              if (kDebugMode) ...[
                _menuRow(
                  icon: MdiIcons.flaskOutline,
                  label: 'Seed dummy stats',
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await seedDummyStatistics();
                    _refreshAfterDemoChange('Dummy stats seeded');
                  },
                ),
                _menuRow(
                  icon: MdiIcons.flaskOffOutline,
                  label: 'Remove dummy stats',
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await clearDummyStatistics();
                    _refreshAfterDemoChange('Dummy stats removed');
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _refreshAfterDemoChange(String message) {
    bumpHistoryRevision(ref);
    ref.invalidate(readingStatisticsProvider);
    ref.invalidate(historyProvider);
    if (mounted) showIosToast(context, message: message);
  }

  Future<void> _confirmClearStatistics() async {
    final l = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Colors.white : const Color(0xFF1C1B1F);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: dark ? amoled(context, 0xFF2C2C2E) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: dark ? BorderSide.none : const BorderSide(color: Colors.black12),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(MdiIcons.deleteOutline, color: fg, size: 26),
            const SizedBox(height: 12),
            Text(
              l.statsClearTitle,
              style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              l.statsClearMessage,
              style: TextStyle(
                color: dark ? Colors.white54 : const Color(0xFF49454F),
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.only(right: 16, bottom: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel, style: TextStyle(color: fg, fontSize: 15)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              l.statsClear,
              style: TextStyle(
                color: dark ? Colors.white : const Color(0xFFB3261E),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await DatabaseHelper.instance.clearStatisticsData();
    ref.invalidate(readingStatisticsProvider);
    ref.invalidate(historyProvider);
    if (!mounted) return;
    showIosToast(context, message: l.statsCleared);
  }

  String _rangeLabel(AppLocalizations l, StatsTimeRange range) => switch (range) {
        StatsTimeRange.day => l.statsTimeDay,
        StatsTimeRange.week => l.statsTimeWeek,
        StatsTimeRange.month => l.statsTimeMonth,
        StatsTimeRange.year => l.statsTimeYear,
        StatsTimeRange.allTime => l.statsTimeAllTime,
      };

  String _comparisonLabel(AppLocalizations l, StatsTimeRange range) =>
      switch (range) {
        StatsTimeRange.day => l.statsCompareYesterday,
        StatsTimeRange.week => l.statsCompareWeek,
        StatsTimeRange.month => l.statsCompareMonth,
        StatsTimeRange.year => l.statsCompareYear,
        StatsTimeRange.allTime => l.statsCompareAllTime,
      };

  static String _duration(int minutes) => '${minutes ~/ 60}h ${minutes % 60}m';

  /// Compact pill duration: drops the leading "0h" for sub-hour read times.
  static String _compactDuration(int minutes) =>
      minutes < 60 ? '${minutes}m' : _duration(minutes);

  static String _compactCount(num value) {
    if (value >= 10000) {
      final k = value / 1000;
      final text = k >= 100 ? k.round().toString() : k.toStringAsFixed(1);
      return text.endsWith('.0') ? '${text.substring(0, text.length - 2)}k' : '${text}k';
    }
    return intl.NumberFormat.decimalPattern().format(value);
  }

  static String _displaySource(
    String raw,
    List<Map<String, dynamic>> sourceRows,
  ) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final compact = trimmed.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    for (final row in sourceRows) {
      final name = (row['name'] as String?)?.trim() ?? '';
      if (name.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '') == compact) {
        return name;
      }
    }
    final isSlug = trimmed == trimmed.toLowerCase();
    final spaced = isSlug
        ? trimmed.replaceAllMapped(
            RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        : trimmed;
    return spaced
        .split(RegExp(r'[\s_-]+'))
        .map((word) =>
            word.isEmpty ? word : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  static BorderRadius _radius(double tl, double tr, double bl, double br) =>
      BorderRadius.only(
        topLeft: Radius.circular(tl),
        topRight: Radius.circular(tr),
        bottomLeft: Radius.circular(bl),
        bottomRight: Radius.circular(br),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF000000) : Theme.of(context).scaffoldBackgroundColor;
    final headerFg = dark ? Colors.white : const Color(0xFF1C1B1F);
    final statsAsync = ref.watch(readingStatisticsProvider);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
        leading: IconButton(
          icon: Icon(MdiIcons.arrowLeft, size: 24, color: headerFg),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l.readingStatistics,
          style: TextStyle(
            color: headerFg,
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          AppPress(
            onTap: _showOverflowMenu,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(MdiIcons.dotsVertical, size: 22, color: headerFg),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
        children: [
          _buildPeriodBar(),
          const SizedBox(height: _gap),
          _buildCategoryChips(),
          const SizedBox(height: _gap),
          statsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: Center(
                child: Text(
                  l.favoritesCouldNotLoad,
                  style: TextStyle(
                    color: dark ? Colors.white54 : const Color(0xFF49454F),
                  ),
                ),
              ),
            ),
            data: (overview) {
              if (overview.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: EmptyState(
                    icon: MdiIcons.chartDonut,
                    title: l.statsEmptyTitle,
                    subtitle: l.statsEmptySubtitle,
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeroBento(overview),
                  const SizedBox(height: _gap),
                  _buildMetricStrip(overview),
                  const SizedBox(height: _gap),
                  _buildLastSevenDays(overview),
                  const SizedBox(height: _gap),
                  _buildTopSeries(overview),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodBar() {
    final range = ref.watch(statsRangeProvider);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedFg =
        ThemeData.estimateBrightnessForColor(scheme.primary) == Brightness.dark
            ? Colors.white
            : const Color(0xFF111A11);

    return Container(
      height: 40,
      padding: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF161B16) : const Color(0xFFE9ECE9),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          for (final value in StatsTimeRange.values) ...[
            Expanded(
              child: AppPress(
                onTap: () =>
                    ref.read(statsRangeProvider.notifier).state = value,
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == range ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    _rangeLabel(AppLocalizations.of(context), value),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: value == range
                          ? selectedFg
                          : (dark ? const Color(0xFFBDBDBD) : const Color(0xFF555555)),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    final l = AppLocalizations.of(context);
    final favoritesOnly = ref.watch(statsFavoritesOnlyProvider);

    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildFilterChip(
            label: l.statsAll,
            selected: !favoritesOnly,
            onTap: () =>
                ref.read(statsFavoritesOnlyProvider.notifier).state = false,
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: l.statsFavorites,
            selected: favoritesOnly,
            onTap: () =>
                ref.read(statsFavoritesOnlyProvider.notifier).state = true,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected
        ? scheme.onSecondaryContainer
        : (_dark ? const Color(0xFFE0E0E0) : const Color(0xFF2C2F2C));
    return AppPress(
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: selected
              ? null
              : Border.all(
                  color: _dark ? const Color(0xFF555555) : const Color(0xFF9E9E9E)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(MdiIcons.check, size: 14, color: fg),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBento(ReadingStatsOverview overview) {
    return SizedBox(
      height: 265,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _buildTimeTile(overview)),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildStreakTile(overview)),
                const SizedBox(height: _gap),
                Expanded(child: _buildPagesTile(overview)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeTile(ReadingStatsOverview overview) {
    final l = AppLocalizations.of(context);
    final hours = overview.totalMinutes ~/ 60;
    final minutes = overview.totalMinutes % 60;
    final trend = overview.trendPercent;
    final up = trend != null && trend >= 0;
    final showTrend = trend != null &&
        overview.range != StatsTimeRange.allTime &&
        overview.range != StatsTimeRange.year;
    final trendText = showTrend
        ? l.statsTrendVs(
            '${up ? '+' : ''}${trend.round()}%',
            _comparisonLabel(l, overview.range),
          )
        : (overview.spanDays == 1
            ? l.statsOneDayTracked
            : l.statsDaysTracked(overview.spanDays));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E46B8),
        borderRadius: _radius(28, 14, 28, 14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const ShapeDecoration(
              color: Color(0xFFFFE066),
              shape: StarBorder(
                points: 8,
                innerRadiusRatio: 0.82,
                pointRounding: 0.55,
                valleyRounding: 0.35,
              ),
            ),
            alignment: Alignment.center,
            child: const Icon(
              MdiIcons.timerOutline,
              size: 22,
              color: Color(0xFF1E1B08),
            ),
          ),
          const Spacer(),
          Text(
            l.statsReadingTime,
            style: const TextStyle(
              color: Color(0xFFDCE5FF),
              fontSize: 11,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.white),
                children: [
                  TextSpan(
                    text: '$hours',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: 'h $minutes' 'm',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF3B63D1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  showTrend
                      ? (up ? MdiIcons.trendingUp : MdiIcons.trendingDown)
                      : MdiIcons.fire,
                  size: 12,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    trendText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.statsDailyAverage(overview.dailyAverageMinutes),
            style: const TextStyle(color: Color(0xFFC8D6FF), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakTile(ReadingStatsOverview overview) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF8E1B16),
        borderRadius: _radius(12, 32, 12, 12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.statsDayStreak,
            style: const TextStyle(
              color: Color(0xFFF5D5D3),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.white),
              children: [
                TextSpan(
                  text: '${overview.currentStreak}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text:
                      ' ${overview.currentStreak == 1 ? l.statsDayWord : l.statsDaysWord}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final minutes in overview.lastSevenDays) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: minutes > 0
                        ? const Color(0xFFFFB4AE)
                        : const Color(0xFFB85D5A),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l.statsBestDays(overview.longestStreak),
            style: const TextStyle(color: Color(0xFFE8C5C3), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildPagesTile(ReadingStatsOverview overview) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0B6B3A),
        borderRadius: _radius(12, 12, 12, 28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.statsPages,
            style: const TextStyle(
              color: Color(0xFFCCEAD9),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              overview.pagesRead == null
                  ? '—'
                  : _compactCount(overview.pagesRead!),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF268C58),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              l.statsChaptersCount(
                intl.NumberFormat.decimalPattern(l.localeName)
                    .format(overview.chaptersRead),
              ),
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricStrip(ReadingStatsOverview overview) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: 82,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildMetricTile(
              value: '${overview.seriesCount}',
              label: l.statsSeries,
              color: const Color(0xFF965405),
              labelColor: const Color(0xFFF5E0C2),
              borderRadius: _radius(14, 10, 20, 10),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMetricTile(
              value: overview.sessions == null
                  ? '—'
                  : _compactCount(overview.sessions!),
              label: l.statsSessions,
              color: const Color(0xFF512DA8),
              labelColor: const Color(0xFFE5D9FF),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMetricTile(
              value: overview.averageSessionMinutes == null
                  ? '—'
                  : _compactDuration(overview.averageSessionMinutes!),
              label: l.statsPerSession,
              color: const Color(0xFF006064),
              labelColor: const Color(0xFFB2EBF2),
              borderRadius: _radius(10, 20, 10, 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String value,
    required String label,
    required Color color,
    required Color labelColor,
    required BorderRadius borderRadius,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color, borderRadius: borderRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: labelColor, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildLastSevenDays(ReadingStatsOverview overview) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final days = overview.lastSevenDays;
    final maxMinutes = days.reduce(math.max);
    final total = days.fold<int>(0, (sum, m) => sum + m);
    final active = days.where((m) => m > 0).length;
    final today = DateTime.now();
    final weekdays = intl.DateFormat.E(l.localeName);
    var peakIdx = 0;
    for (var i = 1; i < 7; i++) {
      if (days[i] > days[peakIdx]) peakIdx = i;
    }
    final peakDay = maxMinutes > 0
        ? weekdays.format(today.subtract(Duration(days: 6 - peakIdx)))
        : '—';
    final peakLabel = Color.alphaBlend(
      scheme.primary.withValues(alpha: _dark ? 0.28 : 0.18),
      _dark ? const Color(0xFF1A1D1A) : const Color(0xFFE5E9E5),
    );
    final peakLabelFg = _dark ? const Color(0xFFD8E2D8) : scheme.primary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _neutralCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.statsLastSevenDays,
                    style: TextStyle(
                      color: _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l.statsDaysSummary(total, active),
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: peakLabel,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l.statsPeak(peakDay),
                  style: TextStyle(
                    color: peakLabelFg,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 7; i++) ...[
                Expanded(
                  child: _buildDayBar(
                    minutes: days[i],
                    maxMinutes: maxMinutes,
                    label: weekdays
                        .format(today.subtract(Duration(days: 6 - i)))
                        .substring(0, 1),
                    isToday: i == 6,
                    isPeak: maxMinutes > 0 && i == peakIdx,
                  ),
                ),
                if (i != 6) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l.statsMinutesPerDay,
            style: TextStyle(color: _softMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildDayBar({
    required int minutes,
    required int maxMinutes,
    required String label,
    required bool isToday,
    required bool isPeak,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final track = _dark ? const Color(0xFF2B2E2B) : const Color(0xFFD5DBD5);
    final active = minutes > 0;
    final fraction = !active || maxMinutes <= 0
        ? 0.0
        : (minutes / maxMinutes).clamp(0.12, 1.0);
    final fill = isPeak
        ? const Color(0xFFFFC8BA)
        : Color.alphaBlend(
            scheme.primary.withValues(alpha: _dark ? 0.55 : 0.32),
            _dark ? const Color(0xFF202420) : const Color(0xFFE5EBE4),
          );
    final valueColor = isPeak ? const Color(0xFF2A1512) : scheme.onPrimaryContainer;

    return Column(
      children: [
        SizedBox(
          height: 148,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: DecoratedBox(
              decoration: BoxDecoration(color: track),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: fraction,
                  widthFactor: 1,
                  child: active
                      ? Container(
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.topCenter,
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '$minutes',
                            style: TextStyle(
                              color: valueColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _buildDayLabel(label, isToday: isToday),
      ],
    );
  }

  Widget _buildDayLabel(String label, {required bool isToday}) {
    final scheme = Theme.of(context).colorScheme;
    final fg = isToday
        ? (ThemeData.estimateBrightnessForColor(scheme.primary) == Brightness.dark
            ? Colors.white
            : const Color(0xFF111A11))
        : _muted;
    final text = Text(
      label,
      style: TextStyle(
        color: fg,
        fontSize: 10,
        fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
      ),
    );
    if (!isToday) return text;
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.primary,
        shape: BoxShape.circle,
      ),
      child: text,
    );
  }

  /// Accent pair for each ranked Top series card: time pill + progress fill.
  static const List<({Color pill, Color fill})> _seriesAccents = [
    (pill: Color(0xFF1E46B8), fill: Color(0xFFA9C4FF)),
    (pill: Color(0xFF8E1B16), fill: Color(0xFFF5B7B1)),
    (pill: Color(0xFF0B6B3A), fill: Color(0xFFA9DFBF)),
    (pill: Color(0xFF965405), fill: Color(0xFFF9E79F)),
    (pill: Color(0xFF512DA8), fill: Color(0xFFD2B4DE)),
  ];

  Widget _buildTopSeries(ReadingStatsOverview overview) {
    final l = AppLocalizations.of(context);
    final top = overview.slices.take(5).toList();
    final more = overview.slices.length - top.length;
    final moreMinutes = overview.slices
        .skip(5)
        .fold<int>(0, (sum, s) => sum + s.minutes);
    final cardBg = _dark ? const Color(0xFF161916) : const Color(0xFFEFF2EF);
    final subtitleColor =
        _dark ? const Color(0xFFB0B5B0) : const Color(0xFF5F6368);
    final sourceRows = ref.watch(sourcesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l.statsTopSeries,
                style: TextStyle(
                  color: _ink,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                l.statsSeriesRead(overview.seriesCount),
                style: TextStyle(
                  color: _dark ? const Color(0xFFCCCCCC) : _muted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < top.length; i++) ...[
          _buildSeriesCard(
            top[i],
            _seriesAccents[i],
            cardBg,
            subtitleColor,
            sourceRows,
            l,
          ),
          if (i != top.length - 1) const SizedBox(height: 9),
        ],
        if (more > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
            child: Text(
              l.statsMoreSeriesWithDuration(more, _duration(moreMinutes)),
              style: TextStyle(color: subtitleColor, fontSize: 11),
            ),
          ),
      ],
    );
  }

  Widget _buildSeriesCard(
    ReadingStatSlice slice,
    ({Color pill, Color fill}) accent,
    Color cardBg,
    Color subtitleColor,
    List<Map<String, dynamic>> sourceRows,
    AppLocalizations l,
  ) {
    final parts = <String>[];
    if (slice.sourceId != null && slice.sourceId!.trim().isNotEmpty) {
      parts.add(_displaySource(slice.sourceId!, sourceRows));
    }
    parts.add(slice.chaptersRead == 1
        ? l.statsOneChapter
        : l.statsChapterShort(
            intl.NumberFormat.decimalPattern(l.localeName)
                .format(slice.chaptersRead),
          ));
    final percent = slice.progressPercent;
    final progressLabel = percent == null
        ? '—'
        : percent >= 100
            ? l.statsFinished
            : '$percent%';

    return AppPress(
      onTap: () => showMangaStatsSheet(
        context,
        mangaId: slice.mangaId,
        title: slice.title,
      ),
      child: Container(
        height: 108,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox(
                width: 64,
                height: 86,
                child: slice.coverUrl != null && slice.coverUrl!.isNotEmpty
                    ? CachedMangaImage(
                        imageUrl: slice.coverUrl!,
                        width: 64,
                        height: 86,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => _coverPlaceholder(),
                      )
                    : _coverPlaceholder(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          slice.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: accent.pill,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          _compactDuration(slice.minutes),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    parts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 10.5,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 8,
                          child: LinearProgressIndicator(
                            value: (percent ?? 0) / 100,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                            color: accent.fill,
                            backgroundColor: _dark
                                ? const Color(0xFF2B2E2B)
                                : const Color(0xFFD5DBD5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        progressLabel,
                        style: TextStyle(
                          color: _dark
                              ? const Color(0xFFBDBDBD)
                              : const Color(0xFF5F6368),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coverPlaceholder() => Container(
        color: const Color(0xFF1E2220),
        alignment: Alignment.center,
        child: const Icon(
          MdiIcons.bookOpenVariant,
          size: 20,
          color: Colors.white38,
        ),
      );
}
