import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/core/theme/amoled.dart';
import 'package:yomou/core/theme/layout.dart';
import 'package:yomou/core/widgets/empty_state.dart';
import 'package:yomou/core/widgets/ios/ios_toast.dart';
import 'package:yomou/data/providers/sources_provider.dart';
import 'package:yomou/data/services/manga_migration.dart';
import 'package:yomou/features/history/providers/history_provider.dart';
import 'package:yomou/features/library/providers/alternatives_provider.dart';
import 'package:yomou/features/library/providers/downloads_provider.dart';
import 'package:yomou/features/library/providers/favorites_provider.dart';
import 'package:yomou/features/library/screens/manga_detail_screen.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';
import 'package:yomou/widgets/safe_image.dart';
import 'package:yomou/widgets/source_icon.dart';

enum _AltSort { best, chapters, closest, priority }

typedef _Row = ({AltSource alt, AltMangaHit hit});

const _bg = Color(0xFF000000);
const _cardBorder = Color(0xFF3D3D3D);
const _chipBorder = Color(0xFF5A5A5A);
const _subtle = Color(0xFFBDBDBD);
const _subtitle = Color(0xFFE0E0E0);
const _progressTrack = Color(0xFF2E2E2E);

/// Kotatsu-style "Alternatives": search the same work across every configured
/// source, compare chapter counts, and migrate progress onto a new source copy.
/// Each source resolves independently so rows appear as each finishes and the
/// source counter ticks up live.
class AlternativesScreen extends ConsumerStatefulWidget {
  final String mangaId;
  final String title;
  final String? imageUrl;
  final String? currentSourceId;
  final String? currentSourceName;
  final String? currentSourceLanguage;
  final int originalTotal;

  const AlternativesScreen({
    super.key,
    required this.mangaId,
    required this.title,
    this.imageUrl,
    this.currentSourceId,
    this.currentSourceName,
    this.currentSourceLanguage,
    this.originalTotal = 0,
  });

  @override
  ConsumerState<AlternativesScreen> createState() => _AlternativesScreenState();
}

class _AlternativesScreenState extends ConsumerState<AlternativesScreen> {
  late final TextEditingController _searchController;
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;
  String _activeQuery = '';
  bool _searchActive = false;
  _AltSort _sort = _AltSort.best;
  bool _showOnlyEnabled = true;
  bool _sameLanguage = false;
  bool _sameType = false;
  final Set<String> _selectedSources = <String>{};
  String? _preferredSourceId;
  String _lastSearchKey = '';

