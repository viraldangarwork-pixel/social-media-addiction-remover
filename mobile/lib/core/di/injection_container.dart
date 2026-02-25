import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'injection_container.config.dart';

/// Global service locator instance.
final GetIt getIt = GetIt.instance;

/// Configures all dependency injections.
///
/// Uses `injectable` + `get_it` for compile-time safe DI.
/// Run `flutter pub run build_runner build` to regenerate injection_container.config.dart
@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies() async {
  // Register SharedPreferences (async — must be registered manually)
  final prefs = await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(prefs);

  // Auto-register all @injectable/@singleton annotated classes
  getIt.init();
}
