import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the latest available APK download URL and version name.
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.version,
    required this.apkUrl,
    required this.assetName,
    required this.releaseNotes,
  });

  final String version;
  final String apkUrl;
  final String assetName;
  final String releaseNotes;
}

enum AppUpdateDownloadStatus {
  idle,
  downloading,
  readyToInstall,
  failed,
}

class AppUpdateDownloadState {
  const AppUpdateDownloadState({
    required this.status,
    this.progress = 0,
    this.downloadId,
    this.version,
    this.apkUrl,
    this.assetName,
    this.localPath,
    this.error,
  });

  final AppUpdateDownloadStatus status;
  final double progress; // 0..1, -1 for indeterminate
  final int? downloadId;
  final String? version;
  final String? apkUrl;
  final String? assetName;
  final String? localPath;
  final String? error;

  bool get isDownloading => status == AppUpdateDownloadStatus.downloading;
  bool get isReady => status == AppUpdateDownloadStatus.readyToInstall;

  AppUpdateDownloadState copyWith({
    AppUpdateDownloadStatus? status,
    double? progress,
    int? downloadId,
    bool clearDownloadId = false,
    String? version,
    String? apkUrl,
    String? assetName,
    String? localPath,
    bool clearLocalPath = false,
    String? error,
    bool clearError = false,
  }) {
    return AppUpdateDownloadState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      downloadId: clearDownloadId ? null : (downloadId ?? this.downloadId),
      version: version ?? this.version,
      apkUrl: apkUrl ?? this.apkUrl,
      assetName: assetName ?? this.assetName,
      localPath: clearLocalPath ? null : (localPath ?? this.localPath),
      error: clearError ? null : (error ?? this.error),
    );
  }

  static const idle = AppUpdateDownloadState(status: AppUpdateDownloadStatus.idle);
}

class _UpdatePrefs {
  static const _key = 'app_update.download';

  static Future<void> save(AppUpdateDownloadState s) async {
    if (s.downloadId == null || s.version == null || s.apkUrl == null) {
      await clear();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'downloadId': s.downloadId,
        'version': s.version,
        'apkUrl': s.apkUrl,
        'assetName': s.assetName,
        'status': s.status.name,
      }),
    );
  }

  static Future<Map<String, dynamic>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (_) {}
    return null;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

/// Checks GitHub releases for a newer Yomou build and exposes the result.
class AppUpdateService {
  AppUpdateService._();

  static const _repo = 'Hlomatsimaxwell/Yomou';
  static const _api = 'https://api.github.com/repos/$_repo/releases/latest';
  static const _channel = MethodChannel('com.hlomatsi.yomou/app_update');

  static Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentVersion = info.version;
      final dio = Dio();
      final res = await dio.get<Map<String, dynamic>>(_api);
      if (res.statusCode != 200 || res.data == null) return null;
      final tag = (res.data!['tag_name'] as String? ?? '').replaceFirst('v', '');
      if (!_isNewer(tag, currentVersion)) return null;