  @override
  void initState() {
    super.initState();
    _activeQuery = widget.title.isEmpty ? '' : widget.title;
    _searchController = TextEditingController(text: _activeQuery);
    _searchController.addListener(_onTextChanged);
    _searchFocus.addListener(_onFocusChanged);
    _loadPreferredSource();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSearch());
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadPreferredSource() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _preferredSourceId = prefs.getString('alts.preferred.${widget.mangaId}'));
  }

  Future<void> _togglePreferredSource(String sourceId) async {
    final prefs = await SharedPreferences.getInstance();
    if (_preferredSourceId == sourceId) {
      await prefs.remove('alts.preferred.${widget.mangaId}');
      setState(() => _preferredSourceId = null);
    } else {
      await prefs.setString('alts.preferred.${widget.mangaId}', sourceId);
      setState(() => _preferredSourceId = sourceId);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onTextChanged);
    _searchFocus.removeListener(_onFocusChanged);
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _activateSearch() {
    setState(() => _searchActive = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _activeQuery = '';
      _searchActive = false;
    });
    _searchFocus.unfocus();
    _syncSearch(force: true);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      final q = value.trim();
      if (q == _activeQuery) return;
      if (!mounted) return;
      setState(() {
        _activeQuery = q;
        _sort = _AltSort.best;
      });
      _syncSearch(force: true);
    });
  }

  List<String> _tokens(String value) =>
      value
          .toLowerCase()
          .split(RegExp(r'[,/]'))
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

  // The source rows already list a source's declared languages *and* content
  // types (e.g. "Manga, Manhwa, Manhua, English"), so both "same language" and
  // "same content type" are computed over that same field. Empty on either side
  // means "unknown", which never filters.
  bool _sameLanguageFilter(AltSource alt) {
    final cur = _tokens(widget.currentSourceLanguage ?? '');
    final cand = _tokens(alt.language);
    if (cur.isEmpty || cand.isEmpty) return true;
    return cur.any(cand.contains);
  }

  bool _sameTypeFilter(AltSource alt) {
    const types = ['manga', 'manhwa', 'manhua', 'comic', 'novel'];
    final cur = _tokens(widget.currentSourceLanguage ?? '')
        .where((t) => types.contains(t))
        .toList();
    final cand = _tokens(alt.language)
        .where((t) => types.contains(t))
        .toList();
    if (cur.isEmpty || cand.isEmpty) return true;
    return cur.any(cand.contains);
  }

  List<AltSearchRow> _filtered(List<AltSearchRow> all) {
    var list = all.where((r) {
      if (_showOnlyEnabled && !r.alt.isEnabled) return false;
      if (_selectedSources.isNotEmpty && !_selectedSources.contains(r.alt.id)) {
        return false;
      }
      if (_sameLanguage && !_sameLanguageFilter(r.alt)) return false;
      if (_sameType && !_sameTypeFilter(r.alt)) return false;
      return true;
    }).toList();

    final originalTotal = widget.originalTotal;
    switch (_sort) {
      case _AltSort.best:
        list.sort(
          (a, b) => relevanceScore(a.hit.manga, _activeQuery).compareTo(
            relevanceScore(b.hit.manga, _activeQuery),
          ),
        );
      case _AltSort.chapters:
        list.sort((a, b) {
          final x = a.hit.totalChapters ?? -1;
          final y = b.hit.totalChapters ?? -1;
          return x != y ? y.compareTo(x) : 0;
        });
      case _AltSort.closest:
        list.sort((a, b) {
          final x = a.hit.totalChapters;
          final y = b.hit.totalChapters;
          if (x == null && y == null) return 0;
          if (x == null) return 1;
          if (y == null) return -1;
          return (x - originalTotal).abs().compareTo((y - originalTotal).abs());
        });
      case _AltSort.priority:
        list.sort((a, b) {
          final ap = a.hit.manga.sourceId == _preferredSourceId;
          final bp = b.hit.manga.sourceId == _preferredSourceId;
          if (ap != bp) return ap ? -1 : 1;
          if (a.alt.id == widget.currentSourceId) return -1;
          if (b.alt.id == widget.currentSourceId) return 1;
          return a.alt.id.compareTo(b.alt.id);
        });
    }
    return list;
  }

  List<AltSource> _sourcesToQuery(List<AltSource> configured) {
    return configured.where((s) {
      if (_showOnlyEnabled && !s.isEnabled) return false;
      if (_selectedSources.isNotEmpty && !_selectedSources.contains(s.id)) {
        return false;
      }
      return true;
    }).toList();
  }

  String _searchKey(String query, List<AltSource> sources) {
    final ids = sources.map((s) => s.id).toList()..sort();
    return '${query.trim().toLowerCase()}|${ids.join(',')}';
  }

  int _sourcesWithResults(List<AltSearchRow> rows) {
    return rows.map((r) => r.alt.id).toSet().length;
  }

  void _syncSearch({bool force = false}) {
    final configured = ref.read(configuredAltSourcesProvider);
    final queried = _sourcesToQuery(configured);
    final key = _searchKey(_activeQuery, queried);
    if (!force && key == _lastSearchKey) return;
    _lastSearchKey = key;
    ref.read(alternativesSearchProvider.notifier).search(_activeQuery, queried);
  }

  Future<void> _refresh() async {
    final configured = _sourcesToQuery(ref.read(configuredAltSourcesProvider));
    for (final s in configured) {
      SourceCache.invalidatePrefix('${s.id}/list/');
    }
    _lastSearchKey = '';
    _syncSearch(force: true);
    final started = DateTime.now();
    while (mounted) {
      final st = ref.read(alternativesSearchProvider);
      if (!st.running) break;
      if (DateTime.now().difference(started) > const Duration(seconds: 30)) break;
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final configured = ref.watch(configuredAltSourcesProvider);
    final queried = _sourcesToQuery(configured);
    final search = ref.watch(alternativesSearchProvider);
    // Keep a single bounded search running for the current query+scope.
    final key = _searchKey(_activeQuery, queried);
    if (key != _lastSearchKey && _activeQuery.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncSearch();
      });
    } else if (_activeQuery.trim().isEmpty && search.query.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(alternativesSearchProvider.notifier).clear();
      });
    }

    final rows = _filtered(search.rows);
    final withResults = _sourcesWithResults(search.rows);
    final stillLoading = search.totalSources - search.completedSources;
    final totalSources =
        search.totalSources == 0 ? queried.length : search.totalSources;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 68,
        leading: IconButton(
          icon: const Icon(MdiIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: _searchActive
            ? _buildSearchField(l)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l.alternatives,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_subtitleText(l).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        _subtitleText(l),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _subtitle,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
              ),
        actions: [
          if (_searchActive)
            TextButton(
              onPressed: () {
                _searchFocus.unfocus();
                setState(() => _searchActive = false);
              },
              child: Text(
                l.cancel,
                style: const TextStyle(color: Colors.white),
              ),
            )
          else
            IconButton(
              icon: const Icon(MdiIcons.magnify, color: Colors.white, size: 24),
              onPressed: _activateSearch,
            ),
          IconButton(
            icon: const Icon(MdiIcons.filterOutline, color: Colors.white, size: 24),
            onPressed: () => _showFilterSheet(l),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: search.running
              ? LinearProgressIndicator(
                  minHeight: 3,
                  value: totalSources > 0
                      ? (search.completedSources / totalSources).clamp(0.0, 1.0)
                      : null,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary,
                  ),
                  backgroundColor: _progressTrack,
                )
              : const SizedBox(height: 3),
        ),
      ),
      body: Column(
        children: [
          _buildFilterBar(l, withResults, totalSources, search.running),
          Expanded(
            child: _buildContent(l, rows, stillLoading),
          ),
        ],
      ),
    );
  }

  String _subtitleText(AppLocalizations l) {
    final parts = <String>[
      if (widget.currentSourceName != null && widget.currentSourceName!.isNotEmpty)
        widget.currentSourceName!,
      if (_languageCode(widget.currentSourceLanguage).isNotEmpty)
        _languageCode(widget.currentSourceLanguage),
      if (widget.originalTotal > 0) l.chaptersCount(widget.originalTotal),
    ];
    return parts.join(' • ');
  }

  String _languageCode(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    // Source rows may contain "Manga, Manhwa, Manhua, English" etc.
    final tokens = value
        .split(RegExp(r'[,/|]'))
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    const typeTokens = {
      'manga', 'manhwa', 'manhua', 'comic', 'novel', 'webtoon', 'doujinshi'
    };
    String? lang;
    for (final t in tokens) {
      if (!typeTokens.contains(t.toLowerCase())) {
        lang = t;
        break;
      }
    }
    lang ??= tokens.first;
    final lower = lang.toLowerCase();
    const map = {
      'english': 'EN',
      'en': 'EN',
      'japanese': 'JA',
      'ja': 'JA',
      'korean': 'KO',
      'ko': 'KO',
      'chinese': 'ZH',
      'zh': 'ZH',
      'spanish': 'ES',
      'es': 'ES',
      'french': 'FR',
      'fr': 'FR',
      'portuguese': 'PT',
      'pt': 'PT',
      'russian': 'RU',
      'ru': 'RU',
      'indonesian': 'ID',
      'id': 'ID',
      'thai': 'TH',
      'th': 'TH',
      'vietnamese': 'VI',
      'vi': 'VI',
      'arabic': 'AR',
      'ar': 'AR',
      'turkish': 'TR',
      'tr': 'TR',
      'italian': 'IT',
      'it': 'IT',
      'german': 'DE',
      'de': 'DE',
      'polish': 'PL',
      'pl': 'PL',
      'all': 'ALL',
      'multi': 'MULTI',
    };
    if (map.containsKey(lower)) return map[lower]!;
    if (lang.length <= 3) return lang.toUpperCase();
    return lang.length <= 4 ? lang.toUpperCase() : lang.substring(0, 2).toUpperCase();
  }

  String _sortLabel(AppLocalizations l) {
    switch (_sort) {
      case _AltSort.best:
        return l.altSortBest;
      case _AltSort.chapters:
        return l.altSortMostChapters;
      case _AltSort.closest:
        return l.altSortClosest;
      case _AltSort.priority:
        return l.altSortPriority;
    }
  }

  Widget _buildSearchField(AppLocalizations l) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocus,
            autofocus: true,
            onChanged: _onSearchChanged,
            onSubmitted: (_) {
              _searchFocus.unfocus();
              setState(() => _searchActive = false);
            },
            textInputAction: TextInputAction.search,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            cursorColor: Colors.white,
            decoration: InputDecoration(
              hintText: l.searchManga,
              hintStyle: const TextStyle(
                color: Color(0xFF9E9E9E),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (_searchController.text.isNotEmpty)
          IconButton(
            icon: const Icon(MdiIcons.close, size: 20, color: Colors.white70),
            onPressed: _clearSearch,
          ),
      ],
    );
  }

  Widget _buildFilterBar(
    AppLocalizations l,
    int withResults,
    int totalSources,
    bool running,
  ) {
    final query = _searchController.text.trim();
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: Align(
        alignment: Alignment.centerLeft,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
            _FilterChipButton(
              onTap: _activateSearch,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(MdiIcons.magnify, size: 16, color: Colors.white),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(
                      query.isEmpty ? l.searchManga : query,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: query.isEmpty ? _subtle : Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _FilterChipButton(
              onTap: null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (running)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        backgroundColor: _progressTrack,
                      ),
                    )
                  else
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    l.altSourcesCount(withResults, totalSources),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _FilterChipButton(
              onTap: () {
                setState(() => _showOnlyEnabled = !_showOnlyEnabled);
                _syncSearch(force: true);
              },
              selected: _showOnlyEnabled,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    MdiIcons.layersOutline,
                    size: 15,
                    color: _showOnlyEnabled ? Colors.white : _subtle,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l.altEnabledSources,
                    style: TextStyle(
                      color: _showOnlyEnabled ? Colors.white : _subtle,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _FilterChipButton(
              onTap: () => _showFilterSheet(l),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(MdiIcons.sort, size: 15, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    _sortLabel(l),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Widget _buildContent(
    AppLocalizations l,
    List<_Row> rows,
    int stillLoading,
  ) {
    final candidates = _filtered(rows);

    if (_activeQuery.trim().isEmpty) {
      return ConstrainedBox(
        constraints: const BoxConstraints.expand(),
        child: Center(
          child: Text(
            l.searchManga,
            style: const TextStyle(color: _subtle),
          ),
        ),
      );
    }

    if (candidates.isEmpty && stillLoading == 0) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: EmptyState(
          icon: MdiIcons.earthOff,
          title: l.noResultsFound,
          subtitle: l.tryDifferentSearch,
        ),
      );
    }

    return RefreshIndicator(
      color: Colors.white,
      backgroundColor: const Color(0xFF1A1A1A),
      onRefresh: _refresh,
      child: LayoutBuilder(
        builder: (context, constraints) => candidates.isEmpty
            ? SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(height: constraints.maxHeight),
              )
            : ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  8,
                  4,
                  8,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount: candidates.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 14),
                itemBuilder: (context, index) => _buildItem(l, candidates[index]),
              ),
      ),
    );
  }

  Widget _buildItem(AppLocalizations l, AltSearchRow row) {
    final hit = row.hit;
    final total = hit.totalChapters;
    final preferred = _preferredSourceId == hit.manga.sourceId;

    return Container(
      height: 162,
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 6, 8),
            child: SizedBox(
              width: 86,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: hit.manga.coverUrl.isEmpty
                    ? const _AltCoverPlaceholder(width: 86, height: double.infinity)
                    : SafeNetworkImage(
                        imageUrl: hit.manga.coverUrl,
                        width: 86,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => const _AltCoverPlaceholder(
                          width: 86,
                          height: double.infinity,
                        ),
                      ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hit.manga.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (total != null)
                    _ChapterCountRow(total: total, original: widget.originalTotal)
                  else
                    const Text(
                      'Unknown chapters',
                      style: TextStyle(
                        color: _subtle,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  const SizedBox(height: 8),
                  _SourcePill(alt: row.alt),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: preferred ? 'Preferred source' : 'Pin as preferred',
                        visualDensity: VisualDensity.compact,
                        constraints:
                            const BoxConstraints.tightFor(width: 34, height: 34),
                        padding: EdgeInsets.zero,
                        iconSize: 20,
                        icon: Icon(
                          preferred ? MdiIcons.pin : MdiIcons.pinOutline,
                          color: preferred ? Colors.white : _subtle,
                        ),
                        onPressed: () => _togglePreferredSource(hit.manga.sourceId),
                      ),
                      const SizedBox(width: 8),
                      _ReplaceButton(onTap: () => _showMigrationDialog(l, row)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMigrationDialog(AppLocalizations l, AltSearchRow row) {
    const textColor = Colors.white;
    const primary = Colors.white;

    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141414),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: _cardBorder),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        actionsPadding: const EdgeInsets.only(right: 16, bottom: 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(color: _cardBorder),
              ),
              child: const Icon(MdiIcons.swapHorizontal, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            Text(
              l.altMigrateTitle,
              style: const TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l.altMigrateBody(
                widget.title,
                widget.currentSourceName ?? '',
                row.hit.manga.title,
                row.alt.name,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _subtle,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel, style: const TextStyle(color: _subtle)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.altMigrate,
              style: const TextStyle(color: primary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true) _migrate(row, l);
    });
  }

  Future<void> _migrate(AltSearchRow row, AppLocalizations l) async {
    final nav = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Colors.white,
        ),
      ),
    );

    try {
      await migrateManga(
        oldMangaId: widget.mangaId,
        newMangaId: row.hit.manga.id,
        newSourceId: row.alt.id,
        newTitle: row.hit.manga.title,
        newCoverUrl: row.hit.manga.coverUrl,
        newSourceName: row.alt.name,
      );
    } catch (_) {
      if (mounted) {
        nav.pop();
        showIosToast(context, message: l.altMigrateFailed);
      }
      return;
    }

    if (!mounted) return;
    nav.pop();
    bumpHistoryRevision(ref);
    bumpFavoritesRevision(ref);
    bumpDownloadsRevision(ref);

    if (!mounted) return;
    nav.pushReplacement(
      MaterialPageRoute(
        builder: (_) => MangaDetailScreen(
          mangaId: row.hit.manga.id,
          title: row.hit.manga.title,
          imageUrl: row.hit.manga.coverUrl,
          sourceId: row.alt.id,
        ),
      ),
    );
  }

  void _showFilterSheet(AppLocalizations l) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: amoled(context, 0xFF111111),
      // The rows already scroll, so this one cannot overflow -- but without
      // this the sheet is still capped at about 9/16 of the viewport, which in
      // landscape leaves a usable but needlessly cramped panel.
      isScrollControlled: true,
      // [isScrollControlled] hands the sheet as much height as it asks for, and
      // with every source listed that is the whole window: a full-height sheet
      // has no scrim left for a tap outside, so it can only be closed from
      // inside. Cap it a gap short so there is always somewhere to tap.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height - kSheetOutsideGap,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        var showSources = false;
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            // Kotatsu-Redo's AlternativesUseCase drops NSFW sources from the
            // candidate list when "Disable NSFW" is on; the visible-rows gate
            // also carries the reader's content preferences the way its
            // source filtering does.
            final rows = ref.read(visibleSourceRowsProvider).toList();
            final accent = Theme.of(context).colorScheme.primary;
            final onAccent = Theme.of(context).colorScheme.onPrimary;
            const textColor = Colors.white;
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10),
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white38,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Row(
                      children: [
                        if (showSources)
                          IconButton(
                            icon: Icon(
                              MdiIcons.arrowLeft,
                              color: textColor,
                            ),
                            onPressed: () => setSheet(() => showSources = false),
                          ),
                        Expanded(
                          child: Text(
                            showSources ? l.altSources : l.altSortTitle,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(l.done, style: TextStyle(color: textColor)),
                        ),
                      ],
                    ),
                  ),
                  if (showSources)
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          CheckboxListTile(
                            value: _selectedSources.isEmpty,
                            onChanged: (v) => setSheet(() {
                              _selectedSources.clear();
                              _syncSearch(force: true);
                            }),
                            title: Text(
                              l.altAllSources,
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            activeColor: accent,
                            checkColor: onAccent,
                            dense: true,
                          ),
                          for (final row in rows)
                            CheckboxListTile(
                              value: _selectedSources.contains(
                                getSourceByName(row['name'] as String).id,
                              ),
                              onChanged: (v) {
                                final id = getSourceByName(
                                  row['name'] as String,
                                ).id;
                                setSheet(() {
                                  if (v == true) {
                                    _selectedSources.add(id);
                                  } else {
                                    _selectedSources.remove(id);
                                  }
                                });
                                _syncSearch(force: true);
                              },
                              title: Text(
                                row['name'] as String,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                row['language'] as String? ?? '',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                              activeColor: accent,
                            checkColor: onAccent,
                              dense: true,
                            ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildSortRow(ctx, _AltSort.best, l.altSortBest),
                            _buildSortRow(ctx, _AltSort.chapters, l.altSortMostChapters),
                            _buildSortRow(ctx, _AltSort.closest, l.altSortClosest),
                            _buildSortRow(ctx, _AltSort.priority, l.altSortPriority),
                            const SizedBox(height: 8),
                            ListTile(
                              leading: Icon(
                                MdiIcons.layersOutline,
                                color: textColor,
                              ),
                              title: Text(
                                l.altSources,
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: Icon(
                                MdiIcons.chevronRight,
                                color: _subtle,
                              ),
                              onTap: () => setSheet(() => showSources = true),
                            ),
                            CheckboxListTile(
                              value: _sameLanguage,
                              onChanged: (v) =>
                                  setSheet(() => _sameLanguage = v ?? false),
                              title: Text(
                                l.altSameLanguage,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14,
                                ),
                              ),
                              activeColor: accent,
                            checkColor: onAccent,
                              dense: true,
                            ),
                            CheckboxListTile(
                              value: _sameType,
                              onChanged: (v) =>
                                  setSheet(() => _sameType = v ?? false),
                              title: Text(
                                l.altSameType,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14,
                                ),
                              ),
                              activeColor: accent,
                            checkColor: onAccent,
                              dense: true,
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSortRow(
    BuildContext ctx,
    _AltSort value,
    String label,
  ) {
    final selected = _sort == value;
    final primary = const Color(0xFF7C4DFF);
    return ListTile(
      dense: true,
      leading: Icon(
        selected ? MdiIcons.checkboxBlankCircle : MdiIcons.radioboxBlank,
        color: selected ? primary : Colors.white38,
        size: 20,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      onTap: () {
        setState(() => _sort = value);
        Navigator.pop(ctx);
      },
    );
  }
}

class _ChapterCountRow extends StatelessWidget {
  final int total;
  final int original;

  const _ChapterCountRow({required this.total, required this.original});

  @override
  Widget build(BuildContext context) {
    final delta = original > 0 ? total - original : 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppLocalizations.of(context).chaptersCount(total),
          style: const TextStyle(
            color: _subtle,
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
        if (delta != 0) ...[
          const SizedBox(width: 6),
          Text(
            delta > 0 ? '▲ +$delta' : '▼ $delta',
            style: TextStyle(
              color: delta > 0 ? const Color(0xFF7EC87E) : const Color(0xFFD97A7A),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _SourcePill extends StatelessWidget {
  final AltSource alt;

  const _SourcePill({required this.alt});

  String _displayName(String name) {
    final stripped = name.replaceAll(RegExp(r'\s*\([^)]*\)\s*'), ' ').trim();
    return stripped.isEmpty ? name.trim() : stripped;
  }

  @override
  Widget build(BuildContext context) {
    final iconUrl = alt.source.iconUrl;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _chipBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: ColoredBox(
              color: const Color(0xFF1A1A1A),
              child: SourceIcon(
                name: alt.name,
                iconUrl: iconUrl,
                siteUrl: alt.source.websiteUrl,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              _displayName(alt.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AltCoverPlaceholder extends StatelessWidget {
  final double width;
  final double height;

  const _AltCoverPlaceholder({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF1A1A1A),
      alignment: Alignment.center,
      child: const Icon(
        MdiIcons.bookOutline,
        color: Colors.white54,
        size: 28,
      ),
    );
  }
}

class _ReplaceButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ReplaceButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = Color.alphaBlend(
      const Color(0xFF2A1A00).withValues(alpha: 0.22),
      scheme.primary,
    );
    final fg = Color.alphaBlend(Colors.white.withValues(alpha: 0.10), scheme.onPrimary);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.copy_all_rounded, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context).altReplace,
                style: TextStyle(
                  color: fg,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool selected;

  const _FilterChipButton({
    required this.child,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF141414) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: selected ? const Color(0xFF8A8A8A) : _chipBorder),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: body,
    );
  }
}