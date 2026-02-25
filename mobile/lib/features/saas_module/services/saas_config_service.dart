import '../../../core/config/feature_flags.dart';

/// SaaS configuration service — shell implementation for V1.
///
/// In V1: All methods are no-ops. The class exists so the DI container
/// can register it without needing conditional compilation.
///
/// Future: This service will handle:
/// - Multi-tenant organization management
/// - Remote policy synchronization
/// - Team/family member management
/// - Analytics data aggregation
class SaasConfigService {
  final FeatureFlags _flags;

  SaasConfigService(this._flags);

  /// Returns true if SaaS mode is active for this app instance.
  bool get isSaasActive => _flags.enableSaasMode;

  /// No-op in V1. In SaaS mode: fetches org settings from backend.
  Future<void> syncOrganizationSettings() async {
    if (!isSaasActive) return;
    // TODO: Implement in SaaS sprint
    throw UnimplementedError('SaaS organization sync not yet implemented');
  }

  /// No-op in V1. In SaaS mode: pushes usage reports to admin dashboard.
  Future<void> pushUsageReport() async {
    if (!isSaasActive) return;
    // TODO: Implement in SaaS sprint
    throw UnimplementedError('SaaS usage reporting not yet implemented');
  }

  /// No-op in V1. In SaaS mode: applies remote blocking policies.
  Future<void> applyRemotePolicy(Map<String, dynamic> policy) async {
    if (!isSaasActive) return;
    // TODO: Implement in SaaS sprint
    throw UnimplementedError('SaaS remote policy not yet implemented');
  }
}
