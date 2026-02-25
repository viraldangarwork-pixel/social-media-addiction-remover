import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

/// Abstract contract for authentication operations.
/// Implemented in the data layer — domain never knows the source.
abstract class AuthRepository {
  /// Sign in with Google OAuth via Firebase Auth.
  Future<Either<Failure, UserEntity>> signInWithGoogle();

  /// Authenticate using device biometrics (fingerprint / Face ID).
  Future<Either<Failure, bool>> authenticateWithBiometrics();

  /// Verify PIN entered by user.
  Future<Either<Failure, bool>> verifyPin(String pin);

  /// Set up a new PIN (hashed before storage).
  Future<Either<Failure, void>> setupPin(String pin);

  /// Enable or disable biometric authentication preference.
  Future<Either<Failure, void>> setBiometricEnabled(bool enabled);

  /// Get the currently authenticated user. Returns null if not authenticated.
  Future<Either<Failure, UserEntity?>> getCurrentUser();

  /// Sign out and clear all local tokens.
  Future<Either<Failure, void>> signOut();

  /// Exchange Firebase ID token for backend JWT.
  Future<Either<Failure, String>> exchangeFirebaseToken(String idToken);

  /// Check if onboarding has been completed.
  Future<bool> isOnboardingComplete();

  /// Mark onboarding as complete.
  Future<void> setOnboardingComplete();
}