      final arch = _deviceArch();
      final assets = (res.data!['assets'] as List?) ?? const [];
      Map<String, dynamic>? match;
      for (final a in assets) {
        final map = a as Map<String, dynamic>;
        final name = (map['name'] as String? ?? '').toLowerCase();
        if (!name.endsWith('.apk')) continue;
        if (arch == 'arm64' && name.contains('arm64')) {
          match = map;
          break;
        }
        if (arch == 'x86_64' && (name.contains('x86_64') || name.contains('x86'))) {
          match = map;
          break;
        }
      }
      if (match == null) {
        for (final a in assets) {
          final map = a as Map<String, dynamic>;
          final name = (map['name'] as String? ?? '').toLowerCase();
          if (name.contains('universal') && name.endsWith('.apk')) {
            match = map;
            break;
          }
        }
      }
      if (match == null) {
        for (final a in assets) {
          final map = a as Map<String, dynamic>;
          final name = (map['name'] as String? ?? '').toLowerCase();
          if (name.endsWith('.apk')) {
            match = map;
            break;
          }
        }
      }
      if (match == null) return null;
      final url = match['browser_download_url'] as String?;
      if (url == null || url.isEmpty) return null;
      final assetName = match['name'] as String? ?? 'Yomou-$tag.apk';
      final notes = res.data!['body'] as String? ?? '';
      return AppUpdateInfo(
        version: tag,
        apkUrl: url,
        assetName: assetName,
        releaseNotes: notes,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('AppUpdate check failed: $e');
      return null;
    }
  }

  static String _deviceArch() {
    if (Platform.isAndroid) {
      final abi = Platform.version.toLowerCase();
      if (abi.contains('arm64') || abi.contains('aarch64')) return 'arm64';
      if (abi.contains('x64') || abi.contains('x86_64')) return 'x86_64';
      final os = Platform.operatingSystemVersion.toLowerCase();
      if (os.contains('aarch64') || os.contains('arm64')) return 'arm64';
      if (os.contains('x86_64')) return 'x86_64';
    }
    return 'universal';
  }

  /// Whether [installed] is the same as or newer than [downloaded], meaning
  /// the downloaded update has already been applied on this device.
  static bool isInstalledAtLeast(String downloaded, String installed) {
    return !_isNewer(downloaded, installed);
  }

  static bool _isNewer(String candidate, String current) {
    final c = _segments(candidate);
    final o = _segments(current);
    final n = c.length > o.length ? c.length : o.length;
    for (var i = 0; i < n; i++) {
      final cv = i < c.length ? c[i] : 0;
      final ov = i < o.length ? o[i] : 0;
      if (cv != ov) return cv > ov;
    }
    return false;
  }

  static List<int> _segments(String v) {
    final cleaned = v.replaceAll(RegExp(r'[^0-9.]'), '');
    return cleaned.split('.').map((s) => int.tryParse(s) ?? 0).toList();
  }

  static Future<int> startDownload(AppUpdateInfo info) async {
    final id = await _channel.invokeMethod<int>('download', {
      'url': info.apkUrl,
      'fileName': info.assetName,
      'title': 'Yomou ${info.version}',
      'description': 'Downloading update',
    });
    return id ?? -1;
  }

  static Future<Map<String, dynamic>?> queryDownload(int id) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('query', {'id': id});
      return res?.cast<String, dynamic>();
    } catch (e) {
      if (kDebugMode) debugPrint('AppUpdate query failed: $e');
      return null;
    }
  }

  static Future<bool> installDownload(int id) async {
    final ok = await _channel.invokeMethod<bool>('install', {'id': id});
    return ok ?? false;
  }

  static Future<bool> cancelDownload(int id) async {
    final ok = await _channel.invokeMethod<bool>('cancel', {'id': id});
    return ok ?? false;
  }

  static Future<bool> canInstallPackages() async {
    final ok = await _channel.invokeMethod<bool>('canInstallPackages');
    return ok ?? true;
  }

  static Future<void> openInstallSettings() async {
    await _channel.invokeMethod<void>('openInstallSettings');
  }
}

class AppUpdateDownloadController extends StateNotifier<AppUpdateDownloadState> {
  AppUpdateDownloadController(this.ref) : super(AppUpdateDownloadState.idle) {
    _restore();
  }

  final Ref ref;
  Timer? _timer;

  Future<void> _restore() async {
    if (!Platform.isAndroid) return;
    final saved = await _UpdatePrefs.load();
    final id = saved?['downloadId'];
    final version = saved?['version']?.toString();
    final apkUrl = saved?['apkUrl']?.toString();
    final assetName = saved?['assetName']?.toString();
    if (id is! int || version == null || apkUrl == null) return;
    // The update may have already been installed before this controller was
    // created (e.g. the app was closed during the install prompt). Drop the
    // stale download state so the update badge doesn't linger.
    if (await _isInstalledAtLeast(version)) {
      await _UpdatePrefs.clear();
      return;
    }
    state = state.copyWith(
      status: AppUpdateDownloadStatus.downloading,
      progress: -1,
      downloadId: id,
      version: version,
      apkUrl: apkUrl,
      assetName: assetName,
      clearError: true,
    );
    await _refresh();
    _startPolling();
  }

  Future<bool> _isInstalledAtLeast(String downloadedVersion) async {
    try {
      final info = await PackageInfo.fromPlatform();
      // True when the installed version is the same as (or newer than) the
      // downloaded one, i.e. the update has already been installed.
      return AppUpdateService.isInstalledAtLeast(downloadedVersion, info.version);
    } catch (_) {
      return false;
    }
  }

