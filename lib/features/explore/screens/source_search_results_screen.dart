import 'dart:convert';
import 'dart:math';
import 'package:yomou/core/theme/amoled.dart';
import 'package:yomou/widgets/cached_manga_image.dart';
import 'package:yomou/widgets/manga_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/data/models/manga.dart';
import 'package:yomou/data/models/manga_filter.dart';
import 'package:yomou/data/models/manga_source.dart';
import 'package:yomou/features/library/screens/manga_detail_screen.dart';
import 'package:yomou/core/widgets/empty_state.dart';
import 'package:yomou/core/widgets/hide_on_scroll.dart';
import 'package:yomou/core/widgets/manga_grid_metrics.dart';
import 'package:yomou/features/library/widgets/downloaded_badge.dart';
import 'package:yomou/features/library/widgets/favorite_badge.dart';
import 'package:yomou/core/providers/incognito_provider.dart';
import 'package:yomou/core/widgets/ios/ios_menu.dart';
import 'package:yomou/core/widgets/ios/ios_sheet.dart';
import 'package:yomou/features/settings/providers/appearance_provider.dart';
import 'package:yomou/features/source_management/screens/manga_filter_sheet.dart';
import 'package:yomou/features/source_management/screens/source_settings_screen.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

class SourceSearchResultsScreen extends ConsumerStatefulWidget {
  final MangaSource source;
  final String query;
  final String? genre;

  const SourceSearchResultsScreen({
    super.key,
    required this.source,
    required this.query,
    this.genre,
  });

  @override
  ConsumerState<SourceSearchResultsScreen> createState() =>
      _SourceSearchResultsScreenState();
}

