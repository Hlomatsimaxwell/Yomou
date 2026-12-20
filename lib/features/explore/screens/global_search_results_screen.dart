import 'package:yomou/widgets/cached_manga_image.dart';
import 'package:yomou/widgets/manga_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/core/database/database_helper.dart';
import 'package:yomou/core/theme/amoled.dart';
import 'package:yomou/data/models/manga.dart';
import 'package:yomou/data/providers/sources_provider.dart';
import 'package:yomou/features/explore/providers/search_provider.dart';
import 'package:yomou/core/widgets/empty_state.dart';
import 'package:yomou/features/explore/screens/source_search_results_screen.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';
import 'package:yomou/features/library/screens/manga_detail_screen.dart';
import 'package:yomou/features/library/widgets/downloaded_badge.dart';
import 'package:yomou/features/library/widgets/favorite_badge.dart';

class GlobalSearchResultsScreen extends ConsumerStatefulWidget {
  final String searchQuery;

  const GlobalSearchResultsScreen({super.key, required this.searchQuery});

  @override
  ConsumerState<GlobalSearchResultsScreen> createState() =>
      _GlobalSearchResultsScreenState();
}

enum _SearchMode { simple, name, author, genre }

class _GlobalSearchResultsScreenState
    extends ConsumerState<GlobalSearchResultsScreen> {
  late TextEditingController _searchController;
  late String _activeQuery;
  static const String _hideEmptyPrefKey = 'global_search_hide_empty_sources';
  bool _showFailedSources = false; // false => hide empty sources
  bool _pinnedOnly = false;
  _SearchMode _mode = _SearchMode.simple;
  List<Map<String, dynamic>> _historyMatches = const [];
  List<Map<String, dynamic>> _favoriteMatches = const [];

  @override
  void initState() {
    super.initState();
    _activeQuery = widget.searchQuery;
    _searchController = TextEditingController(text: _activeQuery);
    _loadFilterPrefs();
    _refreshLocalMatches();
  }

  Future<void> _loadFilterPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final hideEmpty = prefs.getBool(_hideEmptyPrefKey) ?? true;
    if (!mounted) return;
    setState(() {
      _showFailedSources = !hideEmpty;
    });
  }

  Future<void> _setHideEmptySources(bool hideEmpty) async {
    setState(() {
      _showFailedSources = !hideEmpty;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hideEmptyPrefKey, hideEmpty);
  }

  Future<void> _refreshLocalMatches() async {
    final q = _activeQuery.trim().toLowerCase();
    if (q.isEmpty) {
      if (!mounted) return;
      setState(() {
        _historyMatches = const [];
        _favoriteMatches = const [];
      });
      return;
    }
    final db = DatabaseHelper.instance;
    final history = await db.getHistory();
    final favs = await db.getFavorites();
    bool matches(Map<String, dynamic> row) {
      final title = (row['title'] as String? ?? '').toLowerCase();
      final author = (row['author'] as String? ?? '').toLowerCase();
      return switch (_mode) {
        _SearchMode.simple => title.contains(q) || author.contains(q),
        _SearchMode.name => title.contains(q),
        _SearchMode.author => author.contains(q),
        _SearchMode.genre => title.contains(q) || author.contains(q),
      };
    }
    if (!mounted) return;
    setState(() {
      _historyMatches = history.where(matches).take(20).toList();
      _favoriteMatches = favs.where(matches).take(20).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _activeQuery = query);
    _refreshLocalMatches();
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

  void _openShowAll(SourceSearchResult result) {
    final source =
        getSourceBySourceId(result.sourceId) ??
        getSourceByName(result.sourceName);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SourceSearchResultsScreen(source: source, query: _activeQuery),
      ),
    );
  }

  Future<void> _refresh() async {
    final sources = resolveActiveSources(ref.read(visibleSourceRowsProvider));
    for (final source in sources) {
      SourceCache.invalidatePrefix('${source.id}/list/');
    }
    ref.invalidate(globalSearchProvider(_activeQuery));
    await ref.read(globalSearchProvider(_activeQuery).future);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final resultsAsync = ref.watch(globalSearchProvider(_activeQuery));

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: RefreshIndicator(
        color: Colors.white,
        backgroundColor: const Color(0xFF1A1A1A),
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildSearchSliverBar(dark),
            ...resultsAsync.when(
              loading: () => const [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppLocalizations.of(context).failedToSearch,
                          style: TextStyle(
                            color:
                                dark ? Colors.white70 : const Color(0xFF49454F),
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            e.toString(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color:
                                  dark ? Colors.white38 : Colors.black38,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              data: (results) => _buildResultSlivers(results, dark),
            ),
          ],
        ),
      ),
    );
  }

  // Floating app bar that hides while scrolling down and snaps back on the
  // tiniest upward scroll, keeping the search field out of the way while the
  // user browses results.
  Widget _buildSearchSliverBar(bool dark) {
    return SliverAppBar(
      floating: true,
      snap: true,
      backgroundColor: const Color(0xFF000000),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(MdiIcons.arrowLeft, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _searchController,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
            cursorColor: Colors.white,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) => _submitSearch(),
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context).searchEllipsis,
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 16),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Search results',
            style: TextStyle(
              color: Color(0xFF9E9E9E),
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      actions: [
        if (_searchController.text.isNotEmpty)
          IconButton(
            tooltip: AppLocalizations.of(context).filterCancel,
            icon: const Icon(MdiIcons.close, color: Colors.white),
            onPressed: () {
              _searchController.clear();
              setState(() {});
            },
          ),
        IconButton(
          tooltip: 'Search filters',
          icon: const Icon(MdiIcons.filterOutline, color: Colors.white),
          onPressed: _showFilterSheet,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  void _showFilterSheet() {
    final accent = Theme.of(context).colorScheme.primary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: dark ? amoled(context, 0xFF1B201B) : Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final textColor = Theme.of(context).colorScheme.onSurface;
            final muted = Theme.of(context).colorScheme.onSurfaceVariant;
            Widget radio(String label, _SearchMode value) {
              final selected = _mode == value;
              return ListTile(
                dense: true,
                title: Text(label, style: TextStyle(color: textColor, fontSize: 14)),
                trailing: Icon(
                  selected ? MdiIcons.radioboxMarked : MdiIcons.radioboxBlank,
                  size: 20,
                  color: selected ? accent : muted,
                ),
                onTap: () {
                  setState(() {
                    _mode = value;
                    _refreshLocalMatches();
                  });
                  setSheet(() {});
                },
              );
            }
            Widget check(String label, bool selected, VoidCallback onTap) {
              return ListTile(
                dense: true,
                title: Text(label, style: TextStyle(color: textColor, fontSize: 14)),
                trailing: Icon(
                  selected ? MdiIcons.checkboxMarked : MdiIcons.checkboxBlankOutline,
                  size: 20,
                  color: selected ? accent : muted,
                ),
                onTap: () {
                  onTap();
                  setSheet(() {});
                },
              );
            }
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
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    radio('Simple', _SearchMode.simple),
                    radio('Name', _SearchMode.name),
                    radio('Author', _SearchMode.author),
                    radio('Genre', _SearchMode.genre),
                    Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4)),
                    check('Pinned sources only', _pinnedOnly, () => setState(() => _pinnedOnly = !_pinnedOnly)),
                    check('Hide empty sources', !_showFailedSources, () => _setHideEmptySources(_showFailedSources)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildResultSlivers(
    List<SourceSearchResult> results,
    bool dark,
  ) {
    final rows = ref.read(visibleSourceRowsProvider);
    final pinnedNames = rows
        .where((r) => r['isPinned'] == true)
        .map((r) => (r['name'] as String? ?? '').toLowerCase())
        .toSet();

    var visible = _showFailedSources
        ? results
        : results.where((r) => r.hasResults && !r.hasError).toList();
    if (_pinnedOnly) {
      visible = visible
          .where((r) => pinnedNames.contains(r.sourceName.toLowerCase()))
          .toList();
    }

    final showLocal = _mode != _SearchMode.author && _mode != _SearchMode.genre;
    final hasLocal = showLocal && (_historyMatches.isNotEmpty || _favoriteMatches.isNotEmpty);

    if (visible.isEmpty && !hasLocal) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: MdiIcons.magnify,
            title: AppLocalizations.of(context).noResultsFound,
            subtitle: AppLocalizations.of(context).tryDifferentSearch,
          ),
        ),
      ];
    }

    return [
      SliverToBoxAdapter(child: _buildTypeFilterRow()),
      if (hasLocal && _historyMatches.isNotEmpty)
        SliverToBoxAdapter(
          child: _buildLocalSection(
            title: 'History',
            rows: _historyMatches,
            icon: MdiIcons.history,
          ),
        ),
      if (hasLocal && _favoriteMatches.isNotEmpty)
        SliverToBoxAdapter(
          child: _buildLocalSection(
            title: 'Favorites',
            rows: _favoriteMatches,
            icon: MdiIcons.heart,
            isFavorites: true,
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.only(top: 4, bottom: 40),
        sliver: SliverList.builder(
          itemCount: visible.length,
          itemBuilder: (context, index) =>
              _buildSourceSection(visible[index]),
        ),
      ),
    ];
  }

  Widget _buildTypeFilterRow() {
    final selected = ref.watch(globalSearchContentTypeProvider);
    final scheme = Theme.of(context).colorScheme;
    const types = [
      (SourceContentType.all, 'All'),
      (SourceContentType.manga, 'Manga'),
      (SourceContentType.manhwa, 'Manhwa'),
      (SourceContentType.novels, 'Novels'),
      (SourceContentType.manhua, 'Manhua'),
    ];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: types.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final type = types[i].$1;
          final label = types[i].$2;
          final isSelected = selected == type;
          return Material(
            color: isSelected ? scheme.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                ref.read(globalSearchContentTypeProvider.notifier).state = type;
                _submitSearch();
                setState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: isSelected ? null : Border.all(color: const Color(0xFF555555)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected) ...[
                      Icon(MdiIcons.check, size: 14, color: scheme.onPrimaryContainer),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        color: isSelected ? scheme.onPrimaryContainer : const Color(0xFFE0E0E0),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }


  Widget _buildLocalSection({
    required String title,
    required List<Map<String, dynamic>> rows,
    required IconData icon,
    bool isFavorites = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Icon(icon, size: 14, color: const Color(0xFFE0E0E0)),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 190,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final row = rows[index];
              final mangaId = row['mangaId'] as String? ?? '';
              final titleText = row['title'] as String? ?? '';
              final cover = row['coverUrl'] as String? ?? '';
              final sourceId = row['sourceId'] as String?;
              final total = (row['totalChapters'] as num?)?.toInt() ?? 0;
              final lastRead = (row['lastReadChapter'] as num?)?.toInt() ?? -1;
              final progress = (total > 0 && lastRead >= 0)
                  ? ((lastRead + 1) / total).clamp(0.0, 1.0)
                  : 0.0;
              final percent = (progress * 100).round();
              return GestureDetector(
                onTap: () {
                  if (mangaId.isEmpty) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MangaDetailScreen(
                        mangaId: mangaId,
                        title: titleText,
                        imageUrl: cover,
                        sourceId: sourceId,
                        heroTag: mangaCoverHeroTag(
                          sourceId: sourceId,
                          mangaId: mangaId,
                        ),
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 104,
                  margin: const EdgeInsets.only(right: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedMangaImage(
                              imageUrl: cover,
                              height: 148,
                              width: 104,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => Container(
                                color: const Color(0xFF1A1A1A),
                                height: 148,
                                width: 104,
                                alignment: Alignment.center,
                                child: const Icon(MdiIcons.bookOpenVariant, color: Colors.white38),
                              ),
                            ),
                          ),
                          if (isFavorites)
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: Color(0xCC2A2A2A),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(MdiIcons.heart, size: 12, color: Color(0xFFE57373)),
                              ),
                            )
                          else if (total > 0 && lastRead >= 0)
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xCC2A2A2A),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${(total - (lastRead + 1)).clamp(0, 999)}',
                                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          if (total > 0 && lastRead >= 0)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: SizedBox(
                                width: 28,
                                height: 28,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CircularProgressIndicator(
                                      value: progress,
                                      strokeWidth: 2,
                                      backgroundColor: Colors.white24,
                                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF8FD18E)),
                                    ),
                                    Container(
                                      width: 24,
                                      height: 24,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: Color(0xCC1A1A1A),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '$percent%',
                                        style: const TextStyle(
                                          color: Color(0xFFBFE8BE),
                                          fontSize: 7,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        titleText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFE0E0E0),
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  Widget _buildSourceSection(SourceSearchResult result) {
    final accent = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  result.sourceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE0E0E0),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _openShowAll(result),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'Show all',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (result.hasResults)
          _buildResultRow(result.manga)
        else
          _buildFailedRow(result),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildResultRow(List<Manga> manga) {
    return SizedBox(
      height: 194,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: manga.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = manga[index];
          return GestureDetector(
            onTap: () => _openManga(item),
            child: SizedBox(
              width: 104,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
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
                            height: 148,
                            width: 104,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => Container(
                              color: const Color(0xFF1A1A1A),
                              height: 148,
                              width: 104,
                              alignment: Alignment.center,
                              child: const Icon(
                                MdiIcons.bookOpenVariant,
                                color: Colors.white38,
                              ),
                            ),
                          ),
                        ),
                      ),
                      DownloadedMangaBadge(
                        mangaId: item.id,
                        size: 20,
                        iconSize: 12,
                      ),
                      FavoriteBadge(mangaId: item.id, size: 20, iconSize: 12),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFE0E0E0),
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFailedRow(SourceSearchResult result) {
    final message = result.hasError
        ? (result.errorMessage ?? AppLocalizations.of(context).sourceFailed)
        : AppLocalizations.of(context).contentNotFoundRemoved;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFF28B82), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFBDBDBD),
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
