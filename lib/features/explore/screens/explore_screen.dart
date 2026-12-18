import 'package:flutter/material.dart';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:yomou/core/database/source_cache.dart';
import 'package:yomou/core/theme/amoled.dart';
import 'package:yomou/core/widgets/ios/ios_menu.dart';
import 'package:yomou/core/widgets/ios/ios_press.dart';
import 'package:yomou/core/widgets/ios/ios_toast.dart';
import 'package:yomou/core/widgets/tab_header.dart';
import 'package:yomou/widgets/material_symbol.dart';
import 'package:yomou/core/widgets/responsive.dart' show usesWideLayout;
import 'package:yomou/core/widgets/manga_grid_metrics.dart';
import 'package:yomou/core/widgets/search_bar.dart';
import 'package:yomou/core/widgets/yomou_chip.dart';
import 'package:yomou/data/models/manga.dart';
import 'package:yomou/features/explore/screens/global_search_screen.dart';
import 'package:yomou/features/explore/providers/search_provider.dart';
import 'package:yomou/features/explore/widgets/featured_carousel.dart';
import 'package:yomou/features/library/screens/bookmarks_screen.dart';
import 'package:yomou/features/library/screens/downloads_screen.dart';
import 'package:yomou/features/settings/screens/storage_settings_screen.dart';
import 'package:yomou/features/library/screens/manga_detail_screen.dart';
import 'package:yomou/features/content_preferences/screens/source_presets_list_screen.dart';
import 'package:yomou/features/content_preferences/providers/source_presets_provider.dart';
import 'package:yomou/features/settings/screens/settings_screen.dart';
import 'package:yomou/features/source_management/screens/manga_grid_screen.dart';
import 'package:yomou/data/providers/sources_provider.dart';
import 'package:yomou/features/settings/providers/cache_settings_provider.dart';
import 'package:yomou/features/suggestions/providers/suggestions_provider.dart';
import 'package:yomou/core/theme/layout.dart';
import 'package:yomou/core/providers/incognito_provider.dart';
import 'package:yomou/core/providers/selection_provider.dart';
import 'package:yomou/features/source_management/screens/source_settings_screen.dart';
import 'package:yomou/core/widgets/ios/ios_nav_bar.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';
import 'package:yomou/widgets/source_icon.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  bool _loadingRandom = false;
  SourceContentType _sourceType = SourceContentType.all;

  final Set<String> _selectedSourceNames = {};
  bool get _isSelecting => _selectedSourceNames.isNotEmpty;

  final List<Map<String, dynamic>> _quickButtons = [
    {'icon': MdiIcons.sd, 'labelKey': 'storage', 'type': 'storage'},
    {
      'icon': MdiIcons.bookmarkOutline,
      'labelKey': 'bookmarks',
      'type': 'bookmarks',
    },
    {'icon': Icons.casino_outlined, 'labelKey': 'random', 'type': 'random'},
    {
      'icon': MdiIcons.downloadOutline,
      'labelKey': 'downloads',
      'type': 'downloads',
    },
  ];

  String _quickLabel(String key) {
    final l = AppLocalizations.of(context);
    return switch (key) {
      'storage' => l.exploreLocalStorage,
      'bookmarks' => l.bookmarksTitle,
      'random' => l.exploreRandom,
      _ => l.downloads,
    };
  }

  void _enterSelection(String name) {
    setState(() => _selectedSourceNames.add(name));
    ref.read(selectionActiveProvider.notifier).state = true;
  }

  void _toggleSelect(String name) {
    setState(() {
      if (!_selectedSourceNames.remove(name)) {
        _selectedSourceNames.add(name);
      }
    });
    ref.read(selectionActiveProvider.notifier).state = _selectedSourceNames.isNotEmpty;
  }

  void _exitSelection() {
    if (!_isSelecting) return;
    setState(_selectedSourceNames.clear);
    ref.read(selectionActiveProvider.notifier).state = false;
  }

  bool get _allSelectedPinned {
    if (_selectedSourceNames.isEmpty) return false;
    final sources = ref.read(sortedSourceRowsProvider);
    for (final name in _selectedSourceNames) {
      final row = sources.firstWhere(
        (s) => s['name'] == name,
        orElse: () => const <String, dynamic>{},
      );
      if (row['isPinned'] != true) return false;
    }
    return true;
  }

  bool get _allSelectedUnpinned {
    if (_selectedSourceNames.isEmpty) return false;
    final sources = ref.read(sortedSourceRowsProvider);
    for (final name in _selectedSourceNames) {
      final row = sources.firstWhere(
        (s) => s['name'] == name,
        orElse: () => const <String, dynamic>{},
      );
      if (row['isPinned'] == true) return false;
    }
    return true;
  }

  bool get _mixedSelection {
    if (_selectedSourceNames.isEmpty) return false;
    return !_allSelectedPinned && !_allSelectedUnpinned;
  }

  void _pinSelected({required bool pin}) {
    for (final name in _selectedSourceNames) {
      final sources = ref.read(sortedSourceRowsProvider);
      final row = sources.firstWhere(
        (s) => s['name'] == name,
        orElse: () => const <String, dynamic>{},
      );
      final isPinned = row['isPinned'] == true;
      if (isPinned != pin) {
        ref.read(sourcesProvider.notifier).togglePin(name);
      }
    }
    _exitSelection();
  }

  void _openSettingsForSelected() {
    if (_selectedSourceNames.length != 1) return;
    final name = _selectedSourceNames.first;
    final src = getSourceByName(name);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SourceSettingsScreen(
          sourceId: src.id,
          sourceName: name,
        ),
      ),
    );
    _exitSelection();
  }

  Widget _buildSelectionBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    final barBg = Color.alphaBlend(
      cs.primary.withValues(alpha: 0.08),
      cs.surface,
    );
    final fg = cs.onSurface;
    final actionFg = cs.onSurface.withValues(alpha: 0.6);
    final showLabels = MediaQuery.of(context).size.width > 600;
    final single = _selectedSourceNames.length == 1;
    final allPinned = _allSelectedPinned;
    final allUnpinned = _allSelectedUnpinned;
    final mixed = _mixedSelection;

    Widget navAction(Widget icon, VoidCallback onTap, {String? label}) {
      return Center(
        child: AppPress(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: showLabels && label != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon,
                      const SizedBox(width: 6),
                      Text(
                        label.toUpperCase(),
                        style: TextStyle(
                          color: actionFg,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  )
                : icon,
          ),
        ),
      );
    }

    final actions = <Widget>[];
    if (!mixed) {
      if (allPinned) {
        actions.add(navAction(
          Icon(MdiIcons.pinOff, color: actionFg, size: 22),
          () => _pinSelected(pin: false),
          label: 'Unpin',
        ));
      } else if (allUnpinned) {
        actions.add(navAction(
          Icon(MdiIcons.pin, color: actionFg, size: 22),
          () => _pinSelected(pin: true),
          label: 'Pin',
        ));
      }
    }
    if (single && !mixed) {
      actions.add(navAction(
        Icon(MdiIcons.cogOutline, color: actionFg, size: 22),
        _openSettingsForSelected,
        label: l.settings,
      ));
    }

    return Container(
      color: barBg,
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: IosNavBar(
        showBack: false,
        flat: true,
        safeArea: false,
        height: 64,
        leading: navAction(
          Icon(MdiIcons.close, color: actionFg, size: 22),
          _exitSelection,
        ),
        titleWidget: Text(
          '${_selectedSourceNames.length}',
          style: TextStyle(
            color: fg,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: actions.isEmpty
            ? [
                // Mixed selection: no available action; keep an empty bar.
              ]
            : actions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sources = ref.watch(sortedSourceRowsProvider);
    final showInGrid = ref.watch(showSourcesInGridProvider);
    final enabledSources = sources
        .where(isSourceEnabled)
        .where((s) => sourceRowMatchesContentType(s, _sourceType))
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: TabHeader(
        mode: usesWideLayout(context)
            ? TabHeaderMode.fixed
            : TabHeaderMode.collapsing,
        title: AppLocalizations.of(context).explore,
        leading: _isSelecting ? _buildSelectionBar(context) : null,
        searchBar: _isSelecting ? const SizedBox.shrink() : _buildSearchBar(),
        body: RefreshIndicator(
          onRefresh: _refresh,
          // Slivers, not a Column inside a scroll view: the sources wall is
          // long (a row and a network icon per source) and a Column builds and
          // decodes all of it up front. A sliver only builds what is on
          // screen, so opening Explore and scrolling it cost the visible rows
          // rather than the whole catalogue.
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              SliverToBoxAdapter(child: _buildSourceTypeChips()),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(child: _buildQuickButtonsGrid()),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
              const SliverToBoxAdapter(child: FeaturedCarousel()),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
              SliverToBoxAdapter(child: _buildPresetSection()),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  AppLocalizations.of(context).mangaSources,
                  actionLabel: AppLocalizations.of(context).exploreManage,
                  actionColor: Theme.of(context).colorScheme.primary,
                  onMorePressed: () {
                    openManageSources(context);
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              showInGrid
                  ? _buildSourcesGrid(enabledSources)
                  : _buildSourcesList(enabledSources),
              SliverToBoxAdapter(
                child: SizedBox(height: bottomBarClearance(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return YomouSearchBar.tappable(
      hintText: AppLocalizations.of(context).searchManga,
      trailing: AppSheetPress(
        onTap: () async {
          final action = await showIosMenuPanel<String>(
            context,
            children: [
              IosMenuRow(
                icon: MdiIcons.viewGridOutline,
                label: AppLocalizations.of(context).presetsTitle,
                onTap: () => Navigator.pop(context, 'presets'),
              ),
              const IosMenuDivider(),
              IosMenuRow(
                icon: MdiIcons.tune,
                label: AppLocalizations.of(context).manageSources,
                onTap: () => Navigator.pop(context, 'manage'),
              ),
              const IosMenuDivider(),
              Consumer(
                builder: (context, ref, _) => MenuToggleRow(
                  label: AppLocalizations.of(context).incognitoMode,
                  value: ref.watch(incognitoProvider),
                  onChanged: (v) =>
                      ref.read(incognitoProvider.notifier).set(v),
                ),
              ),
              const IosMenuDivider(),
              IosMenuRow(
                icon: MdiIcons.cogOutline,
                label: AppLocalizations.of(context).settings,
                onTap: () => Navigator.pop(context, 'settings'),
              ),
            ],
          );
          // The sheet had to await a tap, and this screen is free to be
          // gone by the time it returns. Pushing on a dead context throws.
          if (!mounted) return;
          if (action == 'presets') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SourcePresetsListScreen(),
              ),
            );
          } else if (action == 'manage') {
            openManageSources(context);
          } else if (action == 'settings') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            MdiIcons.dotsVertical,
            color: dark ? Colors.white70 : Colors.black54,
            size: 22,
          ),
        ),
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const GlobalSearchScreen()),
        );
      },
    );
  }


  Widget _buildSourceTypeChips() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final type in SourceContentType.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: _sourceType == type,
                label: Text(type.label),
                onSelected: (_) => setState(() => _sourceType = type),
                selectedColor: dark ? Colors.white : Theme.of(context).colorScheme.primary,
                labelStyle: TextStyle(
                  color: _sourceType == type
                      ? (dark ? Colors.black : Colors.white)
                      : (dark ? Colors.white70 : const Color(0xFF49454F)),
                ),
                side: BorderSide(color: dark ? Colors.white24 : Colors.black12),
                backgroundColor: Colors.transparent,
                showCheckmark: false,
              ),
            ),
        ],
      ),
    );
  }
  Widget _buildQuickButtonsGrid() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pillColor = dark ? amoled(context, 0xFF2C2C2E) : const Color(0xFFF8F9FA);
    final fgColor = dark ? Colors.white : const Color(0xFF1C1B1F);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _quickGridPadding),
      // Measured from the constraints rather than the window. The nav rail sits
      // beside this screen on a wide layout and takes 80px off it, and
      // MediaQuery still reports the window width down here.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _QuickButtonLayout.resolve(constraints.maxWidth);
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: layout.columns,
              childAspectRatio: layout.aspectRatio,
              crossAxisSpacing: _quickGridCrossSpacing,
              mainAxisSpacing: _quickGridRowSpacing,
            ),
            itemCount: _quickButtons.length,
            itemBuilder: (context, index) {
              final btn = _quickButtons[index];
              final isRandom = btn['type'] == 'random';
              return AppPress(
                onTap: () => _handleQuickButton(btn['type'] as String),
                child: Container(
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: BorderRadius.circular(16),
                    border: dark
                        ? Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          )
                        : Border.all(
                            color: Colors.black.withValues(alpha: 0.05),
                          ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        if (isRandom && _loadingRandom)
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: dark ? Colors.white38 : Colors.black38,
                              strokeWidth: 2,
                            ),
                          )
                        else if (btn['icon'] == MdiIcons.downloadOutline)
                          MaterialSymbol(
                            MaterialSymbol.download,
                            color: fgColor,
                            size: 20,
                          )
                        else
                          Icon(
                            btn['icon'] as IconData,
                            color: fgColor,
                            size: 20,
                          ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _quickLabel(btn['labelKey'] as String),
                            style: TextStyle(
                              color: fgColor,
                              fontSize: layout.labelSize,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _refresh() async {
    final rows = ref.read(visibleSourceRowsProvider);
    for (final row in rows) {
      if (!isSourceEnabled(row)) continue;
      final name = row['name'] as String? ?? '';
      if (name.isEmpty) continue;
      try {
        final src = getSourceByName(name);
        SourceCache.invalidatePrefix('${src.id}/list/');
      } catch (_) {
        // Source registry hiccup: skip, the rest still refresh.
      }
    }
    ref.invalidate(suggestionsProvider(null));
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  Future<void> _handleQuickButton(String type) async {
    switch (type) {
      case 'storage':
        // Storage used to be wired to 'downloads' as well, which left this row
        // with two cards under two names going to the same screen. This is the
        // screen that is actually about storage: cache size, and the clear
        // actions.
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const StorageSettingsScreen(),
          ),
        );
        break;
      case 'downloads':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DownloadsScreen()),
        );
        break;
      case 'bookmarks':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const BookmarksScreen()),
        );
        break;
      case 'random':
        await _openRandomManga();
        break;
    }
  }

  Future<void> _openRandomManga() async {
    if (_loadingRandom) return;
    setState(() => _loadingRandom = true);
    try {
      final sources = resolveActiveSources(ref.read(visibleSourceRowsProvider));
      if (sources.isEmpty) {
        if (mounted) {
          showIosToast(
            context,
            message: AppLocalizations.of(context).noRandomRightNow,
            duration: const Duration(seconds: 2),
          );
        }
        return;
      }

      // Pick a random source, then a random manga from its popular pool. If a
      // source yields nothing (down, rate-limited, empty), try the next one.
      final random = Random();
      final order = [...sources]..shuffle(random);
      Manga? pick;
      for (final source in order) {
        try {
          final pool = await SourceCache.mangaList(
            sourceId: source.id,
            kind: 'popular',
            page: 1,
            fetch: () => source.getPopularManga(page: 1),
          ).timeout(const Duration(seconds: 10), onTimeout: () => const []);
          if (pool.isNotEmpty) {
            pick = pool[random.nextInt(pool.length)];
            break;
          }
        } catch (_) {
          // Try the next source.
        }
      }

      if (pick == null || !mounted) {
        if (mounted) {
          showIosToast(
            context,
            message: AppLocalizations.of(context).noRandomRightNow,
            duration: const Duration(seconds: 2),
          );
        }
        return;
      }

      final manga = pick;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MangaDetailScreen(
            mangaId: manga.id,
            title: manga.title,
            imageUrl: manga.coverUrl,
            sourceId: manga.sourceId,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        showIosToast(
          context,
          message: AppLocalizations.of(context).couldNotFindRandom,
          duration: const Duration(seconds: 2),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingRandom = false);
    }
  }

  /// The labelled preset row above the source wall.
  ///
  /// Presets are language bundles, so they belong next to the sources they
  /// filter. The header names the section and carries the manager action the
  /// same way the source wall's header does; the chips below switch the active
  /// preset in place.
  Widget _buildPresetSection() {
    final l = AppLocalizations.of(context);
    final state = ref.watch(sourcePresetsProvider);
    final notifier = ref.read(sourcePresetsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          l.presetsTitle,
          actionLabel: l.exploreManage,
          actionColor: Theme.of(context).colorScheme.primary,
          onMorePressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SourcePresetsListScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final preset in state.presets) ...[
                YomouChip(
                  label: sourcePresetLabel(l, preset),
                  selected: preset.id == state.activeId,
                  onTap: () => notifier.activate(preset.id),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(
    String title, {
    String? actionLabel,
    Color? actionColor,
    required VoidCallback onMorePressed,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: dark ? Colors.white : const Color(0xFF1C1B1F),
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextButton(
            onPressed: onMorePressed,
            style: TextButton.styleFrom(
              foregroundColor:
                  actionColor ?? (dark ? Colors.white70 : const Color(0xFF49454F)),
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(actionLabel ?? l.exploreMore),
          ),
        ],
      ),
    );
  }

  Widget _buildSourcesList(List<Map<String, dynamic>> sources) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      sliver: SliverList.builder(
        itemCount: sources.length,
        itemBuilder: (context, index) {
          final source = sources[index];
          final name = source['name'] as String;
          final language = source['language'] as String? ?? '';
          final iconUrl = source['iconUrl'] as String? ?? '';
          final siteUrl = source['siteUrl'] as String? ?? '';

          return DecoratedBox(
            decoration: BoxDecoration(
              color: _selectedSourceNames.contains(name)
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.10)
                  : null,
              borderRadius: BorderRadius.circular(3),
              border: _selectedSourceNames.contains(name)
                  ? Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 1,
                    )
                  : null,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (_isSelecting) {
                  _toggleSelect(name);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MangaGridScreen(sourceName: name),
                    ),
                  );
                }
              },
              onLongPress: () => _enterSelection(name),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: Row(
                  children: [
                    SourceIcon(
                      name: name,
                      iconUrl: iconUrl,
                      siteUrl: siteUrl,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: dark
                                  ? Colors.white
                                  : const Color(0xFF212121),
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (language.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              language,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: dark
                                    ? Colors.white54
                                    : const Color(0xFF9E9E9E),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      _selectedSourceNames.contains(name)
                          ? MdiIcons.checkCircle
                          : MdiIcons.chevronRight,
                      size: 20,
                      color: _selectedSourceNames.contains(name)
                          ? Theme.of(context).colorScheme.primary
                          : (dark ? Colors.white30 : Colors.black26),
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

  Widget _buildSourcesGrid(List<Map<String, dynamic>> sources) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(
        horizontal: _sourceGridPadding,
        vertical: 8,
      ),
      // Measured from the constraints rather than the window. The nav rail sits
      // beside this screen on a wide layout and takes 80px off it, and
      // MediaQuery still reports the window width down here, so columns derived
      // from it would size cells for space this grid does not have.
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final layout = _SourceCardLayout.resolve(
            constraints.crossAxisExtent,
          );
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: layout.columns,
              // Measured from the same icon and label sizes the card paints with,
              // not a constant: the cell is exactly as tall as its contents at
              // every column count, so no width leaves a row of empty space.
              childAspectRatio: layout.aspectRatio,
              crossAxisSpacing: _sourceGridCrossSpacing,
              mainAxisSpacing: _sourceGridRowSpacing,
            ),
            itemCount: sources.length,
            itemBuilder: (context, index) {
              final source = sources[index];
              final name = source['name'] as String;
              final isPinned = source['isPinned'] == true;
              final isSelected = _selectedSourceNames.contains(name);
              final iconUrl = source['iconUrl'] as String? ?? '';
              final siteUrl = source['siteUrl'] as String? ?? '';
              // Inset with the plate rather than fixed, so the pin keeps its
              // place on the corner as the plate grows.
              final pinInset = (layout.iconSize * 0.07).roundToDouble();

              // The universal rounded-square plate, sized to fill the cell it is
              // given rather than to sit in the middle of it. The shape comes
              // from SourceIcon, which scales its own corner radius with it.
              return AppPress(
                onTap: () {
                  if (_isSelecting) {
                    _toggleSelect(name);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MangaGridScreen(sourceName: name),
                      ),
                    );
                  }
                },
                onLongPress: () => _enterSelection(name),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SourceIcon(
                          name: name,
                          iconUrl: iconUrl,
                          siteUrl: siteUrl,
                          size: layout.iconSize,
                        ),
                        if (isPinned)
                          Positioned(
                            left: pinInset,
                            bottom: pinInset,
                            child: Transform.rotate(
                              angle: -0.785398,
                              child: Icon(
                                MdiIcons.pin,
                                size: 12,
                                color: dark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          ),
                        if (isSelected)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  MdiIcons.check,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: _sourceGridLabelGap),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: dark ? Colors.white : const Color(0xFF1C1B1F),
                          fontSize: layout.labelSize,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Horizontal padding of the quick buttons: the same 16 every other grid uses.
const double _quickGridPadding = 16;
const double _quickGridCrossSpacing = 12;
const double _quickGridRowSpacing = 10;

/// Height every quick button is drawn at, whatever the column count.
///
/// A fixed height with a derived ratio, not a fixed ratio: the old 4.6 was
/// tuned for the 158px cell a phone gives and produced a 600x130 slab on a
/// desktop, with 110px of nothing above and below a 20px icon. Twenty for the
/// icon and eight of air above and below is the whole of what is in a pill.
const double _quickButtonHeight = 36;

/// Narrowest a cell can be and still hold a label on one line.
///
/// Measured, not estimated. "Almacenamiento local" is 134px of Roboto at 13pt
/// where "Local storage" is 79px, and a cell owes 58px to the 14px side padding,
/// the 20px icon and the 10px gap before it shows any text at all -- so the
/// Spanish label sets the floor at 192. The four below is air, because a cell
/// exactly at the requirement is a cell that truncates the moment a font metric
/// moves by a fraction. Sizing this off the English label is how a Spanish user
/// ends up reading a cut-off button.
const double _quickButtonMinCellWidth = 196;

/// Width at which all four fit on one row: four cells at their narrowest, plus
/// the three gaps between them. 820, so a 768dp tablet in portrait keeps its two
/// rows and a 900dp window gets the single row.
const double _quickGridSingleRowWidth =
    4 * _quickButtonMinCellWidth + 3 * _quickGridCrossSpacing;

/// Cell width at which a label drops from 13pt to 12pt.
///
/// Off the cell rather than off the column count, because the two do not track
/// each other: two-up on a 768dp tablet is a 362px cell while four-up on a 900dp
/// window is a 208px one, so the same column count can be both the roomy case and
/// the narrow one. Each width is the Spanish label's own measured requirement at
/// that size plus the 58px of chrome, so a step down is a step at which the
/// longest label in the app still fits on a single line.
const double _quickLabel13Width = 192;
const double _quickLabel12Width = 182;

/// The two numbers a quick button's geometry resolves to.
class _QuickButtonLayout {
  const _QuickButtonLayout({
    required this.columns,
    required this.labelSize,
    required this.aspectRatio,
  });

  /// Resolves the row's geometry from the width it was actually given.
  ///
  /// Two or four, and never three: there are four buttons, and three across
  /// would leave the fourth alone on a row of its own. One row of four is
  /// therefore the best a wide window can do, and a phone keeps the two rows it
  /// has always had, because four across a 328px column leaves 73px per card --
  /// an icon and no words.
  factory _QuickButtonLayout.resolve(double width) {
    final columns = width >= _quickGridSingleRowWidth ? 4 : 2;
    final cellWidth =
        (width - (columns - 1) * _quickGridCrossSpacing) / columns;
    return _QuickButtonLayout(
      columns: columns,
      labelSize: _labelSizeFor(cellWidth),
      aspectRatio: cellWidth / _quickButtonHeight,
    );
  }

  /// The largest size at which the longest label in the app fits [cellWidth].
  ///
  /// A phone's two-up cells are 138px at the narrowest and 158px at 360, both
  /// below even the 12pt step, so a 320dp phone in Spanish still ellipsizes. That
  /// is not a regression -- the row was a fixed 13pt in a 138px cell before this,
  /// which is worse -- and dropping to 10pt to remove it would buy a fitting label
  /// at the cost of a legible one, on the one device size where neither is good.
  /// 11pt is the floor.
  static double _labelSizeFor(double cellWidth) {
    if (cellWidth >= _quickLabel13Width) return 13.0;
    if (cellWidth >= _quickLabel12Width) return 12.0;
    return 11.0;
  }

  final int columns;
  final double labelSize;
  final double aspectRatio;
}

/// Horizontal padding of the sources wall: the same 16 every other grid uses.
const double _sourceGridPadding = 16;
const double _sourceGridCrossSpacing = 10;
const double _sourceGridRowSpacing = 10;

/// Gap between the icon plate and the name under it.
const double _sourceGridLabelGap = 4;

/// Cell width the sources wall aims for.
///
/// Wider than the 100 a manga cover cell uses, because this cell carries a name
/// under the plate as well as the plate: 96 is about the narrowest width at
/// which a source logo and a two-line name are both still legible.
const double _sourceGridTargetCellWidth = 96;

/// Ceiling on the column count.
///
/// Past this the plates are small enough that the logo inside one stops being
/// identifiable, so a wider window spends the extra width on fewer, larger cells
/// instead of more of them -- and the reason this is not a max-extent delegate:
/// that one can only ever add columns, and has no way to hold the plate at a
/// size that stays legible.
///
/// The manga grids have no ceiling, because there the reader chooses the cover
/// size and the count is whatever fits. A source plate is a fixed graphic
/// nobody can scale, so this wall has to hold one for itself.
const int _sourceGridMaxColumns = 10;

/// Columns at which the source name drops a size, for the same reason a manga
/// title does: the cell is narrower, so the same words need less of it.
const int _sourceGridCompactColumns = 7;

/// The four numbers a source card's geometry resolves to.
class _SourceCardLayout {
  const _SourceCardLayout({
    required this.columns,
    required this.iconSize,
    required this.labelSize,
    required this.aspectRatio,
  });

  /// Resolves the wall's geometry from the width it was actually given.
  ///
  /// The plate and the cell are derived together on purpose. A fixed icon in a
  /// cell whose width follows the window is what left a 64px plate adrift in a
  /// 285px cell on a desktop -- four columns per row, four fifths of each one
  /// empty.
  ///
  /// Its own arithmetic rather than the manga grids': this cell carries a logo
  /// and a name rather than a cover, so it has its own target width, its own
  /// floor and its own ceiling -- and none of them follow the reader's grid-size
  /// setting, which is about covers and has no say over how big a logo is.
  factory _SourceCardLayout.resolve(double width) {
    // The +1 gap for the same reason the manga count has one: only the gaps
    // *between* columns exist, so without it the last column is counted as
    // having a gap it does not, and the count comes out one short at some
    // widths.
    final fit = ((width + _sourceGridCrossSpacing) /
            (_sourceGridTargetCellWidth + _sourceGridCrossSpacing))
        .floor();
    // Four at the narrow end, which is what a phone has always shown. The
    // plate has a floor size, so a fifth column there would only crush it.
    final columns = fit.clamp(4, _sourceGridMaxColumns);

    final cellWidth =
        (width - (columns - 1) * _sourceGridCrossSpacing) / columns;
    // Fills the cell rather than sitting in the middle of it, with a floor so a
    // narrow cell cannot crush the plate and a ceiling so a wide one cannot
    // stretch a logo past the size it was drawn for.
    final iconSize = (cellWidth - 28).clamp(56.0, 96.0);
    final labelSize = columns >= 9
        ? 11.0
        : columns >= _sourceGridCompactColumns
        ? 12.0
        : 13.0;

    // Two name lines are always reserved. Source names are long enough that a
    // one-line cell ellipsises most of them, and a truncated name is worse than
    // a little spare height under the few that fit on one.
    //
    // Plus the same slack the manga cells add, for the same reason: the fit is
    // exact on paper and short in practice, because the grid rounds its cell
    // height and the Text rounds its own line box. Sharing the constant is the
    // point -- two numbers with one meaning must not drift apart.
    final height =
        iconSize +
        _sourceGridLabelGap +
        labelSize * 1.2 * 2 +
        kMangaCardTitleSlack;

    return _SourceCardLayout(
      columns: columns,
      iconSize: iconSize,
      labelSize: labelSize,
      aspectRatio: cellWidth / height,
    );
  }

  final int columns;
  final double iconSize;
  final double labelSize;
  final double aspectRatio;
}
