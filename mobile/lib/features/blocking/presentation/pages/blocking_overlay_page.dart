import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_constants.dart';
import '../../../../theme/app_colors.dart';

/// Fullscreen blocking overlay shown when user opens a blocked app.
///
/// Features:
/// - Motivational quote
/// - Countdown timer showing when the block ends
/// - Limited emergency override (max 3/day for 5 minutes each)
/// - Cannot be dismissed by back button
class BlockingOverlayPage extends StatefulWidget {
  final String appName;
  final String packageName;

  const BlockingOverlayPage({
    super.key,
    required this.appName,
    required this.packageName,
  });

  @override
  State<BlockingOverlayPage> createState() => _BlockingOverlayPageState();
}

class _BlockingOverlayPageState extends State<BlockingOverlayPage> {
  late Timer _countdownTimer;
  Duration _remainingBlock = const Duration(hours: 2, minutes: 30); // From active schedule
  int _overridesRemaining = AppConstants.maxDailyOverrides;
  bool _showingOverrideConfirm = false;

  static const List<String> _motivationalQuotes = [
    '"The successful warrior is the average man, with laser-like focus." — Bruce Lee',
    '"Focus on being productive instead of busy." — Tim Ferriss',
    '"Where focus goes, energy flows." — Tony Robbins',
    '"You\'ve come too far to only come this far." — Unknown',
    '"Do the hard work especially when you don\'t feel like it." — Seth Godin',
    '"Discipline is choosing between what you want now and what you want most." — Abraham Lincoln',
  ];

  late String _quote;

  @override
  void initState() {
    super.initState();
    // Pick random quote
    _quote = _motivationalQuotes[
      DateTime.now().millisecond % _motivationalQuotes.length
    ];

    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remainingBlock.inSeconds > 0) {
          _remainingBlock -= const Duration(seconds: 1);
        } else {
          _countdownTimer.cancel();
          // Block period ended — close overlay
          if (mounted) context.pop();
        }
      });
    });
  }

  String get _formattedRemaining {
    final h = _remainingBlock.inHours;
    final m = _remainingBlock.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _remainingBlock.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Prevent back button dismiss — user must use override
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A1A2E),
                Color(0xFF16213E),
                Color(0xFF0F3460),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  const Spacer(),

                  // Shield icon
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 2),
                    ),
                    child: const Icon(
                      Icons.shield_rounded,
                      color: Colors.white,
                      size: 56,
                    ),
                  )
                      .animate()
                      .scale(
                        begin: const Offset(0.8, 0.8),
                        end: const Offset(1.0, 1.0),
                        duration: 600.ms,
                        curve: Curves.elasticOut,
                      ),

                  const SizedBox(height: 24),

                  // App name
                  Text(
                    widget.appName,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Text(
                    'is blocked',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Spacer(),

                  // Countdown timer
                  Text(
                    'Focus time ends in',
                    style: const TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formattedRemaining,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 56,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 4,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),

                  const Spacer(),

                  // Motivational quote
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.white.withOpacity(0.08),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Text(
                      _quote,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        height: 1.6,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 600.ms, duration: 600.ms),

                  const SizedBox(height: 32),

                  // Override button (limited)
                  if (!_showingOverrideConfirm)
                    _buildOverrideButton()
                  else
                    _buildOverrideConfirm(),

                  const SizedBox(height: 16),

                  // Overrides remaining
                  Text(
                    '$_overridesRemaining emergency override(s) remaining today',
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverrideButton() {
    return TextButton(
      onPressed: _overridesRemaining > 0
          ? () => setState(() => _showingOverrideConfirm = true)
          : null,
      style: TextButton.styleFrom(
        foregroundColor: Colors.white38,
      ),
      child: Text(
        _overridesRemaining > 0
            ? 'Emergency Override (${AppConstants.overrideDuration.inMinutes} min)'
            : 'No overrides remaining',
        style: const TextStyle(fontSize: 13),
      ),
    );
  }

  Widget _buildOverrideConfirm() {
    return Column(
      children: [
        const Text(
          'Are you sure? This counts against your daily limit.',
          style: TextStyle(color: Colors.white60, fontSize: 13),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton(
              onPressed: () => setState(() => _showingOverrideConfirm = false),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
              ),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 16),
            FilledButton(
              onPressed: _useOverride,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.warning,
              ),
              child: const Text('Use Override'),
            ),
          ],
        ),
      ],
    );
  }

  void _useOverride() {
    _countdownTimer.cancel();
    setState(() => _overridesRemaining--);

    // In real app: record override usage in local DB, start 5-minute timer
    // after which blocking resumes
    context.pop();

    // Show notification that override is active
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${AppConstants.overrideDuration.inMinutes}-minute override active. '
          'Blocking will resume after.',
        ),
        duration: const Duration(seconds: 5),
      ),
    );
  }
}
