import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/config/app_constants.dart';

// ─── Events ───────────────────────────────────────────────────────────────────

abstract class ThemeEvent extends Equatable {
  const ThemeEvent();
  @override
  List<Object?> get props => [];
}

class ThemeLoadEvent extends ThemeEvent {}

class ThemeChangeEvent extends ThemeEvent {
  final ThemeMode mode;
  const ThemeChangeEvent(this.mode);
  @override
  List<Object?> get props => [mode];
}

// ─── State ────────────────────────────────────────────────────────────────────

class ThemeState extends Equatable {
  final ThemeMode themeMode;

  const ThemeState({this.themeMode = ThemeMode.system});

  @override
  List<Object?> get props => [themeMode];
}

// ─── BLoC ─────────────────────────────────────────────────────────────────────

@injectable
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  final SharedPreferences _prefs;

  ThemeBloc(this._prefs) : super(const ThemeState()) {
    on<ThemeLoadEvent>(_onLoad);
    on<ThemeChangeEvent>(_onChange);
  }

  Future<void> _onLoad(ThemeLoadEvent event, Emitter<ThemeState> emit) async {
    final saved = _prefs.getString(AppConstants.keyThemeMode);
    final mode = _parseSaved(saved);
    emit(ThemeState(themeMode: mode));
  }

  Future<void> _onChange(ThemeChangeEvent event, Emitter<ThemeState> emit) async {
    await _prefs.setString(AppConstants.keyThemeMode, event.mode.name);
    emit(ThemeState(themeMode: event.mode));
  }

  ThemeMode _parseSaved(String? saved) {
    switch (saved) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
