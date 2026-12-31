import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:yomou/core/security/app_lock.dart';
import 'package:yomou/features/settings/providers/appearance_provider.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

/// Full-screen cover shown above every route while the app is locked. Triggers
/// the OS lock prompt (fingerprint / face / device PIN) and falls back to a
/// retry button if the prompt is dismissed.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  bool _promptedOnce = false;
  bool _prompting = false;
  bool? _available;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybePrompt());
  }

  Future<void> _maybePrompt({bool force = false}) async {
    if (_prompting) return;
    if (_promptedOnce && !force) return;
    _promptedOnce = true;

    setState(() => _prompting = true);
    final controller = ref.read(appLockProvider.notifier);
    final available = await controller.isBiometricAvailable();
    if (!mounted) return;
    setState(() => _available = available);

    final l = AppLocalizations.of(context);
    await controller.authenticate(
      reason: l.appLockBiometricReason,
      biometricOnly: false,
    );
    if (!mounted) return;
    setState(() => _prompting = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final lock = ref.watch(appLockProvider);
    final busy = _prompting || lock.authenticating;

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(MdiIcons.lockOutline, size: 48, color: cs.primary),
                const SizedBox(height: 20),
                Text(
                  l.appearanceProtectApp,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _available == false
                      ? l.appLockUnavailable
                      : l.appLockSystemSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                if (_available == false)
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(appearanceSettingsProvider.notifier)
                          .setProtectApp(false);
                      ref.read(appLockProvider.notifier).setLocked(false);
                    },
                    child: Text(l.appLockTurnOff),
                  )
                else
                  FilledButton.icon(
                    onPressed: busy ? null : () => _maybePrompt(force: true),
                    icon: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(MdiIcons.fingerprint),
                    label: Text(l.appLockUnlock),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
