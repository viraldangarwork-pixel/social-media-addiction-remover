import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../../../../core/config/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';

@Injectable(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final LocalAuthentication _localAuth;
  final SecureStorage _secureStorage;
  final ApiClient _apiClient;

  AuthRepositoryImpl(
    this._firebaseAuth,
    this._googleSignIn,
    this._localAuth,
    this._secureStorage,
    this._apiClient,
  );

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async {
    try {
      // Step 1: Trigger Google Sign In flow
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return const Left(GoogleSignInFailure());
      }

      // Step 2: Get auth tokens
      final googleAuth = await googleUser.authentication;

      // Step 3: Create Firebase credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Step 4: Sign in to Firebase
      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        return const Left(ServerFailure(message: 'Firebase sign-in failed'));
      }

      // Step 5: Exchange Firebase ID token for backend JWT
      final idToken = await firebaseUser.getIdToken();
      if (idToken == null) {
        return const Left(ServerFailure(message: 'Could not get Firebase ID token'));
      }

      final tokenResult = await exchangeFirebaseToken(idToken);
      if (tokenResult.isLeft()) {
        return Left(tokenResult.fold((l) => l, (r) => const UnknownFailure()));
      }

      // Step 6: Build and return user entity
      final user = UserModel.fromFirebaseUser(firebaseUser);
      return Right(user.toEntity());
    } on FirebaseAuthException catch (e) {
      return Left(ServerFailure(
        message: e.message ?? 'Firebase auth error',
        code: e.code,
        statusCode: null,
      ));
    } catch (e) {
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> authenticateWithBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (!canCheck || !isDeviceSupported) {
        return const Left(BiometricFailure(
          message: 'Biometric authentication is not available on this device.',
        ));
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access FocusShield',
        options: const AuthenticationOptions(
          biometricOnly: false, // Allow device PIN as fallback
          stickyAuth: true,     // Keep auth dialog if app backgrounds
        ),
      );

      return Right(authenticated);
    } catch (e) {
      return const Left(BiometricFailure());
    }
  }

  @override
  Future<Either<Failure, bool>> verifyPin(String pin) async {
    try {
      final storedHash = await _secureStorage.read(AppConstants.keyUserPin);
      if (storedHash == null) {
        return const Left(InvalidPinFailure(message: 'No PIN set up. Please set up a PIN first.'));
      }

      final enteredHash = _hashPin(pin);
      return Right(enteredHash == storedHash);
    } catch (e) {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, void>> setupPin(String pin) async {
    try {
      if (pin.length != 6) {
        return const Left(ValidationFailure(message: 'PIN must be exactly 6 digits'));
      }

      final hash = _hashPin(pin);
      await _secureStorage.write(AppConstants.keyUserPin, hash);
      await _secureStorage.write(AppConstants.keyPinEnabled, 'true');
      return const Right(null);
    } catch (e) {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, void>> setBiometricEnabled(bool enabled) async {
    try {
      await _secureStorage.write(
        AppConstants.keyBiometricEnabled,
        enabled.toString(),
      );
      return const Right(null);
    } catch (e) {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async {
    try {
      final firebaseUser = _firebaseAuth.currentUser;
      if (firebaseUser == null) return const Right(null);

      return Right(UserModel.fromFirebaseUser(firebaseUser).toEntity());
    } catch (e) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    try {
      await _firebaseAuth.signOut();
      await _googleSignIn.signOut();
      await _secureStorage.deleteAll();
      return const Right(null);
    } catch (e) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, String>> exchangeFirebaseToken(String idToken) async {
    try {
      final response = await _apiClient.post(
        '/auth/firebase',
        data: {'id_token': idToken},
      );

      final accessToken = response.data['access_token'] as String;
      final refreshToken = response.data['refresh_token'] as String;

      await _secureStorage.write(AppConstants.keyAccessToken, accessToken);
      await _secureStorage.write(AppConstants.keyRefreshToken, refreshToken);

      return Right(accessToken);
    } catch (e) {
      return Left(ServerFailure(message: 'Failed to authenticate with backend: $e'));
    }
  }

  @override
  Future<bool> isOnboardingComplete() async {
    final val = await _secureStorage.read(AppConstants.keyOnboardingDone);
    return val == 'true';
  }

  @override
  Future<void> setOnboardingComplete() async {
    await _secureStorage.write(AppConstants.keyOnboardingDone, 'true');
  }

  /// SHA-256 hash of PIN — never store plaintext.
  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }
}

/// Extension to handle UnknownFailure with message
extension UnknownFailureExt on UnknownFailure {
  // ignore: unused_element
  static UnknownFailure withMessage(String message) =>
      UnknownFailure(message: message);
}
