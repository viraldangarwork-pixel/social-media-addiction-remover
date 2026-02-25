import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/pin_setup_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/app_selection/presentation/pages/app_selection_page.dart';
import '../../features/schedule/presentation/pages/schedule_list_page.dart';
import '../../features/schedule/presentation/pages/schedule_create_page.dart';
import '../../features/blocking/presentation/pages/blocking_overlay_page.dart';
import '../config/app_constants.dart';
import 'app_routes.dart';

/// Centralized router using go_router with redirect guards.
///
/// Route protection flow:
/// 1. Unauthenticated → /login
/// 2. Authenticated + no onboarding → /onboarding
/// 3. Authenticated + onboarding done → /dashboard
class AppRouter {
  AppRouter._();

  static final _rootNavigatorKey = GlobalKey<NavigatorState>();

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,

    // ─── Redirect Guard ───────────────────────────────────────────────────
    redirect: (BuildContext context, GoRouterState state) {
      final authState = context.read<AuthBloc>().state;
      final currentPath = state.uri.path;

      // Allow splash and blocking overlay without auth checks
      if (currentPath == AppRoutes.splash ||
          currentPath == AppRoutes.blockingOverlay) {
        return null;
      }

      // Unauthenticated — redirect to login
      if (authState is AuthUnauthenticatedState) {
        if (currentPath != AppRoutes.login) {
          return AppRoutes.login;
        }
        return null;
      }

      // Authenticated but onboarding not done
      if (authState is AuthAuthenticatedState) {
        if (!authState.onboardingComplete &&
            currentPath != AppRoutes.onboarding) {
          return AppRoutes.onboarding;
        }

        // Already logged in — redirect from login to dashboard
        if (currentPath == AppRoutes.login) {
          return AppRoutes.dashboard;
        }
      }

      return null;
    },

    // ─── Routes ───────────────────────────────────────────────────────────
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (ctx, state) => const _SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (ctx, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.pinSetup,
        builder: (ctx, state) => const PinSetupPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (ctx, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (ctx, state) => const DashboardPage(),
        routes: [
          GoRoute(
            path: 'app-selection',
            builder: (ctx, state) => const AppSelectionPage(),
          ),
          GoRoute(
            path: 'schedules',
            builder: (ctx, state) => const ScheduleListPage(),
            routes: [
              GoRoute(
                path: 'create',
                builder: (ctx, state) => const ScheduleCreatePage(),
              ),
              GoRoute(
                path: ':id/edit',
                builder: (ctx, state) => ScheduleCreatePage(
                  scheduleId: state.pathParameters['id'],
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.blockingOverlay,
        builder: (ctx, state) => BlockingOverlayPage(
          appName: state.uri.queryParameters['app'] ?? 'this app',
          packageName: state.uri.queryParameters['pkg'] ?? '',
        ),
      ),
    ],

    // ─── Error Page ───────────────────────────────────────────────────────
    errorBuilder: (ctx, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri}'),
      ),
    ),
  );
}

/// Minimal splash screen — replaced immediately by redirect logic.
class _SplashPage extends StatefulWidget {
  const _SplashPage();

  @override
  State<_SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<_SplashPage> {
  @override
  void initState() {
    super.initState();
    // The AuthBloc's initial CheckStatus event drives the redirect.
    // This page is only shown for the brief moment before auth check completes.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
