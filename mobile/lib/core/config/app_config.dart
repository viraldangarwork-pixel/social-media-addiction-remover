import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import 'feature_flags.dart';

/// Remote configuration fetched from /api/v1/config endpoint.
///
/// This drives the feature flag system. In V1, all flags default to false.
/// Setting enable_saas_mode=true on the server will activate SaaS features
/// without a new app release.
@singleton
class AppConfig {
  static const String _cacheKey = 'app_config_cache';
  static const Duration _cacheTtl = Duration(minutes: 15);

  final ApiClient _apiClient;
  final SharedPreferences _prefs;

  FeatureFlags _flags = const FeatureFlags();

  AppConfig(this._apiClient, this._prefs);

  /// Current feature flags (always available — never null).
  FeatureFlags get flags => _flags;

  /// Boot-time initialization: fetch remote config with cache fallback.
  Future<void> initialize() async {
    try {
      // Try loading from network
      final response = await _apiClient.get('/config');
      final data = response.data as Map<String, dynamic>;
      _flags = FeatureFlags.fromJson(data);

      // Cache for offline use
      await _prefs.setString(_cacheKey, jsonEncode(data));
      await _prefs.setInt(
        '${_cacheKey}_timestamp',
        DateTime.now().millisecondsSinceEpoch,
      );

      debugPrint('[AppConfig] Remote config loaded: $_flags');
    } catch (e) {
      // On failure, use cached config if available
      debugPrint('[AppConfig] Remote config fetch failed: $e — using cache/defaults');
      _loadFromCache();
    }
  }

  /// Reload config (call on app resume or manual refresh).
  Future<void> reload() => initialize();

  void _loadFromCache() {
    final cached = _prefs.getString(_cacheKey);
    if (cached == null) {
      _flags = const FeatureFlags(); // Safe defaults: all false
      return;
    }

    try {
      final cachedTimestamp = _prefs.getInt('${_cacheKey}_timestamp') ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - cachedTimestamp;

      if (age > _cacheTtl.inMilliseconds) {
        debugPrint('[AppConfig] Cache expired — using defaults');
        _flags = const FeatureFlags();
        return;
      }

      _flags = FeatureFlags.fromJson(jsonDecode(cached));
      debugPrint('[AppConfig] Loaded from cache: $_flags');
    } catch (e) {
      _flags = const FeatureFlags();
    }
  }
}
