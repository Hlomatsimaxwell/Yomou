import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yomou/core/backup/saf_directory_picker.dart';
import 'package:yomou/core/widgets/ios/ios_toast.dart';
import 'package:yomou/core/widgets/responsive.dart';
import 'package:yomou/features/settings/providers/download_settings_provider.dart';
import 'package:yomou/features/settings/screens/manga_directories_screen.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';
import 'package:yomou/widgets/m3_components.dart';

/// Settings > Downloads: where chapters and pages are stored, the download
/// format preference and the cellular-network policy.
class DownloadsSettingsScreen extends ConsumerWidget {
  const DownloadsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(downloadSettingsProvider);
    final notifier = ref.read(downloadSettingsProvider.notifier);

    return Scaffold(
      appBar: SettingsAppBar(title: l.downloads),
      body: CappedContentWidth(child: ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _row(
          context: context,
          icon: MdiIcons.folderOpenOutline,
          title: l.dlsDirsTitle,
          subtitle: Text(l.dlsDirsCount(3 + s.customDirs.length)),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MangaDirectoriesScreen(),
              ),
            );
          },
        ),
        _row(
          context: context,
          icon: MdiIcons.folderOutline,
          title: l.dlsFolderTitle,
          subtitle: _resolvedPath(s.downloadsFolder, l.dlsNotSet),
          onTap: () => _showFolderPicker(context, l, s, notifier),
        ),
        _row(
          context: context,
          icon: MdiIcons.fileOutline,
          title: l.dlsFormatTitle,
          subtitle: Text(_formatLabel(l, s.preferredFormat)),
          onTap: () => _showFormatPicker(context, l, s, notifier),
        ),
        _row(
          context: context,
          icon: MdiIcons.wifiStrength3,
          title: l.dlsNetworkTitle,
          subtitle: Text(_networkLabel(l, s.cellularNetwork)),
          onTap: () => _showNetworkPicker(context, l, s, notifier),
        ),
        _infoBlock(context, l),
        M3SectionHeader(title: l.dlsSectionSaving),
        _row(
          context: context,
          icon: MdiIcons.contentSaveOutline,
          title: l.dlsSaveDirTitle,
          subtitle: _resolvedPath(s.defaultPageSaveDir, l.dlsNotSet),
          onTap: () => _pickPageSaveDir(context, notifier),
        ),
        SwitchListTile(
          title: Text(l.dlsAskDirTitle),
          subtitle: Text(l.dlsAskDirSubtitle),
          value: s.askDestinationEveryTime,
          onChanged: (_) => notifier.setAskDestinationEveryTime(
            !s.askDestinationEveryTime,
          ),
        ),
        const SizedBox(height: 24),
      ],
    )),
    );
  }

  Widget _row({
    required BuildContext context,
    required IconData icon,
    required String title,
    required Widget subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Icon(icon, size: 26),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: subtitle,
      ),
      trailing: Icon(
        MdiIcons.chevronRight,
        color: Theme.of(context).colorScheme.outline,
      ),
      onTap: onTap,
    );
  }

  Widget _infoBlock(BuildContext context, AppLocalizations l) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              MdiIcons.informationOutline,
              size: 18,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l.dlsInfoBody,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatLabel(AppLocalizations l, String format) {
    switch (format) {
      case kFormatSingleCbz:
        return l.dlsFormatCbz;
      case kFormatMultipleCbz:
        return l.dlsFormatCbzs;
      default:
        return l.dlsFormatAuto;
    }
  }

  String _networkLabel(AppLocalizations l, String policy) {
    switch (policy) {
      case kNetworkAllow:
        return l.dlsNetworkAllow;
      case kNetworkDeny:
        return l.dlsNetworkDeny;
      default:
        return l.dlsNetworkAsk;
    }
  }

  /// Subtitle for rows that point at a real directory: shows the resolved
  /// file-system path (tree URIs are resolved natively), falling back to
  /// [fallback] while resolving or when the location can't be resolved.
  Widget _resolvedPath(String id, String fallback) {
    return FutureBuilder<String?>(
      future: resolveDownloadLocationPath(id),
      builder: (context, snapshot) {
        final path = snapshot.data;
        return Text(
          (path == null || path.isEmpty) ? fallback : path,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }

  /// Opens the system folder picker and stores the picked folder as the
  /// default destination for saved pages.
  Future<void> _pickPageSaveDir(
    BuildContext context,
    DownloadSettingsNotifier notifier,
  ) async {
    final uri = await pickBackupDirectory();
    if (uri == null || !context.mounted) return;
    final id = '$kFolderCustomPrefix$uri';
    await notifier.setDefaultPageSaveDir(id);
    // Keep saved pages out of the gallery's media scanner.
    await markDirAsNoMedia(id);
  }

  List<(String, String)> _folderOptions(AppLocalizations l, DownloadSettings s) {
    return [
      (kFolderChapters, l.dlsFolderChapters),
      (kFolderPublic, l.dlsFolderPublic),
      (kFolderDocuments, l.dlsFolderDocuments),
      for (final d in s.customDirs)
        ('$kFolderCustomPrefix${d.uri}', l.dlsFolderCustom(d.title)),
    ];
  }

  Future<void> _showFolderPicker(
    BuildContext context,
    AppLocalizations l,
    DownloadSettings s,
    DownloadSettingsNotifier notifier,
  ) {
    return _showPicker(
      context: context,
      title: l.dlsFolderTitle,
      options: _folderOptions(l, s),
      selected: s.downloadsFolder,
      onSelect: (folderId) async {
        // Never point chapter downloads at a folder Yomou can't actually
        // write to (e.g. an unmounted SD card or a SAF tree outside our grant).
        final path = await resolveDownloadLocationPath(folderId);
        if (!context.mounted) return;
        if (path == null ||
            path.isEmpty ||
            !await isDirWritable(path)) {
          if (!context.mounted) return;
          showIosToast(context, message: l.dlsNoWritePermission);
          return;
        }
        await notifier.setDownloadsFolder(folderId);
        await markDirAsNoMedia(folderId);
      },
    );
  }

  Future<void> _showFormatPicker(
    BuildContext context,
    AppLocalizations l,
    DownloadSettings s,
    DownloadSettingsNotifier notifier,
  ) {
    final options = [
      (kFormatAuto, l.dlsFormatAuto),
      (kFormatSingleCbz, l.dlsFormatCbz),
      (kFormatMultipleCbz, l.dlsFormatCbzs),
    ];
    return _showPicker(
      context: context,
      title: l.dlsFormatTitle,
      options: options,
      selected: s.preferredFormat,
      onSelect: notifier.setPreferredFormat,
    );
  }

  Future<void> _showNetworkPicker(
    BuildContext context,
    AppLocalizations l,
    DownloadSettings s,
    DownloadSettingsNotifier notifier,
  ) {
    final options = [
      (kNetworkAllow, l.dlsNetworkAllow),
      (kNetworkAsk, l.dlsNetworkAsk),
      (kNetworkDeny, l.dlsNetworkDeny),
    ];
    return _showPicker(
      context: context,
      title: l.dlsNetworkTitle,
      options: options,
      selected: s.cellularNetwork,
      onSelect: notifier.setCellularNetwork,
    );
  }

  /// Shared option-sheet used by every picker: a row per option with an accent
  /// check on the selected one. Tapping a row applies it and closes the sheet,
  /// so there is no Cancel to offer.
  Future<void> _showPicker({
    required BuildContext context,
    required String title,
    required List<(String, String)> options,
    required String selected,
    required Future<void> Function(String) onSelect,
  }) async {
    final picked = await showM3OptionSheet<String>(
      context,
      title: title,
      options: options,
      selected: selected,
    );
    if (picked == null || !context.mounted) return;
    await onSelect(picked);
  }
}