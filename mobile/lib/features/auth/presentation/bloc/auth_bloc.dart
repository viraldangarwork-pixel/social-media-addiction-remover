import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

// ─── Events ───────────────────────────────────────────────────────────────────

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthCheckStatusEvent extends AuthEvent {}

class AuthSignInWithGoogleEvent extends AuthEvent {}

class AuthSignInWithBiometricEvent extends AuthEvent {}

class AuthVerifyPinEvent extends AuthEvent {
  final String pin;
  const AuthVerifyPinEvent(this.pin);
  @override
  List<Object?> get props => [pin];
}

class AuthSetupPinEvent extends AuthEvent {
  final String pin;
  const AuthSetupPinEvent(this.pin);
  @override
  List<Object?> get props => [pin];
}

class AuthSignOutEvent extends AuthEvent {}

class AuthCompleteOnboardingEvent extends AuthEvent {}

// ─── States ───────────────────────────────────────────────────────────────────

abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitialState extends AuthState {}

class AuthLoadingState extends AuthState {}

class AuthAuthenticatedState extends AuthState {
  final UserEntity user;
  final bool onboardingComplete;

  const AuthAuthenticatedState({
    required this.user,
    required this.onboardingComplete,
  });

  @override
  List<Object?> get props => [user, onboardingComplete];
}

class AuthUnauthenticatedState extends AuthState {}

class AuthBiometricRequiredState extends AuthState {
  final UserEntity user;
  const AuthBiometricRequiredState(this.user);
  @override
  List<Object?> get props => [user];
}

class AuthPinRequiredState extends AuthState {
  final UserEntity user;
  const AuthPinRequiredState(this.user);
  @override
  List<Object?> get props => [user];
}

class AuthPinSetupRequiredState extends AuthState {}

class AuthErrorState extends AuthState {
  final String message;
  const AuthErrorState(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── BLoC ─────────────────────────────────────────────────────────────────────

@injectable
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc(this._authRepository) : super(AuthInitialState()) {
    on<AuthCheckStatusEvent>(_onCheckStatus);
    on<AuthSignInWithGoogleEvent>(_onSignInWithGoogle);
    on<AuthSignInWithBiometricEvent>(_onSignInWithBiometric);
    on<AuthVerifyPinEvent>(_onVerifyPin);
    on<AuthSetupPinEvent>(_onSetupPin);
    on<AuthSignOutEvent>(_onSignOut);
    on<AuthCompleteOnboardingEvent>(_onCompleteOnboarding);
  }

  Future<void> _onCheckStatus(
    AuthCheckStatusEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoadingState());

    final userResult = await _authRepository.getCurrentUser();

    userResult.fold(
      (failure) => emit(AuthUnauthenticatedState()),
      (user) async {
        if (user == null) {
          emit(AuthUnauthenticatedState());
          return;
        }

        final onboardingDone = await _authRepository.isOnboardingComplete();
        emit(AuthAuthenticatedState(
          user: user,
          onboardingComplete: onboardingDone,
        ));
      },
    );
  }

  Future<void> _onSignInWithGoogle(
    AuthSignInWithGoogleEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoadingState());

    final result = await _authRepository.signInWithGoogle();

    await result.fold(
      (failure) async => emit(AuthErrorState(failure.message)),
      (user) async {
        final onboardingDone = await _authRepository.isOnboardingComplete();
        emit(AuthAuthenticatedState(
          user: user,
          onboardingComplete: onboardingDone,
        ));
      },
    );
  }

  Future<void> _onSignInWithBiometric(
    AuthSignInWithBiometricEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoadingState());

    final result = await _authRepository.authenticateWithBiometrics();

    await result.fold(
      (failure) async => emit(AuthErrorState(failure.message)),
      (success) async {
        if (!success) {
          emit(AuthErrorState('Biometric authentication failed.'));
          return;
        }

        // After biometric passes, get current user
        final userResult = await _authRepository.getCurrentUser();
        userResult.fold(
          (f) => emit(AuthErrorState(f.message)),
          (user) async {
            if (user == null) {
              emit(AuthUnauthenticatedState());
              return;
            }
            final onboardingDone = await _authRepository.isOnboardingComplete();
            emit(AuthAuthenticatedState(
              user: user,
              onboardingComplete: onboardingDone,
            ));
          },
        );
      },
    );
  }

  Future<void> _onVerifyPin(
    AuthVerifyPinEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoadingState());

    final result = await _authRepository.verifyPin(event.pin);

    await result.fold(
      (failure) async => emit(AuthErrorState(failure.message)),
      (isValid) async {
        if (!isValid) {
          emit(const AuthErrorState('Incorrect PIN. Please try again.'));
          return;
        }

        final userResult = await _authRepository.getCurrentUser();
        userResult.fold(
          (f) => emit(AuthErrorState(f.message)),
          (user) async {
            if (user == null) {
              emit(AuthUnauthenticatedState());
              return;
            }
            final onboardingDone = await _authRepository.isOnboardingComplete();
            emit(AuthAuthenticatedState(
              user: user,
              onboardingComplete: onboardingDone,
            ));
          },
        );
      },
    );
  }

  Future<void> _onSetupPin(
    AuthSetupPinEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoadingState());

    final result = await _authRepository.setupPin(event.pin);
    result.fold(
      (failure) => emit(AuthErrorState(failure.message)),
      (_) => emit(AuthPinSetupRequiredState()), // Re-emit to signal done
    );
  }

  Future<void> _onSignOut(
    AuthSignOutEvent event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.signOut();
    emit(AuthUnauthenticatedState());
  }

  Future<void> _onCompleteOnboarding(
    AuthCompleteOnboardingEvent event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.setOnboardingComplete();

    final currentState = state;
    if (currentState is AuthAuthenticatedState) {
      emit(AuthAuthenticatedState(
        user: currentState.user,
        onboardingComplete: true,
      ));
    }
  }
}