class _SourceSearchResultsScreenState
    extends ConsumerState<SourceSearchResultsScreen> {
  late final MangaSource _source = widget.source;
  String _filterQuery = '';
  List<String> _genres = [];
  String? _selectedGenre;
  bool _genrePrefixSelected = false;
  MangaFilter _filter = const MangaFilter();

  final List<Manga> _mangaList = [];
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<String> _searchHistory = [];
  bool _showHistory = false;
  bool _showSearchBar = false;
  String _listMode = 'Grid';
  int _page = 1;
  bool _hasMore = false;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _filterQuery = widget.query;
    _selectedGenre = widget.genre;
    _scrollController.addListener(_onScroll);
    _searchFocusNode.addListener(_onFocusChange);
    _loadSearchHistory();
    _loadLayoutPrefs();
    _loadGenres();
    _runSearch();
  }

  Future<void> _loadLayoutPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString('manga_grid_list_mode') ?? 'Grid';
    if (!mounted) return;
    setState(() {
      _listMode = mode;
    });
  }

  Future<void> _saveLayoutPref(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.removeListener(_onFocusChange);
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _showHistory =
          _searchFocusNode.hasFocus && _searchController.text.isEmpty;
    });
  }

  String get _historyKey => 'source_search_history_${_source.id}';

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_historyKey);
    if (saved != null && mounted) {
      setState(() => _searchHistory = List<String>.from(jsonDecode(saved)));
    }
  }

  Future<void> _saveToHistory(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    if (incognitoActive) return;
    setState(() {
      _searchHistory.remove(trimmed);
      _searchHistory.insert(0, trimmed);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(_searchHistory));
  }

  Future<void> _removeFromHistory(String query) async {
    setState(() => _searchHistory.remove(query));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(_searchHistory));
  }

  Future<void> _clearSearchHistory() async {
    setState(() => _searchHistory.clear());
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<void> _loadGenres() async {
    final tags = await SourceCache.tags(
      sourceId: _source.id,
      fetch: _source.getAvailableTags,
    );
    if (mounted) {
      setState(() => _genres = tags);
    }
  }

  Future<List<Manga>> _fetchPage(int page, {bool forceRefresh = false}) async {
    final useFilter = _filterQuery.isEmpty && _selectedGenre == null && !_filter.isDefault;
    if (_filterQuery.isNotEmpty) {
      return SourceCache.mangaList(
        sourceId: _source.id,
        kind: 'title',
        arg: _filterQuery.toLowerCase(),
        page: page,
        forceRefresh: forceRefresh,
        fetch: () => _source.searchByTitle(_filterQuery, page: page),
      );
    }
    if (useFilter) {
      return SourceCache.mangaList(
        sourceId: _source.id,
        kind: 'filter',
        arg: _filter.cacheKey,
        page: page,
        forceRefresh: forceRefresh,
        fetch: () => _source.searchWithFilter(_filter, page: page),
      );
    }
    if (_selectedGenre != null) {
      return SourceCache.mangaList(
        sourceId: _source.id,
        kind: 'tags',
        arg: _selectedGenre!.toLowerCase(),
        page: page,
        forceRefresh: forceRefresh,
        fetch: () => _source.searchMangaByTags([_selectedGenre!], page: page),
      );
    }
    return SourceCache.mangaList(
      sourceId: _source.id,
      kind: 'popular',
      page: page,
      forceRefresh: forceRefresh,
      fetch: () => _source.getPopularManga(page: page),
    );
  }

  Future<void> _refresh() async {
    final useFilter = _filterQuery.isEmpty && _selectedGenre == null && !_filter.isDefault;
    final kind = _filterQuery.isNotEmpty
        ? 'title'
        : (useFilter ? 'filter' : (_selectedGenre != null ? 'tags' : 'popular'));
    SourceCache.invalidatePrefix('${_source.id}/list/$kind/');
    await _loadGenres();
    await _runSearch(forceRefresh: true);
  }

  /// Bounds a single-page fetch so a hanging source can't stall the screen.
  Future<List<Manga>> _bounded(Future<List<Manga>> future) =>
      future.timeout(const Duration(seconds: 10), onTimeout: () => const []);

  Future<void> _runSearch({bool forceRefresh = false}) async {
    setState(() {
      _page = 1;
      _mangaList.clear();
      _hasMore = false;
      _isInitialLoading = true;
      _isLoadingMore = false;
      _error = null;
    });

    try {
      final results = await _bounded(
        _fetchPage(_page, forceRefresh: forceRefresh),
      );
      if (!mounted) return;
      setState(() {
        _mangaList.addAll(results);
        // Any page with results may have a next one. A site that serves a
        // short page (MangaRead's archive holds 12 cards) is still paginated;
        // the duplicate-id check in [_loadMore] is what detects the real end.
        _hasMore = results.isNotEmpty;
        _isInitialLoading = false;
      });
      _fillViewport();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isInitialLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _isInitialLoading || !_hasMore) return;

    setState(() => _isLoadingMore = true);
    try {
      final nextPage = _page + 1;
      final results = await _bounded(_fetchPage(nextPage));
      if (!mounted) return;

      final existingIds = _mangaList.map((m) => m.id).toSet();
      final fresh = results.where((m) => !existingIds.contains(m.id)).toList();

      setState(() {
        _page = nextPage;
        if (fresh.isEmpty) {
          // Nothing new: the source has no further pages (e.g. Manganato's
          // single-page search). Stop paginating to avoid infinite duplicates.
          _hasMore = false;
        } else {
          _mangaList.addAll(fresh);
          _hasMore = results.isNotEmpty;
        }
        _isLoadingMore = false;
      });
      _fillViewport();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

  /// Fetches the next page while the results still fit the window, so a short
  /// page (12 cards) is not mistaken for the whole catalogue on a wide screen
  /// where there is nothing to scroll.
  void _fillViewport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isInitialLoading || _isLoadingMore || !_hasMore) return;
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      // Less than a screenful left to scroll: fetch the next page now rather
      // than waiting for a drag that may be only a few pixels deep.
      if (position.maxScrollExtent < position.viewportDimension * 2) _loadMore();
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  void _clearSearchQuery() {
    setState(() {
      _filterQuery = '';
      _showHistory = false;
      _searchController.clear();
      _showSearchBar = false;
    });
    _runSearch();
  }

  void _openManga(Manga manga) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MangaDetailScreen(
          mangaId: manga.id,
          title: manga.title,
          imageUrl: manga.coverUrl,
          sourceId: manga.sourceId,
          heroTag: mangaCoverHeroTag(
            sourceId: manga.sourceId,
            mangaId: manga.id,
          ),
        ),
      ),
    );
  }

  void _openRandomManga() {
    if (_mangaList.isEmpty) return;
    final random = Random();
    final randomManga = _mangaList[random.nextInt(_mangaList.length)];
    _openManga(randomManga);
  }

  void _submitSearch(String value) {
    final query = value.trim();
    if (query.isEmpty) return;
    _searchFocusNode.unfocus();
    setState(() {
      _filterQuery = query;
      _showHistory = false;
      _showSearchBar = false;
      _searchController.clear();
    });
    _saveToHistory(query);
    _runSearch();
  }

  Future<void> _openFilterSheet() async {
    final result = await showMangaFilterSheet(
      context,
      initial: _filter,
      tags: _genres,
      presetsKey: 'source_presets_${_source.id}',
      onSave: (filter) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('source_filter_${_source.id}', jsonEncode(filter.toJson()));
      },
    );
    if (result == null) return;
    setState(() {
      _filter = result;
      _selectedGenre = null;
      _genrePrefixSelected = false;
    });
    _runSearch();
  }

  Future<void> _showSourceMenu() async {
    final l = AppLocalizations.of(context);
    await showIosMenuPanel<void>(
      context,
      children: [
        IosMenuRow(
          icon: MdiIcons.filterOutline,
          label: l.sourceFilter,
          onTap: () {
            Navigator.pop(context);
            _openFilterSheet();
          },
        ),
        IosMenuRow(
          icon: MdiIcons.formatListBulleted,
          label: l.sourceListOptions,
          onTap: () {
            Navigator.pop(context);
            _showListOptionsSheet();
          },
        ),
        IosMenuRow(
          icon: MdiIcons.cogOutline,
          label: l.settings,
          onTap: () {
            Navigator.pop(context);
            _openSourceSettings();
          },
        ),
      ],
    );
  }

  void _openSourceSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SourceSettingsScreen(
          sourceId: _source.id,
          sourceName: _source.name,
        ),
      ),
    );
  }

  void _showListOptionsSheet() {
    showIosSheet(
      context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            final l = AppLocalizations.of(context);
            return Consumer(
              builder: (context, ref, _) {
                final gridSize = ref.watch(appearanceSettingsProvider).gridSize;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.sourceListMode,
                        style: TextStyle(
                          color: dark ? Colors.white70 : const Color(0xFF49454F),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: dark ? Colors.white24 : Colors.black12,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            _buildSegmentTab('List', MdiIcons.viewListOutline, setSheetState),
                            const SizedBox(width: 8),
                            _buildSegmentTab('Grid', MdiIcons.viewGridOutline, setSheetState),
                          ],
                        ),
                      ),
                      if (_listMode == 'Grid') ...[
                        const SizedBox(height: 24),
                        Text(
                          l.appearanceGridSize(gridSize.round()),
                          style: TextStyle(
                            color: dark ? Colors.white70 : const Color(0xFF49454F),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: gridSize,
                          min: kMangaGridSizeMin.toDouble(),
                          max: kMangaGridSizeMax.toDouble(),
                          divisions: kMangaGridSizeDivisions,
                          onChanged: (value) {
                            ref.read(appearanceSettingsProvider.notifier).setGridSize(value);
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSegmentTab(String mode, IconData icon, StateSetter setSheetState) {
    final isSelected = _listMode == mode;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = dark ? const Color(0xFF6B6F76) : Theme.of(context).colorScheme.primary;
    final fg = isSelected ? Colors.white : (dark ? Colors.white : const Color(0xFF1C1B1F));
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setSheetState(() => _listMode = mode);
          setState(() {});
          _saveLayoutPref('manga_grid_list_mode', mode);
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? selectedBg : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: fg, size: 20),
              const SizedBox(height: 2),
              Text(
                mode == 'Grid' ? AppLocalizations.of(context).listModeGrid : AppLocalizations.of(context).listModeList,
                style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(MdiIcons.arrowLeft, color: Colors.white),
          onPressed: () {
            if (_showSearchBar) {
              setState(() {
                _showSearchBar = false;
                _showHistory = false;
                _searchController.clear();
              });
              _searchFocusNode.unfocus();
              return;
            }
            Navigator.pop(context);
          },
        ),
        title: _showSearchBar
            ? TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
                cursorColor: Colors.white,
                textInputAction: TextInputAction.search,
                onSubmitted: _submitSearch,
                onChanged: (value) {
                  setState(() {
                    _showHistory = _searchFocusNode.hasFocus && value.isEmpty;
                  });
                },
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context).searchThisSource,
                  hintStyle: const TextStyle(color: Colors.white54, fontSize: 16),
                  border: InputBorder.none,
                  isDense: true,
                ),
              )
            : Text(
                widget.source.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w500),
              ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: Icon(_showSearchBar ? MdiIcons.close : MdiIcons.magnify, color: Colors.white),
            onPressed: () {
              setState(() {
                _showSearchBar = !_showSearchBar;
                if (_showSearchBar) {
                  // Prefill with the active query (e.g. when opened via "Show all")
                  // so the inline search shows the current filter query.
                  if (_filterQuery.isNotEmpty && _searchController.text.isEmpty) {
                    _searchController.text = _filterQuery;
                    _searchController.selection = TextSelection.collapsed(offset: _filterQuery.length);
                  }
                  _showHistory = _searchHistory.isNotEmpty && _searchController.text.isEmpty;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _searchFocusNode.requestFocus();
                  });
                } else {
                  _searchFocusNode.unfocus();
                  _showHistory = false;
                  _searchController.clear();
                }
              });
            },
          ),
          if (!_showSearchBar)
            IconButton(
              tooltip: AppLocalizations.of(context).randomMangaTooltip,
              icon: const Icon(Icons.casino_outlined, color: Colors.white),
              onPressed: _openRandomManga,
            ),
          if (!_showSearchBar)
            IconButton(
              tooltip: 'More options',
              icon: const Icon(MdiIcons.dotsVertical, color: Colors.white),
              onPressed: _showSourceMenu,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: HideOnScroll(
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_showSearchBar)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.source.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w500),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {},
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(MdiIcons.sort, size: 16, color: accent),
                            const SizedBox(width: 6),
                            Text('Updated', style: TextStyle(color: accent, fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_showSearchBar && _showHistory && _searchHistory.isNotEmpty)
              _buildRecentSearches(true),
          ],
        ),
        body: _buildResults(),
      ),
    );
  }

  Widget _buildRecentSearches(bool dark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent',
                style: TextStyle(
                  color: dark ? Colors.white70 : Colors.black45,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              GestureDetector(
                onTap: _clearSearchHistory,
                child: Text(
                  'Clear all',
                  style: TextStyle(
                    color: dark ? Colors.white54 : Colors.black38,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _searchHistory.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final query = _searchHistory[index];
              return Dismissible(
                key: ValueKey(query),
                onDismissed: (_) => _removeFromHistory(query),
                child: GestureDetector(
                  onTap: () {
                    _searchController.text = query;
                    _submitSearch(query);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: dark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.black.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          MdiIcons.history,
                          size: 14,
                          color:
                              dark ? Colors.white54 : Colors.black38,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          query,
                          style: TextStyle(
                            color: dark
                                ? Colors.white
                                : const Color(0xFF1C1B1F),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  void _showGenreSheet(bool dark) {
    final accent = Theme.of(context).colorScheme.primary;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: amoled(context, 0xFF1B201B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
                ListTile(
                  dense: true,
                  title: const Text('All', style: TextStyle(color: Color(0xFFECECEC), fontSize: 14)),
                  trailing: _selectedGenre == null ? Icon(MdiIcons.check, color: accent) : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _selectedGenre = null);
                    _runSearch();
                  },
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _genres.length,
                    itemBuilder: (context, i) {
                      final g = _genres[i];
                      final selected = _selectedGenre == g;
                      return ListTile(
                        dense: true,
                        title: Text(g, style: const TextStyle(color: Color(0xFFECECEC), fontSize: 14)),
                        trailing: selected ? Icon(MdiIcons.check, color: accent) : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() => _selectedGenre = g);
                          _runSearch();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChips() {
    final accent = Theme.of(context).colorScheme.primary;
    final onAccent = Theme.of(context).colorScheme.onPrimary;
    final chips = <Widget>[];

    // Active search query chip (tap X to clear). Hidden while inline search is
    // active because the query is shown/editable in the app bar search field.
    if (_filterQuery.isNotEmpty && !_showSearchBar) {
      final query = _filterQuery;
      chips.add(
        GestureDetector(
          onTap: _clearSearchQuery,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 240),
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: accent.withValues(alpha: 0.7)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(MdiIcons.magnify, size: 15, color: accent),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    query,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFECECEC),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(MdiIcons.close, size: 15, color: accent),
              ],
            ),
          ),
        ),
      );
    }

    // Genre chip.
    final genreLabel = _selectedGenre ?? 'Genres';
    final genreActive = _genrePrefixSelected || _selectedGenre != null;
    chips.add(
      GestureDetector(
        onTap: () {
          if (_genres.isNotEmpty) {
            _showGenreSheet(true);
          } else {
            setState(() => _genrePrefixSelected = !_genrePrefixSelected);
          }
        },
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: genreActive ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: genreActive ? accent : const Color(0xFF555555)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(MdiIcons.tune, size: 15, color: genreActive ? onAccent : const Color(0xFFE0E0E0)),
              const SizedBox(width: 6),
              Text(
                genreLabel,
                style: TextStyle(
                  color: genreActive ? onAccent : const Color(0xFFE0E0E0),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: SizedBox(
        height: 32,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: chips.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => chips[i],
        ),
      ),
    );
  }

  Widget _buildResults() {
    final gridSize = ref.watch(appearanceSettingsProvider).gridSize;

    if (_isInitialLoading && _mangaList.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Colors.white70));
    }

    if (_error != null && _mangaList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Failed to load results', style: TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 8),
            Text(_error ?? '', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
      );
    }

    if (_mangaList.isEmpty) {
      return EmptyState(
        icon: MdiIcons.magnify,
        title: AppLocalizations.of(context).noResultsFound,
        subtitle: AppLocalizations.of(context).tryDifferentSearch,
      );
    }

    return RefreshIndicator(
      color: Colors.white,
      backgroundColor: const Color(0xFF1A1A1A),
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildFilterChips()),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          if (_listMode == 'List')
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverList.builder(
                itemCount: _mangaList.length,
                itemBuilder: (context, index) => _buildListRow(context, _mangaList[index]),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.crossAxisExtent;
                  const crossAxisSpacing = 12.0;
                  const mainAxisSpacing = 16.0;
                  final columns = mangaGridColumns(
                    context,
                    gridSize: gridSize,
                    availableWidth: width,
                    horizontalPadding: 0,
                    crossSpacing: crossAxisSpacing,
                  );
                  final fontSize = mangaCardTitleFontSize(columns);
                  return SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      childAspectRatio: mangaCellAspectRatio(
                        context,
                        columns: columns,
                        titleFontSize: fontSize,
                        availableWidth: width,
                        horizontalPadding: 0,
                        crossSpacing: crossAxisSpacing,
                        titleGap: 6,
                        titleLineHeight: 1.2,
                      ),
                      crossAxisSpacing: crossAxisSpacing,
                      mainAxisSpacing: mainAxisSpacing,
                    ),
                    itemCount: _mangaList.length,
                    itemBuilder: (context, index) => _buildCard(context, _mangaList[index], fontSize),
                  );
                },
              ),
            ),
          if (_isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70))),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildListRow(BuildContext context, Manga item) {
    return InkWell(
      onTap: () => _openManga(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 52,
                height: 76,
                child: CachedMangaImage(
                  imageUrl: item.coverUrl,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Container(
                    color: const Color(0xFF1A1A1A),
                    alignment: Alignment.center,
                    child: const Icon(MdiIcons.bookOpenVariant, color: Colors.white38, size: 20),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(MdiIcons.chevronRight, size: 20, color: Colors.white24),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, Manga item, double titleFontSize) {
    return GestureDetector(
      onTap: () => _openManga(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MangaCoverHero(
                  tag: mangaCoverHeroTag(
                    sourceId: item.sourceId,
                    mangaId: item.id,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedMangaImage(
                      imageUrl: item.coverUrl,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        color: const Color(0xFF1A1A1A),
                        alignment: Alignment.center,
                        child: const Icon(MdiIcons.bookOpenVariant, color: Colors.white38, size: 28),
                      ),
                    ),
                  ),
                ),
                DownloadedMangaBadge(mangaId: item.id),
                FavoriteBadge(mangaId: item.id),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: const Color(0xFFE0E0E0),
              fontSize: titleFontSize,
              fontWeight: FontWeight.w400,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