  Future<void> start(AppUpdateInfo info) async {
    if (!Platform.isAndroid) return;
    if (state.isDownloading && state.version == info.version) return;
    try {
      final id = await AppUpdateService.startDownload(info);
      if (id <= 0) throw Exception('Failed to start download');
      state = AppUpdateDownloadState(
        status: AppUpdateDownloadStatus.downloading,
        progress: -1,
        downloadId: id,
        version: info.version,
        apkUrl: info.apkUrl,
        assetName: info.assetName,
      );
      await _UpdatePrefs.save(state);
      _startPolling();
      await _refresh();
    } catch (e) {
      state = AppUpdateDownloadState(
        status: AppUpdateDownloadStatus.failed,
        version: info.version,
        apkUrl: info.apkUrl,
        assetName: info.assetName,
        error: e.toString(),
      );
      await _UpdatePrefs.clear();
    }
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 900), (_) => _refresh());
  }

  Future<void> _refresh() async {
    final id = state.downloadId;
    if (id == null) return;
    final Map<String, dynamic>? info;
    try {
      info = await AppUpdateService.queryDownload(id);
    } catch (_) {
      return;
    }
    if (info == null) return;
    final status = info['status'] as String? ?? 'unknown';
    final bytes = (info['bytesDownloaded'] as num?)?.toInt() ?? 0;
    final total = (info['bytesTotal'] as num?)?.toInt() ?? -1;
    final localUri = info['localUri']?.toString();
    final localPath = info['localPath']?.toString();
    final reason = info['reason']?.toString();

    if (status == 'successful') {
      final path = localPath ?? localUri;
      final exists = path != null && await _localExists(path);
      if (!exists) {
        _timer?.cancel();
        state = AppUpdateDownloadState(
          status: AppUpdateDownloadStatus.failed,
          version: state.version,
          apkUrl: state.apkUrl,
          assetName: state.assetName,
          error: 'Downloaded APK was not found. Please download again.',
        );
        await _UpdatePrefs.clear();
        return;
      }
      _timer?.cancel();
      state = state.copyWith(
        status: AppUpdateDownloadStatus.readyToInstall,
        progress: 1,
        localPath: localPath ?? localUri,
        clearError: true,
      );
      await _UpdatePrefs.save(state);
      return;
    }

    if (status == 'failed' || status == 'missing') {
      _timer?.cancel();
      state = AppUpdateDownloadState(
        status: AppUpdateDownloadStatus.failed,
        version: state.version,
        apkUrl: state.apkUrl,
        assetName: state.assetName,
        error: reason == null || reason.isEmpty ? 'Download failed' : reason,
      );
      await _UpdatePrefs.clear();
      return;
    }

    if (status == 'running' || status == 'pending' || status == 'paused') {
      final progress = total > 0 ? (bytes / total).clamp(0.0, 1.0) : -1.0;
      state = state.copyWith(
        status: AppUpdateDownloadStatus.downloading,
        progress: progress,
        clearError: true,
      );
    }
  }

  Future<bool> _localExists(String path) async {
    try {
      if (path.startsWith('file://')) {
        return await File(Uri.parse(path).toFilePath()).exists();
      }
      if (path.startsWith('/')) return await File(path).exists();
    } catch (_) {}
    return true; // content URI, assume present; installer will report.
  }

  Future<bool> install() async {
    final id = state.downloadId;
    if (id == null) return false;
    final ok = await AppUpdateService.installDownload(id);
    if (!ok) {
      state = state.copyWith(
        status: AppUpdateDownloadStatus.failed,
        error: 'Could not start installer.',
      );
    }
    return ok;
  }

  Future<void> cancel() async {
    final id = state.downloadId;
    _timer?.cancel();
    if (id != null) {
      await AppUpdateService.cancelDownload(id);
    }
    state = AppUpdateDownloadState.idle;
    await _UpdatePrefs.clear();
  }

  void clearFailure() {
    if (state.status == AppUpdateDownloadStatus.failed) {
      state = AppUpdateDownloadState.idle;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final appUpdateProvider = FutureProvider<AppUpdateInfo?>((ref) async {
  return AppUpdateService.checkForUpdate();
});

final appUpdateDownloadProvider =
    StateNotifierProvider<AppUpdateDownloadController, AppUpdateDownloadState>(
  AppUpdateDownloadController.new,
);
