import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_db.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  final LocalDb _localDb;

  ThemeCubit({required this._localDb})
      : super(ThemeMode.light);

  bool get isDark => state == ThemeMode.dark;

  Future<void> loadTheme() async {
    final savedDark = await _localDb.getDarkMode();
    emit(savedDark ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> toggleTheme() async {
    final nextDark = state != ThemeMode.dark;
    emit(nextDark ? ThemeMode.dark : ThemeMode.light);
    await _localDb.saveDarkMode(nextDark);
  }

  Future<void> setDarkMode(bool dark) async {
    emit(dark ? ThemeMode.dark : ThemeMode.light);
    await _localDb.saveDarkMode(dark);
  }
}
