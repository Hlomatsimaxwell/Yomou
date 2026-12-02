import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yomou/core/app_update/app_update_service.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

Future<void> showAppUpdateDialog(
  BuildContext context,
  WidgetRef ref, {
  AppUpdateInfo? update,
}) async {
  if (!Platform.isAndroid) {
    final info = update ?? ref.read(appUpdateProvider).valueOrNull;
    if (info == null) return;
    final uri = Uri.parse(info.apkUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return;
  }

  final info = update ?? ref.read(appUpdateProvider).valueOrNull;
  if (info == null) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    builder: (ctx) => _AppUpdateSheet(initial: info),
  );
}

class _AppUpdateSheet extends ConsumerWidget {
  const _AppUpdateSheet({required this.initial});
  final AppUpdateInfo initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final download = ref.watch(appUpdateDownloadProvider);
    final controller = ref.read(appUpdateDownloadProvider.notifier);
    final forThisVersion = download.version == initial.version;
    final status = forThisVersion ? download.status : AppUpdateDownloadStatus.idle;
    final progress = forThisVersion ? download.progress : 0.0;
    final error = forThisVersion ? download.error : null;

    String subtitle;
    switch (status) {
      case AppUpdateDownloadStatus.downloading:
        subtitle = progress >= 0
            ? 'Downloading ${(progress * 100).clamp(0, 100).toStringAsFixed(0)}%'
            : 'Downloading...';
        break;
      case AppUpdateDownloadStatus.readyToInstall:
        subtitle = 'v${initial.version} ready to install';
        break;
      case AppUpdateDownloadStatus.failed:
        subtitle = error ?? 'Download failed';
        break;
      case AppUpdateDownloadStatus.idle:
        subtitle = 'New version v${initial.version} is available';
        break;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'App update',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
            if (status == AppUpdateDownloadStatus.downloading) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(value: progress >= 0 ? progress : null),
            ],
            if (initial.releaseNotes.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: SingleChildScrollView(
                  child: Text(
                    initial.releaseNotes.trim(),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                if (status == AppUpdateDownloadStatus.downloading)
                  TextButton(
                    onPressed: controller.cancel,
                    child: const Text('Cancel'),
                  )
                else
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.cancel),
                  ),
                const Spacer(),
                if (status == AppUpdateDownloadStatus.readyToInstall)
                  FilledButton(
                    onPressed: () async {
                      final canInstall = await AppUpdateService.canInstallPackages();
                      if (!canInstall && context.mounted) {
                        await showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
                          builder: (c) => SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Allow install', style: Theme.of(c).textTheme.titleMedium),
                                  const SizedBox(height: 8),
                                  const Text('Allow Yomou to install unknown apps, then tap Install again.'),
                                  const SizedBox(height: 16),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: FilledButton(
                                      onPressed: () {
                                        Navigator.of(c).pop();
                                        AppUpdateService.openInstallSettings();
                                      },
                                      child: const Text('Open settings'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                        return;
                      }
                      await controller.install();
                    },
                    child: const Text('Install'),
                  )
                else if (status == AppUpdateDownloadStatus.downloading)
                  const FilledButton(onPressed: null, child: Text('Downloading'))
                else
                  FilledButton(
                    onPressed: () async {
                      await controller.start(initial);
                    },
                    child: Text(status == AppUpdateDownloadStatus.failed ? 'Retry' : 'Download'),
                  ),
              ],
            ),
            if (status == AppUpdateDownloadStatus.failed) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    final uri = Uri.parse(initial.apkUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  child: const Text('Open in browser'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
