import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yomou/core/backup/saf_directory_picker.dart';
import 'package:yomou/core/storage/storage_stats.dart';
import 'package:yomou/core/widgets/ios/ios_toast.dart';
import 'package:yomou/features/settings/providers/download_settings_provider.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';
import 'package:yomou/widgets/m3_components.dart';

/// One row on the Local manga directories screen: a real storage location the
/// app reads/writes downloads to. Built-in roots carry their id only — the
/// display title is resolved at build time so locale changes are picked up.
/// Custom entries are SAF tree URIs whose path may fail to resolve.
class _Location {
  const _Location({
    required this.id,
    this.path = '',
    this.customTitle,
    this.writable = true,
  });

  final String id;
  final String path;

  /// Display name for user-added folders (null for the built-in roots).
  final String? customTitle;

  /// Whether Yomou can write here — probed on load so the card can warn.
  final bool writable;

  bool get isCustom => customTitle != null;
}

/// Settings > Downloads > Local manga directories.
///
/// Lists every location Yomou stores reading material in with real capacity
/// stats (free/used via `StatFs`), marks the current default, flags folders
/// Yomou can't write to, and lets the user add folders picked through the
/// system storage access framework or remove the ones they added.
///
/// Like Kotatsu, this screen only *manages* locations. Picking the folder
/// chapters download to is done from the "Downloads folder" row above it.
class MangaDirectoriesScreen extends ConsumerStatefulWidget {
  const MangaDirectoriesScreen({super.key});

  @override
  ConsumerState<MangaDirectoriesScreen> createState() =>
      _MangaDirectoriesScreenState();
}

class _MangaDirectoriesScreenState extends ConsumerState<MangaDirectoriesScreen> {
  List<_Location> _locations = [];
  bool _loading = true;
  bool _refreshing = false;
  bool _pendingRefresh = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Resolves the locations on disk. Must not touch `context`/localizations —
  /// titles are resolved in [build] instead.
  ///
  /// Reads persisted settings fresh rather than only the notifier's initial
  /// state, because the notifier finishes loading prefs asynchronously and a
  /// screen opened right after launch would otherwise miss custom folders.
  /// Each card resolves its *own* canonical path (never the active default's),
  /// and probes it — which also creates missing app-internal folders such as
  /// `support/chapters` before the first download so neither the write check
  /// nor StatFs fails on a folder that simply hasn't been used yet.
  Future<void> _load() async {
    if (_refreshing) {
      _pendingRefresh = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _pendingRefresh = false;
        final settings = await loadDownloadSettings();
        final entries = <(String, String?)>[
          (kFolderChapters, null),
          (kFolderPublic, null),
          (kFolderDocuments, null),
          for (final d in settings.customDirs)
            ('$kFolderCustomPrefix${d.uri}', d.title),
        ];

        final list = <_Location>[];
        for (final (id, customTitle) in entries) {
          final path = await resolveDownloadLocationPath(id) ?? '';
          final writable = path.isNotEmpty && await isDirWritable(path);
          list.add(_Location(
            id: id,
            path: path,
            customTitle: customTitle,
            writable: writable,
          ));
        }

        if (!mounted) return;
        setState(() {
          _locations = list;
          _loading = false;
        });
      } while (_pendingRefresh);
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _showAddSheet() async {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final picked = await showM3ModalSheet<String>(
      context,
      title: l.dlsAddSheetTitle,
      children: [
        ListTile(
          leading: Icon(MdiIcons.folderPlusOutline, color: cs.primary),
          title: Text(l.dlsAddCustom),
          subtitle: Text(l.dlsAddCustomSubtitle),
          onTap: () => Navigator.pop(context, 'pick'),
        ),
      ],
    );
    if (picked != 'pick' || !mounted) return;

    final uri = await pickBackupDirectory();
    if (uri == null || !mounted) return;
    final settings = ref.read(downloadSettingsProvider);
    final title = l.dlsCustomName(settings.customDirs.length + 1);
    await ref
        .read(downloadSettingsProvider.notifier)
        .addCustomDir(uri, title);
    if (!mounted) return;
    showIosToast(context, message: l.dlsDirAdded(title));
    await _load();
  }

  Future<void> _removeCustom(_Location loc) async {
    if (!loc.id.startsWith(kFolderCustomPrefix)) return;
    await ref
        .read(downloadSettingsProvider.notifier)
        .removeCustomDir(loc.id.substring(kFolderCustomPrefix.length));
    if (!mounted) return;
    await _load();
  }

  /// Display title for a location, localized for the built-in roots.
  String _titleFor(AppLocalizations l, _Location loc) {
    if (loc.customTitle != null) return loc.customTitle!;
    switch (loc.id) {
      case kFolderChapters:
        return l.dlsChaptersName;
      case kFolderPublic:
        return l.dlsPublicName;
      case kFolderDocuments:
        return l.dlsDocumentsName;
      default:
        return l.dlsCustomName(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = ref.watch(downloadSettingsProvider);

    // Custom folders finishing their async load from SharedPreferences after
    // this screen opened still show up without needing to leave and re-enter.
    if (!_loading) {
      final wanted = [
        for (final d in settings.customDirs)
          '$kFolderCustomPrefix${d.uri}',
      ];
      final shown = [
        for (final loc in _locations)
          if (loc.isCustom) loc.id,
      ];
      var same = wanted.length == shown.length;
      if (same) {
        for (var i = 0; i < wanted.length; i++) {
          if (wanted[i] != shown[i]) {
            same = false;
            break;
          }
        }
      }
      if (!same) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _load();
        });
      }
    }

    return Scaffold(
      appBar: SettingsAppBar(title: l.dlsDirsTitle),
      body: Stack(
        children: [
          Positioned.fill(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      8,
                      12,
                      MediaQuery.paddingOf(context).bottom + 110,
                    ),
                    children: [
                      for (final loc in _locations)
                        _StorageCard(
                          title: _titleFor(l, loc),
                          location: loc,
                          selected: settings.downloadsFolder == loc.id,
                          onRemove: loc.isCustom
                              ? () => _removeCustom(loc)
                              : null,
                        ),
                    ],
                  ),
          ),
          Positioned(
            right: 20,
            bottom: MediaQuery.paddingOf(context).bottom + 24,
            child: _AddFab(
              label: l.dlsAdd,
              onTap: _showAddSheet,
            ),
          ),
        ],
      ),
    );
  }
}

