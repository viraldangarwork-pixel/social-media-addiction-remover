import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../theme/app_colors.dart';

/// 4-screen animated onboarding walkthrough.
/// Explains blocking mechanism, required permissions, and privacy promise.
/// Can be skipped (stores flag to prevent re-show).
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingData> _pages = [
    _OnboardingData(
      icon: Icons.shield_moon_rounded,
      title: 'Take Back Your Focus',
      subtitle: 'FocusShield blocks distracting apps during your scheduled focus time. '
          'You set the rules — we enforce them.',
      colorStart: Color(0xFF6C63FF),
      colorEnd: Color(0xFF3F3D56),
    ),
    _OnboardingData(
      icon: Icons.timer_rounded,
      title: 'How Blocking Works',
      subtitle: 'When you open a blocked app, FocusShield shows a motivational screen '
          'instead. Notifications from blocked apps are silenced during focus hours.',
      colorStart: Color(0xFF11998E),
      colorEnd: Color(0xFF38EF7D),
    ),
    _OnboardingData(
      icon: Icons.security_rounded,
      title: 'Permissions We Need',
      subtitle: 'To detect app launches, we need Accessibility Service access (Android) '
          'or Screen Time permission (iOS). These are used ONLY for blocking — '
          'never for data collection.',
      colorStart: Color(0xFFFC466B),
      colorEnd: Color(0xFF3F5EFB),
    ),
    _OnboardingData(
      icon: Icons.lock_person_rounded,
      title: 'Your Privacy Promise',
      subtitle: 'Your focus data never leaves your device. No tracking, no analytics, '
          'no selling your data. FocusShield is built for you — not advertisers.',
      colorStart: Color(0xFFF7971E),
      colorEnd: Color(0xFFFFD200),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _completeOnboarding() {
    context.read<AuthBloc>().add(AuthCompleteOnboardingEvent());
    context.go(AppRoutes.dashboard);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Pages
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemCount: _pages.length,
            itemBuilder: (context, index) {
              return _OnboardingSlide(data: _pages[index]);
            },
          ),

          // Bottom controls overlay
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomControls(),
          ),

          // Skip button (top right)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 16,
            child: TextButton(
              onPressed: _completeOnboarding,
              child: const Text('Skip'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: EdgeInsets.only(
        left: 32,
        right: 32,
        bottom: MediaQuery.of(context).padding.bottom + 32,
        top: 24,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Theme.of(context).scaffoldBackgroundColor.withOpacity(0.9),
            Theme.of(context).scaffoldBackgroundColor,
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Page indicators
          Row(
            children: List.generate(_pages.length, (index) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: _currentPage == index ? 24 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: _currentPage == index
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline.withOpacity(0.3),
                ),
              );
            }),
          ),

          // Next / Get Started button
          FilledButton(
            onPressed: _nextPage,
            child: Text(
              _currentPage == _pages.length - 1 ? 'Get Started' : 'Next',
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color colorStart;
  final Color colorEnd;

  const _OnboardingData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colorStart,
    required this.colorEnd,
  });
}

class _OnboardingSlide extends StatelessWidget {
  final _OnboardingData data;

  const _OnboardingSlide({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            data.colorStart.withOpacity(0.15),
            data.colorEnd.withOpacity(0.05),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated icon
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [data.colorStart, data.colorEnd],
                ),
              ),
              child: Icon(
                data.icon,
                size: 72,
                color: Colors.white,
              ),
            )
                .animate()
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1.0, 1.0),
                  duration: 600.ms,
                  curve: Curves.elasticOut,
                )
                .fadeIn(duration: 400.ms),

            const SizedBox(height: 48),

            Text(
              data.title,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(delay: 200.ms, duration: 400.ms)
                .slideY(begin: 0.2, end: 0, delay: 200.ms, duration: 400.ms),

            const SizedBox(height: 20),

            Text(
              data.subtitle,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onBackground.withOpacity(0.7),
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(delay: 400.ms, duration: 400.ms)
                .slideY(begin: 0.2, end: 0, delay: 400.ms, duration: 400.ms),

            // Space for bottom controls
            const SizedBox(height: 120),
          ],
        ),
      ),
    );
  }
}
