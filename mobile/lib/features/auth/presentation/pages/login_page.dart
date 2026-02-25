import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../bloc/auth_bloc.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_text_styles.dart';

/// Login screen with Google Sign-In, Biometric, and PIN options.
/// Clean, minimal design — no subscription or SaaS mentions.
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthErrorState) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoadingState;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(flex: 2),

                  // ─── Logo & Title ─────────────────────────────────────
                  _buildHeader(context)
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .slideY(begin: -0.2, end: 0, duration: 600.ms),

                  const Spacer(flex: 2),

                  // ─── Sign In Buttons ──────────────────────────────────
                  _buildSignInButtons(context, isLoading)
                      .animate()
                      .fadeIn(delay: 300.ms, duration: 600.ms)
                      .slideY(begin: 0.2, end: 0, delay: 300.ms, duration: 600.ms),

                  const Spacer(flex: 1),

                  // ─── Privacy Note ─────────────────────────────────────
                  _buildPrivacyNote(context)
                      .animate()
                      .fadeIn(delay: 600.ms, duration: 400.ms),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Shield icon
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.shield_rounded,
            color: Colors.white,
            size: 40,
          ),
        ),
        const SizedBox(height: 24),
        Text('FocusShield', style: AppTextStyles.displayLarge(context)),
        const SizedBox(height: 8),
        Text(
          'Take back your focus.\nBlock distractions. Build habits.',
          style: AppTextStyles.bodyLarge(context).copyWith(
            color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildSignInButtons(BuildContext context, bool isLoading) {
    return Column(
      children: [
        // Google Sign In
        _SignInButton(
          icon: 'G',
          label: 'Continue with Google',
          onTap: isLoading
              ? null
              : () => context.read<AuthBloc>().add(AuthSignInWithGoogleEvent()),
          isPrimary: true,
          isLoading: isLoading,
        ),
        const SizedBox(height: 16),

        // Biometric Sign In
        _SignInButton(
          icon: '👆',
          label: 'Use Biometrics',
          onTap: isLoading
              ? null
              : () => context.read<AuthBloc>().add(AuthSignInWithBiometricEvent()),
          isPrimary: false,
          isLoading: false,
        ),
        const SizedBox(height: 16),

        // PIN Sign In
        _SignInButton(
          icon: '🔢',
          label: 'Use PIN',
          onTap: isLoading ? null : () => _showPinDialog(context),
          isPrimary: false,
          isLoading: false,
        ),
      ],
    );
  }

  void _showPinDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<AuthBloc>(),
        child: const _PinDialog(),
      ),
    );
  }

  Widget _buildPrivacyNote(BuildContext context) {
    return Text(
      '🔒 No tracking. No data selling. Your focus data stays on your device.',
      style: AppTextStyles.bodySmall(context).copyWith(
        color: Theme.of(context).colorScheme.onBackground.withOpacity(0.4),
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _SignInButton extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback? onTap;
  final bool isPrimary;
  final bool isLoading;

  const _SignInButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.isPrimary,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: isPrimary
          ? FilledButton(
              onPressed: onTap,
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(icon, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 12),
                        Text(label),
                      ],
                    ),
            )
          : OutlinedButton(
              onPressed: onTap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(icon, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 12),
                  Text(label),
                ],
              ),
            ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  const _PinDialog();

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final List<String> _digits = [];
  static const int _pinLength = 6;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter PIN'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // PIN dots indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_pinLength, (index) {
              return Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index < _digits.length
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                ),
              );
            }),
          ),
          const SizedBox(height: 24),

          // Number pad
          _buildNumberPad(context),
        ],
      ),
    );
  }

  Widget _buildNumberPad(BuildContext context) {
    const buttons = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];

    return Column(
      children: buttons.map((row) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: row.map((btn) {
            if (btn.isEmpty) return const SizedBox(width: 64, height: 64);
            return InkWell(
              onTap: () => _onDigitTap(context, btn),
              borderRadius: BorderRadius.circular(32),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Center(
                  child: Text(
                    btn,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }

  void _onDigitTap(BuildContext context, String btn) {
    setState(() {
      if (btn == '⌫') {
        if (_digits.isNotEmpty) _digits.removeLast();
      } else if (_digits.length < _pinLength) {
        _digits.add(btn);
        if (_digits.length == _pinLength) {
          final pin = _digits.join();
          Navigator.of(context).pop();
          context.read<AuthBloc>().add(AuthVerifyPinEvent(pin));
        }
      }
    });
  }
}
