import 'package:equatable/equatable.dart';

/// Feature flags fetched from the backend /config endpoint.
///
/// In V1 (MVP), all flags default to false.
/// This class is immutable — always create new instances.
///
/// Future SaaS activation: set enable_saas_mode=true in the database.
/// The next time the app boots, it will load the SaaS module automatically.
class FeatureFlags extends Equatable {
  /// When true: SaaS features become available (multi-tenant, admin dash, etc.)
  /// When false (default): App behaves as standalone-only product.
  final bool enableSaasMode;

  /// When true: Stripe payment flows become accessible.
  /// When false (default): No payment UI shown anywhere.
  final bool enablePayments;

  /// When true: Advanced analytics dashboard available.
  final bool enableAdvancedAnalytics;

  /// When true: Remote policy push from admin available.
  final bool enableRemotePolicy;

  const FeatureFlags({
    this.enableSaasMode = false,
    this.enablePayments = false,
    this.enableAdvancedAnalytics = false,
    this.enableRemotePolicy = false,
  });

  factory FeatureFlags.fromJson(Map<String, dynamic> json) {
    return FeatureFlags(
      enableSaasMode: json['enable_saas_mode'] as bool? ?? false,
      enablePayments: json['enable_payments'] as bool? ?? false,
      enableAdvancedAnalytics: json['enable_advanced_analytics'] as bool? ?? false,
      enableRemotePolicy: json['enable_remote_policy'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'enable_saas_mode': enableSaasMode,
    'enable_payments': enablePayments,
    'enable_advanced_analytics': enableAdvancedAnalytics,
    'enable_remote_policy': enableRemotePolicy,
  };

  @override
  List<Object?> get props => [
    enableSaasMode,
    enablePayments,
    enableAdvancedAnalytics,
    enableRemotePolicy,
  ];

  @override
  String toString() => 'FeatureFlags('
      'saas=$enableSaasMode, '
      'payments=$enablePayments, '
      'analytics=$enableAdvancedAnalytics, '
      'remotePolicy=$enableRemotePolicy)';
}