/// M3 rounded-rectangle "+ Add" action button.
class _AddFab extends StatelessWidget {
  const _AddFab({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hsl = HSLColor.fromColor(cs.primary);
    // Dark-scheme `primary` is tone-80 (pastel peach for warm presets); bring
    // it back to a vivid tone ~66 so the FAB reads as saturated orange/accent
    // with dark ink rather than washed-out pastel. Monochrome stays greyscale.
    final vivid = cs.brightness == Brightness.dark && hsl.saturation >= 0.08;
    final bg = vivid
        ? hsl
            .withLightness(0.66)
            .withSaturation(hsl.saturation.clamp(0.0, 0.95))
            .toColor()
        : cs.primary;
    final ink = vivid ? const Color(0xFF2B1708) : cs.onPrimary;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      elevation: 6,
      shadowColor: Colors.black38,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(MdiIcons.plus, size: 24, color: ink),
              const SizedBox(width: 20),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card for one location: flush-left title and sans-serif path, horizontal
/// capacity row, write-permission warning when applicable, and bottom
/// captions for the default marker and uninstall note.
class _StorageCard extends StatelessWidget {
  const _StorageCard({
    required this.title,
    required this.location,
    required this.selected,
    this.onRemove,
  });

  /// Localized display title, resolved by the parent at build time.
  final String title;
  final _Location location;

  /// Whether this is the folder chapters currently download to.
  final bool selected;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        dark ? const Color(0xFF3B2E25) : cs.outlineVariant;
    final pathColor = dark ? const Color(0xFFF2ECE8) : cs.onSurface;
    final captionColor = dark ? const Color(0xFFC9C2BC) : cs.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onRemove != null)
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        tooltip: l.remove,
                        icon: Icon(
                          MdiIcons.deleteOutline,
                          size: 20,
                          color: cs.onSurfaceVariant,
                        ),
                        // Never remove the folder downloads currently
                        // write to — switch the default first.
                        onPressed: selected ? null : onRemove,
                      ),
                    ),
                ],
              ),
              if (location.path.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  location.path,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: pathColor,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              _CapacityStat(path: location.path),
              if (!location.writable)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        MdiIcons.alertOutline,
                        size: 14,
                        color: cs.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l.dlsNoWritePermission,
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.3,
                            color: cs.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              if (selected) ...[
                Text(
                  l.dlsDefaultCaption,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: captionColor,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                l.dlsWarning,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: captionColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal free-space row: "X available" on the left and a thick pill
/// capacity track on the right (~46% of the card's inner width), or a muted
/// note when capacity stats can't be read for this location.
class _CapacityStat extends StatefulWidget {
  const _CapacityStat({required this.path});

  final String path;

  @override
  State<_CapacityStat> createState() => _CapacityStatState();
}

class _CapacityStatState extends State<_CapacityStat> {
  late Future<StorageStats?> _future;

  @override
  void initState() {
    super.initState();
    _future = getStorageStats(widget.path);
  }

  @override
  void didUpdateWidget(covariant _CapacityStat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _future = getStorageStats(widget.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    if (widget.path.isEmpty) {
      return Text(
        l.dlsNoStats,
        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
      );
    }
    return FutureBuilder<StorageStats?>(
      future: _future,
      builder: (context, snapshot) {
        // Don't flash "Not available" while StatFs is still in flight.
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(height: 20);
        }
        final stats = snapshot.data;
        if (stats == null || stats.totalBytes <= 0) {
          return Text(
            l.dlsNoStats,
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final barWidth =
                (constraints.maxWidth * 0.46).clamp(64.0, 220.0).toDouble();
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    l.dlsAvailable(_formatBytes(stats.freeBytes)),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: dark
                          ? const Color(0xFFF2ECE8)
                          : cs.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: barWidth,
                  height: 10,
                  child: _StorageBar(
                    fraction: stats.usedFraction,
                    trackColor: dark
                        ? const Color(0xFF5C3619)
                        : cs.primary.withValues(alpha: 0.18),
                    fillColor:
                        dark ? const Color(0xFFF5A66E) : cs.primary,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

/// Pill track with rounded active fill and an M3-style stop dot at the right.
/// A tiny non-zero used fraction still paints a visible active dot on the left.
class _StorageBar extends StatelessWidget {
  const _StorageBar({
    required this.fraction,
    required this.trackColor,
    required this.fillColor,
  });

  final double fraction;
  final Color trackColor;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final f = fraction.clamp(0.0, 1.0);
        final fillWidth = f <= 0
            ? 0.0
            : (w * f).clamp(10.0, w > 10 ? w : 10.0).toDouble();

        return Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (fillWidth > 0)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: fillWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fillColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            Positioned(
              right: 3,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: fillColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
