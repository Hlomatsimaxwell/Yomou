import 'dart:async';
import 'dart:io';

/// Lightweight connectivity probe (no plugin dependency).
///
/// Used to fail fast when the device is clearly offline or a VPN tunnel is
/// stalled, while still allowing local/LAN hosts and cached fallbacks.
class NetworkState {
  NetworkState._();

  /// User-controlled offline mode (separate from real connectivity).
  static bool manualOffline = false;

  static bool? _lastOnline;
  static DateTime? _lastChecked;
  static Future<bool>? _inFlight;

  static const _cacheTtl = Duration(seconds: 3);
  static const _probeTimeout = Duration(seconds: 2);

  /// Real connectivity probe (ignores manual mode).
  static Future<bool> isOffline() async => !(await isOnline());

  /// Whether remote (non-local) network requests should be blocked.
  static Future<bool> shouldBlockRemote() async => manualOffline || await isOffline();

  static Future<bool> isOnline() async {
    final now = DateTime.now();
    final cached = _lastOnline;
    final checked = _lastChecked;
    if (cached != null && checked != null && now.difference(checked) < _cacheTtl) {
      return cached;
    }
    final running = _inFlight;
    if (running != null) return running;
    final future = _probe();
    _inFlight = future;
    try {
      final value = await future;
      _lastOnline = value;
      _lastChecked = DateTime.now();
      return value;
    } finally {
      if (identical(_inFlight, future)) _inFlight = null;
    }
  }

  static Future<bool> _probe() async {
    try {
      final result = await InternetAddress.lookup('dns.google')
          .timeout(_probeTimeout);
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      // DNS may be blocked on some networks; try a direct IP socket connect.
    }
    try {
      final socket = await Socket.connect('1.1.1.1', 53, timeout: _probeTimeout);
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool isLocalHost(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host.isEmpty) return true; // relative URL resolved by Dio baseUrl later
    if (host == 'localhost' || host == '::1') return true;
    final ip = InternetAddress.tryParse(host);
    if (ip == null) {
      return host.endsWith('.local') || host.endsWith('.lan');
    }
    if (ip.isLoopback) return true;
    final bytes = ip.rawAddress;
    if (bytes.length == 4) {
      final a = bytes[0];
      final b = bytes[1];
      if (a == 10) return true; // 10.0.0.0/8
      if (a == 127) return true;
      if (a == 192 && b == 168) return true; // 192.168.0.0/16
      if (a == 172 && b >= 16 && b <= 31) return true; // 172.16.0.0/12
      if (a == 169 && b == 254) return true; // link-local
    }
    // IPv6 ULA/link-local
    if (bytes.length == 16) {
      final first = bytes[0];
      if ((first & 0xfe) == 0xfc) return true; // fc00::/7
      if (first == 0xfe && (bytes[1] & 0xc0) == 0x80) return true; // fe80::/10
    }
    return false;
  }

  static bool isLocalUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return isLocalHost(uri);
  }
}

class OfflineException implements Exception {
  const OfflineException([this.message = 'No internet connection']);
  final String message;
  @override
  String toString() => message;
}
