import 'package:equatable/equatable.dart';

/// Base class for all domain-level failures.
/// Uses sealed-class style for exhaustive handling.
abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

// ─── Network Failures ─────────────────────────────────────────────────────────

class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'No internet connection. Please check your network.',
    super.code = 'NETWORK_ERROR',
  });
}

class TimeoutFailure extends Failure {
  const TimeoutFailure({
    super.message = 'Request timed out. Please try again.',
    super.code = 'TIMEOUT',
  });
}

class ServerFailure extends Failure {
  final int? statusCode;

  const ServerFailure({
    required super.message,
    this.statusCode,
    super.code = 'SERVER_ERROR',
  });

  @override
  List<Object?> get props => [...super.props, statusCode];
}

// ─── Auth Failures ────────────────────────────────────────────────────────────

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    super.message = 'Your session has expired. Please log in again.',
    super.code = 'UNAUTHORIZED',
  });
}

class GoogleSignInFailure extends Failure {
  const GoogleSignInFailure({
    super.message = 'Google sign-in was cancelled or failed.',
    super.code = 'GOOGLE_SIGN_IN_FAILED',
  });
}

class BiometricFailure extends Failure {
  const BiometricFailure({
    super.message = 'Biometric authentication failed.',
    super.code = 'BIOMETRIC_FAILED',
  });
}

class InvalidPinFailure extends Failure {
  const InvalidPinFailure({
    super.message = 'Incorrect PIN. Please try again.',
    super.code = 'INVALID_PIN',
  });
}

// ─── Data Failures ────────────────────────────────────────────────────────────

class CacheFailure extends Failure {
  const CacheFailure({
    super.message = 'Failed to load local data.',
    super.code = 'CACHE_ERROR',
  });
}

class ValidationFailure extends Failure {
  final Map<String, String>? fieldErrors;

  const ValidationFailure({
    required super.message,
    this.fieldErrors,
    super.code = 'VALIDATION_ERROR',
  });

  @override
  List<Object?> get props => [...super.props, fieldErrors];
}

// ─── Permission Failures ──────────────────────────────────────────────────────

class PermissionDeniedFailure extends Failure {
  final String permissionName;

  const PermissionDeniedFailure({
    required this.permissionName,
    super.message = 'Required permission was denied.',
    super.code = 'PERMISSION_DENIED',
  });

  @override
  List<Object?> get props => [...super.props, permissionName];
}

// ─── Schedule Failures ────────────────────────────────────────────────────────

class ScheduleOverlapFailure extends Failure {
  const ScheduleOverlapFailure({
    super.message = 'This schedule overlaps with an existing one.',
    super.code = 'SCHEDULE_OVERLAP',
  });
}

// ─── Unknown ──────────────────────────────────────────────────────────────────

class UnknownFailure extends Failure {
  const UnknownFailure({
    super.message = 'An unexpected error occurred.',
    super.code = 'UNKNOWN',
  });
}
