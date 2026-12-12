import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:yomou/core/widgets/kotatsu_icon.dart';
import 'package:yomou/core/widgets/responsive.dart';
import 'package:yomou/features/settings/providers/appearance_provider.dart';
import 'package:yomou/core/security/app_lock.dart';
import 'package:yomou/core/security/pin_lock_screen.dart';
import 'package:yomou/core/theme/amoled.dart';
import 'package:yomou/core/app_icon/app_icon_service.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';
import 'package:yomou/widgets/m3_components.dart';

class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appearanceSettingsProvider);
    final notifier = ref.read(appearanceSettingsProvider.notifier);
    final l = AppLocalizations.of(context);

    return Scaffold(
      // The pane's own guide is wider than the 16 a settings column defaults
      // to, because the scheme cards below sit on 24 -- their carousel and
      // their own padding make up the difference. Asking for the same margin
      // here keeps the title on that line instead of 8px inside it.
      appBar: SettingsAppBar(title: l.appearanceTitle, contentMargin: 24),
      body: CappedContentWidth(
        child: SettingsRows(
          child: ListView(
            // Everything in this pane starts on one guide: 24px from the column's
            // edge, which is this 8 plus the 16 that a ListTile or a section header
            // insets itself by. The carousel below asks for the same 8 for the same
            // reason, so its cards line up with the rows instead of stepping in.
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            children: [
              // Color Scheme Carousel
              //
              // The first heading in the pane, so it opens it rather than dividing
              // it: no rule above it. Every heading below it carries one, and all of
              // them bleed 8 -- the list's own side padding -- so their rules reach
              // the pane's edges instead of stopping at the rows' inset.
              M3SectionHeader(
                title: l.appearanceColorScheme,
                dividerAbove: false,
                bleed: 8,
              ),
              SizedBox(
                // Room for the 116px mini-UI card plus its label.
                height: 148,
                child: ListView(
                  key: const ValueKey('colorSchemeCarousel'),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  // 12 rather than 8: the list this sits in already contributes 8,
                  // and each card adds 4 of its own, which puts the first card's edge
                  // on the same 24 as the rows under it. Each card also gives 4 to
                  // the gap it shares with its neighbour, so two cards sit 8 apart.
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _SchemePreset(
                      name: 'Azure',
                      isActive: settings.colorScheme == 'Azure',
                      onTap: () => notifier.setColorScheme('Azure'),
                    ),
                    _SchemePreset(
                      name: 'Violet',
                      isActive: settings.colorScheme == 'Violet',
                      onTap: () => notifier.setColorScheme('Violet'),
                    ),
                    _SchemePreset(
                      name: 'Tangerine',
                      isActive: settings.colorScheme == 'Tangerine',
                      onTap: () => notifier.setColorScheme('Tangerine'),
                    ),
                    _SchemePreset(
                      name: 'Teal',
                      isActive: settings.colorScheme == 'Teal',
                      onTap: () => notifier.setColorScheme('Teal'),
                    ),
                    _SchemePreset(
                      name: 'Monochrome',
                      isActive: settings.colorScheme == 'Monochrome',
                      onTap: () => notifier.setColorScheme('Monochrome'),
                    ),
                    // The rest of the row. Every preset is named for the colour it
                    // actually paints now: the earlier names were character names
                    // whose swatches paired up and read as the same scheme twice.
                    _SchemePreset(
                      name: 'Crimson',
                      isActive: settings.colorScheme == 'Crimson',
                      onTap: () => notifier.setColorScheme('Crimson'),
                    ),
                    _SchemePreset(
                      name: 'Sepia',
                      isActive: settings.colorScheme == 'Sepia',
                      onTap: () => notifier.setColorScheme('Sepia'),
                    ),
                    _SchemePreset(
                      name: 'Cyan',
                      isActive: settings.colorScheme == 'Cyan',
                      onTap: () => notifier.setColorScheme('Cyan'),
                    ),
                    _SchemePreset(
                      name: 'Emerald',
                      isActive: settings.colorScheme == 'Emerald',
                      onTap: () => notifier.setColorScheme('Emerald'),
                    ),
                    _SchemePreset(
                      name: 'Amber',
                      isActive: settings.colorScheme == 'Amber',
                      onTap: () => notifier.setColorScheme('Amber'),
                    ),
                    _SchemePreset(
                      name: 'Lavender',
                      isActive: settings.colorScheme == 'Lavender',
                      onTap: () => notifier.setColorScheme('Lavender'),
                    ),
                    _SchemePreset(
                      name: 'Rose',
                      isActive: settings.colorScheme == 'Rose',
                      onTap: () => notifier.setColorScheme('Rose'),
                    ),
                  ],
                ),
              ),

              // The theme rows sit directly under the picker: the carousel above is
              // already their heading, and a second label over three rows nobody
              // mistakes for anything else was only a line of noise between them.
              ListTile(
                leading: const KotatsuIcon('ic_theme_mode'),
                title: Text(l.appearanceThemeTitle),
                subtitle: Text(_themeModeLabel(l, settings.themeMode)),
                onTap: () =>
                    _showThemeModeSelector(context, ref, settings, notifier),
              ),
              // App icon picker. Inline horizontal scroll so the user can
              // compare and pick without a popup dialog.
              if (AppIconService.isSupported) const _AppIconPicker(),
              // Only meaningful against a dark background, so it is offered only
              // when one is showing: a switch that changes nothing reads as broken.
              if (Theme.of(context).brightness == Brightness.dark)
                SwitchListTile(
                  secondary: const KotatsuIcon('ic_dark_mode'),
                  title: Text(l.appearanceAmoledBlack),
                  subtitle: Text(l.appearanceAmoledBlackSubtitle),
                  value: settings.amoledBlack,
                  onChanged: (_) => notifier.toggleBool('amoledBlack'),
                ),
              ListTile(
                leading: const KotatsuIcon('ic_language'),
                title: Text(l.appearanceLanguageTitle),
                subtitle: Text(_languageLabel(l, settings.language)),
                onTap: () =>
                    _showLanguageSelector(context, ref, settings, notifier),
              ),
              // Display size. Scales the whole interface rather than just text, the
              // way Android's own Display size does, and reads out the percentage on
              // the label's line like the grid-size slider below.
              ListTile(
                key: const ValueKey('displaySizeRow'),
                leading: const Icon(Icons.format_size, size: 24),
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l.appearanceDisplaySizeTitle,
                      style: const TextStyle(fontSize: 14),
                    ),
                    Text(
                      '${(settings.uiScale * 100).round()}%',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                subtitle: SizedBox(
                  height: 48,
                  child: SliderTheme(
                    data: SliderTheme.of(
                      context,
                    ).copyWith(padding: const EdgeInsets.only(right: 16)),
                    child: Slider(
                      value: settings.uiScale,
                      // Symmetric around the default, so 100% sits in the middle of
                      // the track rather than three quarters along it: the app's own
                      // size is the resting point, and both directions are a move
                      // away from it. 5% steps keep the readout honest.
                      min: 0.75,
                      max: 1.25,
                      divisions: 10,
                      onChanged: (v) => notifier.setUiScale(v),
                    ),
                  ),
                ),
              ),

              // Effects Section
              //
              // The three sensory switches together: what the surface looks like
              // in motion, whether it moves at all, and whether it taps back.
              M3SectionHeader(title: l.appearanceSectionEffects, bleed: 8),
              SwitchListTile(
                secondary: const Icon(Icons.nights_stay_outlined),
                title: const Text('Warmer night reading'),
                subtitle: const Text(
                  'Adds warmth automatically in nighttime reading',
                ),
                value: settings.readerWarmNight,
                onChanged: (_) =>
                    notifier.setReaderWarmNight(!settings.readerWarmNight),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_blur'),
                title: Text(l.appearanceFrostedGlass),
                subtitle: Text(l.appearanceFrostedGlassSubtitle),
                value: settings.useFrostedGlass,
                onChanged: (_) => notifier.toggleBool('useFrostedGlass'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_motion_pause'),
                title: Text(l.appearanceReduceMotion),
                subtitle: Text(l.appearanceReduceMotionSubtitle),
                value: settings.reduceMotion,
                onChanged: (_) => notifier.toggleBool('reduceMotion'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_vibrate'),
                title: Text(l.appearanceHaptics),
                subtitle: Text(l.appearanceHapticsSubtitle),
                value: settings.hapticsEnabled,
                onChanged: (_) => notifier.toggleBool('hapticsEnabled'),
              ),

              // Manga List Section
              M3SectionHeader(title: l.appearanceSectionMangaList, bleed: 8),
              ListTile(
                leading: const KotatsuIcon('ic_list'),
                title: Text(l.appearanceListModeTitle),
                subtitle: Text(_listModeLabel(l, settings.listMode)),
                onTap: () =>
                    _showListModeSelector(context, ref, settings, notifier),
              ),
              ListTile(
                key: const ValueKey('gridSizeRow'),
                leading: const KotatsuIcon('ic_grid'),
                // Name and value share the label's line, at opposite ends, instead of
                // being spliced into one string: the percent is a reading of the
                // slider under it, not part of the setting's name.
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l.appearanceGridSizeTitle,
                      style: const TextStyle(fontSize: 14),
                    ),
                    Text(
                      '${settings.gridSize.round()}%',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                subtitle: SizedBox(
                  // Material's slider box is 48 high, and it takes that height from
                  // its padding: the padding below is only the track's own end gap,
                  // so the 48 is stated here instead of being left to follow from it.
                  height: 48,
                  child: SliderTheme(
                    // Material insets the track by half a thumb at each end so a
                    // thumb at either extreme still sits inside it. Kotatsu's own
                    // grid-size slider keeps a 16 step at the end instead, and the
                    // end it keeps it at is the trailing one: the track stops short
                    // of the edge the value above it ends on and the switches below
                    // sit their thumbs against, so the row's own measure reads as
                    // ending where the control does rather than running off it.
                    data: SliderTheme.of(
                      context,
                    ).copyWith(padding: const EdgeInsets.only(right: 16)),
                    child: Slider(
                      value: settings.gridSize,
                      min: 50,
                      max: 150,
                      onChanged: (v) => notifier.setGridSize(v),
                    ),
                  ),
                ),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_filter_menu'),
                title: Text(l.appearanceQuickFilters),
                subtitle: Text(l.appearanceQuickFiltersSubtitle),
                value: settings.showQuickFilters,
                onChanged: (_) => notifier.toggleBool('showQuickFilters'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_timelapse'),
                title: Text(l.appearanceReadingProgress),
                subtitle: Text(l.appearanceReadingProgressSubtitle),
                value: settings.showReadingProgress,
                onChanged: (_) => notifier.toggleBool('showReadingProgress'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_badges'),
                title: Text(l.appearanceBadges),
                subtitle: Text(l.appearanceBadgesSubtitle),
                value: settings.showListBadges,
                onChanged: (_) => notifier.toggleBool('showListBadges'),
              ),

              // Details Section
              M3SectionHeader(title: l.appearanceDetails, bleed: 8),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_expand_more'),
                title: Text(l.appearanceCollapseDescription),
                value: settings.collapseDescription,
                onChanged: (_) => notifier.toggleBool('collapseDescription'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_images'),
                title: Text(l.appearancePagesThumbnails),
                subtitle: Text(l.appearancePagesThumbnailsSubtitle),
                value: settings.showPagesThumbnails,
                onChanged: (_) => notifier.toggleBool('showPagesThumbnails'),
              ),
              ListTile(
                leading: const KotatsuIcon('ic_list_detailed'),
                title: Text(l.appearanceDefaultTabTitle),
                subtitle: Text(_tabLabel(l, settings.defaultTab)),
                onTap: () =>
                    _showDefaultTabSelector(context, ref, settings, notifier),
              ),

              // Main Screen Section
              M3SectionHeader(title: l.appearanceSectionMainScreen, bleed: 8),
              ListTile(
                leading: const KotatsuIcon('ic_suggestion'),
                title: Text(l.appearanceSearchSuggestionsTitle),
                subtitle: Text(_suggestionSummary(context, settings)),
                onTap: () => _showSearchSuggestionsSheet(
                  context,
                  ref,
                  settings,
                  notifier,
                ),
              ),
              ListTile(
                leading: const KotatsuIcon('ic_drawer_menu'),
                title: Text(l.appearanceMainSectionsTitle),
                subtitle: Text(l.appearanceMainSectionsSubtitle),
                onTap: () =>
                    _showMainSectionsSheet(context, ref, settings, notifier),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_add'),
                title: Text(l.appearanceFloatingContinue),
                value: settings.showFloatingContinueButton,
                onChanged: (_) =>
                    notifier.toggleBool('showFloatingContinueButton'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_tag'),
                title: Text(l.appearanceNavLabels),
                value: settings.showNavLabels,
                onChanged: (_) => notifier.toggleBool('showNavLabels'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_nav_bar'),
                title: Text(l.appearanceFloatingNav),
                value: settings.useFloatingNavBar,
                onChanged: (_) => notifier.toggleBool('useFloatingNavBar'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_pin'),
                title: Text(l.appearancePinNav),
                subtitle: Text(l.appearancePinNavSubtitle),
                value: settings.pinNavUiOnScroll,
                onChanged: (_) => notifier.toggleBool('pinNavUiOnScroll'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_alert_outline'),
                title: Text(l.appearanceExitConfirmation),
                subtitle: Text(l.appearanceExitConfirmationSubtitle),
                value: settings.exitConfirmation,
                onChanged: (_) => notifier.toggleBool('exitConfirmation'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_shortcut'),
                title: Text(l.appearanceRecentShortcuts),
                value: settings.showRecentShortcuts,
                onChanged: (_) => notifier.toggleBool('showRecentShortcuts'),
              ),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_sfw'),
                title: Text(l.appearanceHideNsfwShortcuts),
                value: settings.hideNsfwFromShortcuts,
                onChanged: (_) => notifier.toggleBool('hideNsfwFromShortcuts'),
              ),

              // Privacy Section
              M3SectionHeader(title: l.appearancePrivacy, bleed: 8),
              SwitchListTile(
                secondary: const KotatsuIcon('ic_lock'),
                title: Text(l.appearanceProtectApp),
                subtitle: Text(l.appearanceProtectAppSubtitle),
                value: settings.protectApp,
                onChanged: (v) => _handleProtectAppToggle(context, ref, v),
              ),
              if (settings.protectApp)
                _BiometricUnlockTile(l: l),
              if (settings.protectApp)
                ListTile(
                  leading: const Icon(MdiIcons.timerLockOutline),
                  title: Text(l.appearanceAppLockTimeout),
                  subtitle: Text(_lockTimeoutLabel(l, settings.appLockTimeoutMinutes)),
                  onTap: () => _showLockTimeoutSheet(context, ref, settings, notifier),
                ),
              ListTile(
                leading: const KotatsuIcon('ic_data_privacy'),
                title: Text(l.appearanceScreenshotPolicyTitle),
                subtitle: Text(settings.screenshotPolicy),
                onTap: () => _showScreenshotPolicySheet(
                  context,
                  ref,
                  settings,
                  notifier,
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _showThemeModeSelector(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    showM3ModalSheet(
      context,
      title: l.appearanceThemeTitle,
      children: [
        _buildThemeOption(
          context,
          l.appearanceThemeSystem,
          ThemeMode.system,
          settings.themeMode,
          notifier,
        ),
        _buildThemeOption(
          context,
          l.appearanceThemeLight,
          ThemeMode.light,
          settings.themeMode,
          notifier,
        ),
        _buildThemeOption(
          context,
          l.appearanceThemeDark,
          ThemeMode.dark,
          settings.themeMode,
          notifier,
        ),
      ],
    );
  }

  Widget _buildThemeOption(
    BuildContext context,
    String label,
    ThemeMode mode,
    ThemeMode current,
    AppearanceSettingsNotifier notifier,
  ) {
    return ListTile(
      title: Text(label),
      trailing: mode == current
          ? Icon(MdiIcons.check, color: Theme.of(context).colorScheme.primary)
          : null,
      onTap: () {
        notifier.setThemeMode(mode);
        Navigator.pop(context);
      },
    );
  }

  void _showLanguageSelector(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    final languages = [
      'system',
      'en',
      'es',
      'fr',
      'de',
      'pt',
      'it',
      'ru',
      'ja',
      'ko',
      'zh',
      'ar',
      'hi',
    ];
    final labels = [
      l.languageFollowSystem,
      l.languageEn,
      l.languageEs,
      l.languageFr,
      l.languageDe,
      l.languagePt,
      l.languageIt,
      l.languageRu,
      l.languageJa,
      l.languageKo,
      l.languageZh,
      l.languageAr,
      l.languageHi,
    ];

    showM3ModalSheet(
      context,
      title: l.appearanceLanguageTitle,
      maxHeightFactor: 0.5,
      children: [
        for (var i = 0; i < languages.length; i++)
          ListTile(
            title: Text(labels[i]),
            trailing: languages[i] == settings.language
                ? Icon(
                    MdiIcons.check,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : null,
            onTap: () {
              notifier.setLanguage(languages[i]);
              Navigator.pop(context);
            },
          ),
      ],
    );
  }

  void _showListModeSelector(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    showM3ModalSheet(
      context,
      title: l.appearanceListModeTitle,
      children: [
        _buildListModeOption(
          context,
          l.listModeGrid,
          'Grid',
          settings.listMode,
          notifier,
        ),
        _buildListModeOption(
          context,
          l.listModeList,
          'List',
          settings.listMode,
          notifier,
        ),
      ],
    );
  }

  Widget _buildListModeOption(
    BuildContext context,
    String label,
    String mode,
    String current,
    AppearanceSettingsNotifier notifier,
  ) {
    return ListTile(
      title: Text(label),
      trailing: mode == current
          ? Icon(MdiIcons.check, color: Theme.of(context).colorScheme.primary)
          : null,
      onTap: () {
        notifier.setListMode(mode);
        Navigator.pop(context);
      },
    );
  }

  void _showDefaultTabSelector(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    final tabs = [
      ('Last used', l.defaultTabLastUsed),
      ('History', l.defaultTabHistory),
      ('Favorites', l.defaultTabFavorites),
      ('Suggestions', l.defaultTabSuggestions),
      ('Explore', l.defaultTabExplore),
      ('Updates', l.defaultTabUpdates),
    ];
    showM3ModalSheet(
      context,
      title: l.appearanceDefaultTabTitle,
      children: [
        for (final tab in tabs)
          ListTile(
            title: Text(tab.$2),
            trailing: tab.$1 == settings.defaultTab
                ? Icon(
                    MdiIcons.check,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : null,
            onTap: () {
              notifier.setDefaultTab(tab.$1);
              Navigator.pop(context);
            },
          ),
      ],
    );
  }

  String _themeModeLabel(AppLocalizations l, ThemeMode mode) => switch (mode) {
    ThemeMode.system => l.appearanceThemeSystem,
    ThemeMode.light => l.appearanceThemeLight,
    ThemeMode.dark => l.appearanceThemeDark,
  };

  String _lockTimeoutLabel(AppLocalizations l, int minutes) {
    return switch (minutes) {
      0 => l.appLockTimeoutImmediately,
      1 => l.appLockTimeoutMinute,
      5 => l.appLockTimeoutMinutes5,
      15 => l.appLockTimeoutMinutes15,
      _ => l.appLockTimeoutMinutesN(minutes),
    };
  }

  void _showLockTimeoutSheet(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    final options = <int>[0, 1, 5, 15];
    showM3ModalSheet(
      context,
      title: l.appearanceAppLockTimeout,
      children: [
        for (final m in options)
          ListTile(
            title: Text(_lockTimeoutLabel(l, m)),
            trailing: settings.appLockTimeoutMinutes == m
                ? Icon(
                    MdiIcons.check,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : null,
            onTap: () {
              notifier.setAppLockTimeoutMinutes(m);
              Navigator.pop(context);
            },
          ),
      ],
    );
  }

  String _languageLabel(AppLocalizations l, String code) {
    if (code == 'system') return l.languageFollowSystem;
    return switch (code) {
      'en' => l.languageEn,
      'es' => l.languageEs,
      'fr' => l.languageFr,
      'de' => l.languageDe,
      'pt' => l.languagePt,
      'it' => l.languageIt,
      'ru' => l.languageRu,
      'ja' => l.languageJa,
      'ko' => l.languageKo,
      'zh' => l.languageZh,
      'ar' => l.languageAr,
      'hi' => l.languageHi,
      _ => code,
    };
  }

  String _listModeLabel(AppLocalizations l, String mode) =>
      mode == 'Grid' ? l.listModeGrid : l.listModeList;

  String _tabLabel(AppLocalizations l, String tab) => switch (tab) {
    'Last used' => l.defaultTabLastUsed,
    'History' => l.defaultTabHistory,
    'Favorites' => l.defaultTabFavorites,
    'Suggestions' => l.defaultTabSuggestions,
    'Explore' => l.defaultTabExplore,
    'Updates' => l.defaultTabUpdates,
    _ => tab,
  };

  String _suggestionSummary(BuildContext context, AppearanceSettings settings) {
    final l = AppLocalizations.of(context);
    final codeToLabel = {
      'history': l.suggestionHistory,
      'trending': l.suggestionTrending,
      'new': l.suggestionNew,
      'popular': l.suggestionPopular,
    };
    final enabled = settings.searchSuggestions.entries
        .where((e) => e.value)
        .map((e) => codeToLabel[e.key] ?? e.key.capitalize())
        .toList();
    return enabled.isEmpty
        ? AppLocalizations.of(context).appearanceNone
        : enabled.join(', ');
  }

  void _showSearchSuggestionsSheet(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    const optionKeys = ['history', 'trending', 'new', 'popular'];
    final optionLabels = [
      l.suggestionHistory,
      l.suggestionTrending,
      l.suggestionNew,
      l.suggestionPopular,
    ];
    showM3ModalSheet(
      context,
      title: l.appearanceSearchSuggestionsTitle,
      children: [
        for (var i = 0; i < optionKeys.length; i++)
          SwitchListTile(
            title: Text(optionLabels[i]),
            value: settings.searchSuggestions[optionKeys[i]] ?? true,
            onChanged: (_) => notifier.toggleSearchSuggestion(optionKeys[i]),
          ),
      ],
    );
  }

  void _showMainSectionsSheet(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    showM3ModalSheet(
      context,
      title: l.appearanceMainSectionsTitle,
      children: [
        for (final entry in settings.mainScreenSections.entries)
          SwitchListTile(
            title: Text(_tabLabel(l, entry.key)),
            value: entry.value,
            onChanged: (_) => notifier.toggleMainSection(entry.key),
          ),
      ],
    );
  }

  // Protecting the app requires a PIN: setting one on enable, verifying the
  // current one before disabling.
  Future<void> _handleProtectAppToggle(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final controller = ref.read(appLockProvider.notifier);
    final l = AppLocalizations.of(context);

    if (enable) {
      if (!controller.hasPin) {
        final pin = await _promptPin(
          context,
          title: l.appLockSetTitle,
          subtitle: l.appLockSetSubtitle,
          onVerify: (_) => true,
        );
        if (pin == null) return;
        await controller.setPin(pin);
      }
      await ref.read(appearanceSettingsProvider.notifier).setProtectApp(true);
    } else {
      final pin = await _promptPin(
        context,
        title: l.appLockVerifyTitle,
        subtitle: l.appLockVerifySubtitle,
        onVerify: controller.verify,
      );
      if (pin == null) return;
      await ref.read(appearanceSettingsProvider.notifier).setProtectApp(false);
    }
  }

  Future<String?> _promptPin(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool Function(String) onVerify,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? amoled(context, 0xFF1C1C1E)
          : Colors.white,
      isScrollControlled: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      builder: (context) {
        final nav = Navigator.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: SingleChildScrollView(
            child: PinEntryView(
              title: title,
              subtitle: subtitle,
              onVerify: onVerify,
              onSuccess: nav.pop,
              onCancel: () => nav.pop(),
            ),
          ),
        );
      },
    );
  }

  void _showScreenshotPolicySheet(
    BuildContext context,
    WidgetRef ref,
    AppearanceSettings settings,
    AppearanceSettingsNotifier notifier,
  ) {
    final l = AppLocalizations.of(context);
    const policyCodes = ['Allow', 'Block'];
    final policyLabels = [l.screenshotPolicyAllow, l.screenshotPolicyBlock];
    showM3ModalSheet(
      context,
      title: l.appearanceScreenshotPolicyTitle,
      children: [
        for (var i = 0; i < policyCodes.length; i++)
          ListTile(
            title: Text(policyLabels[i]),
            trailing: policyCodes[i] == settings.screenshotPolicy
                ? Icon(
                    MdiIcons.check,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : null,
            onTap: () {
              notifier.setScreenshotPolicy(policyCodes[i]);
              Navigator.pop(context);
            },
          ),
      ],
    );
  }
}

// Helper widget for color scheme presets.
//
// A miniature of the app drawn in the preset's own colors rather than an
// abstract swatch: a title, two content lines in the scheme's secondary, and
// the primary block parked in the corner. The mockup is the only way to judge
// how a scheme's roles interact before committing to it.
class _SchemePreset extends StatelessWidget {
  const _SchemePreset({
    required this.name,
    required this.isActive,
    required this.onTap,
  });

  final String name;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final cs = colorSchemeFor(name, brightness);
    return GestureDetector(
      onTap: onTap,
      // 4 rather than 8: this is one side of the gap two cards share, and the
      // pair of them is the 8 the row of swatches wants -- wide enough to read
      // as separate cards, tight enough to read as one set.
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 116,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                // The same surface the real theme paints, not a stand-in
                // constant: the scheme's own surface, flattened to black
                // when Black is on, so a swatch cannot drift from what the
                // app actually looks like once it is picked.
                color: AmoledMode.of(context) ? Colors.black : cs.surface,
                borderRadius: BorderRadius.circular(16),
                // Neutral on every card: the outline just defines the swatch
                // against the settings background, and selection is announced
                // by the badge rather than by a colored ring.
                border: Border.all(
                  color: isActive ? cs.outline : cs.outlineVariant,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 8,
                    child: Text(
                      'Abc',
                      style: TextStyle(
                        color: cs.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  // The two content lines: a short one above a longer one,
                  // both left aligned like a paragraph.
                  Positioned(
                    left: 0,
                    top: 52,
                    child: _PresetBar(width: 29, color: cs.secondary),
                  ),
                  Positioned(
                    left: 0,
                    top: 64,
                    child: _PresetBar(width: 50, color: cs.secondary),
                  ),
                  // The scheme's primary, bottom-right of the mockup.
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  if (isActive)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Icon(
                        Icons.check_circle,
                        size: 20,
                        color: cs.primary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A 6px-tall rounded rule standing in for a line of text in the mini UI.
class _PresetBar extends StatelessWidget {
  const _PresetBar({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 6,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

// Extension for capitalizing strings
extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}

/// Inline app-icon picker: title above a horizontally scrollable row of icons.
class _AppIconPicker extends StatefulWidget {
  const _AppIconPicker();

  @override
  State<_AppIconPicker> createState() => _AppIconPickerState();
}

class _AppIconPickerState extends State<_AppIconPicker> {
  AppIconVariant? _current;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final current = await AppIconService.current();
    if (!mounted) return;
    setState(() => _current = current);
  }

  Future<void> _select(AppIconVariant variant) async {
    final previous = _current;
    setState(() => _current = variant);
    final ok = await AppIconService.set(variant);
    if (!mounted) return;
    if (!ok) setState(() => _current = previous);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = _current;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Icon(MdiIcons.application, size: 24, color: scheme.onSurfaceVariant),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'App Icon',
                        style: theme.textTheme.bodyLarge,
                      ),
                      Text(
                        'Scroll to choose the launcher icon',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: AppIconVariant.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final variant = AppIconVariant.values[index];
                return _AppIconChip(
                  variant: variant,
                  isSelected: selected == variant,
                  onTap: () => _select(variant),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AppIconChip extends StatelessWidget {
  const _AppIconChip({
    required this.variant,
    required this.isSelected,
    required this.onTap,
  });

  final AppIconVariant variant;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderColor = isSelected ? scheme.primary : Colors.transparent;
    final labelColor = isSelected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${variant.label} app icon',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor, width: 2.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    variant.asset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: scheme.surfaceContainerHighest,
                      child: Icon(Icons.apps, color: scheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                variant.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: labelColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BiometricUnlockTile extends ConsumerStatefulWidget {
  const _BiometricUnlockTile({required this.l});
  final AppLocalizations l;

  @override
  ConsumerState<_BiometricUnlockTile> createState() => _BiometricUnlockTileState();
}

class _BiometricUnlockTileState extends ConsumerState<_BiometricUnlockTile> {
  bool? _available;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ok = await ref.read(appLockProvider.notifier).canUseBiometrics();
    if (!mounted) return;
    setState(() => _available = ok);
  }

  Future<void> _toggle(bool enable) async {
    final controller = ref.read(appLockProvider.notifier);
    if (!enable) {
      await controller.setBiometricEnabled(false);
      return;
    }
    final ok = await controller.authenticateBiometric(widget.l.appLockBiometricReason);
    if (!mounted) return;
    if (ok) {
      await controller.setBiometricEnabled(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.l.appLockBiometricUnavailable)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final state = ref.watch(appLockProvider);
    if (_available == false) {
      return ListTile(
        leading: const Icon(MdiIcons.fingerprint),
        title: Text(l.appearanceBiometricUnlock),
        subtitle: Text(l.appLockBiometricUnavailable),
        enabled: false,
      );
    }
    return SwitchListTile(
      secondary: const Icon(MdiIcons.fingerprint),
      title: Text(l.appearanceBiometricUnlock),
      subtitle: Text(l.appearanceBiometricUnlockSubtitle),
      value: state.biometricEnabled,
      onChanged: (_available == null) ? null : _toggle,
    );
  }
}
