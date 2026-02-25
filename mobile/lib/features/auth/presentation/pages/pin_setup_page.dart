import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/auth_bloc.dart';
import '../../../../core/router/app_routes.dart';

/// PIN setup page — shown after first Google sign-in if PIN not configured.
class PinSetupPage extends StatefulWidget {
  const PinSetupPage({super.key});

  @override
  State<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends State<PinSetupPage> {
  static const int _pinLength = 6;
  List<String> _pin = [];
  List<String> _confirmPin = [];
  bool _confirming = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_confirming ? 'Confirm PIN' : 'Set Up PIN'),
        leading: _confirming
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() {
                  _confirming = false;
                  _confirmPin = [];
                  _errorMessage = null;
                }),
              )
            : null,
      ),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthPinSetupRequiredState) {
            // PIN saved — go to dashboard
            context.go(AppRoutes.dashboard);
          } else if (state is AuthErrorState) {
            setState(() => _errorMessage = state.message);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              const Spacer(),
              Icon(
                _confirming ? Icons.check_circle_outline : Icons.lock_outline,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                _confirming ? 'Confirm your PIN' : 'Create a 6-digit PIN',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'This PIN protects your focus settings',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 32),

              // PIN indicator dots
              _buildPinDots(context),
              const SizedBox(height: 16),

              // Error message
              if (_errorMessage != null)
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),

              const Spacer(),

              // Number pad
              _buildNumberPad(context),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinDots(BuildContext context) {
    final currentPin = _confirming ? _confirmPin : _pin;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pinLength, (index) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 16,
          height: 16,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: index < currentPin.length
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        );
      }),
    );
  }

  Widget _buildNumberPad(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];

    return Column(
      children: rows.map((row) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: row.map((btn) {
            if (btn.isEmpty) return const SizedBox(width: 72, height: 72);
            return InkWell(
              onTap: () => _onDigitTap(context, btn),
              borderRadius: BorderRadius.circular(36),
              child: SizedBox(
                width: 72,
                height: 72,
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
      _errorMessage = null;
      final current = _confirming ? _confirmPin : _pin;

      if (btn == '⌫') {
        if (current.isNotEmpty) current.removeLast();
      } else if (current.length < _pinLength) {
        current.add(btn);

        if (current.length == _pinLength) {
          if (!_confirming) {
            // Move to confirm step
            Future.delayed(const Duration(milliseconds: 200), () {
              setState(() => _confirming = true);
            });
          } else {
            // Validate and save
            if (_pin.join() == _confirmPin.join()) {
              context.read<AuthBloc>().add(AuthSetupPinEvent(_pin.join()));
            } else {
              setState(() {
                _confirmPin = [];
                _errorMessage = "PINs don't match. Please try again.";
              });
            }
          }
        }
      }
    });
  }
}
