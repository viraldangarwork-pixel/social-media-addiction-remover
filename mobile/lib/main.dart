import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/config/app_config.dart';
import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/dashboard/presentation/bloc/theme_bloc.dart';

/// Entry point for FocusShield application.
///
/// Boot sequence:
/// 1. Load environment variables
/// 2. Initialize Firebase
/// 3. Set up dependency injection
/// 4. Fetch remote feature flags from /api/v1/config
/// 5. Conditionally load modules based on flags
/// 6. Run app
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load .env file
  await dotenv.load(fileName: '.env');

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize all dependency injections
  await configureDependencies();

  // Fetch remote config (feature flags) with local cache fallback
  final appConfig = getIt<AppConfig>();
  await appConfig.initialize();

  runApp(FocusShieldApp(appConfig: appConfig));
}

class FocusShieldApp extends StatelessWidget {
  final AppConfig appConfig;

  const FocusShieldApp({super.key, required this.appConfig});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Global auth state
        BlocProvider<AuthBloc>(
          create: (_) => getIt<AuthBloc>()..add(AuthCheckStatusEvent()),
        ),
        // Global theme state
        BlocProvider<ThemeBloc>(
          create: (_) => getIt<ThemeBloc>()..add(ThemeLoadEvent()),
        ),
      ],
      child: BlocBuilder<ThemeBloc, ThemeState>(
        builder: (context, themeState) {
          return MaterialApp.router(
            title: 'FocusShield',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeState.themeMode,
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}
