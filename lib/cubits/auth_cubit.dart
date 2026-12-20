import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

sealed class AuthState {
  const AuthState();
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthAuthenticated extends AuthState {
  final User user;
  final String token;

  const AuthAuthenticated({
    required this.user,
    required this.token,
  });
}

final class AuthUnauthenticated extends AuthState {
  final String? message;
  final bool isError;

  const AuthUnauthenticated({
    this.message,
    this.isError = false,
  });
}

class AuthActionResult {
  final bool success;
  final String message;
  final bool isServerError;

  const AuthActionResult({
    required this.success,
    required this.message,
    this.isServerError = false,
  });
}

class AuthCubit extends Cubit<AuthState> {
  final ApiService _apiService;
  final LocalDb _localDb;

  AuthCubit({
    required this._apiService,
    required this._localDb,
  })  : super(const AuthInitial());

  User? get currentUser {
    final s = state;
    return s is AuthAuthenticated ? s.user : null;
  }

  bool get isAdmin => currentUser?.isAdmin ?? false;

  Future<void> checkSession() async {
    final session = await _localDb.getSession();
    if (session != null && session.token.isNotEmpty) {
      emit(AuthAuthenticated(user: session.user, token: session.token));
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<AuthActionResult> login({
    required String email,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final res = await _apiService.login(
        email: email.trim(),
        password: password,
      );
      await _localDb.saveSession(res.data.token, res.data.user);
      emit(AuthAuthenticated(user: res.data.user, token: res.data.token));
      return AuthActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      emit(AuthUnauthenticated(message: e.message, isError: true));
      return AuthActionResult(
        success: false,
        message: e.message,
        isServerError: e.isTimeout,
      );
    }
  }

  Future<AuthActionResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    emit(const AuthLoading());
    try {
      final res = await _apiService.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      emit(AuthUnauthenticated(message: res.message, isError: false));
      return AuthActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      emit(AuthUnauthenticated(message: e.message, isError: true));
      return AuthActionResult(
        success: false,
        message: e.message,
        isServerError: e.isTimeout,
      );
    }
  }

  Future<void> refreshProfile() async {
    final current = state;
    if (current is! AuthAuthenticated) return;
    try {
      final res = await _apiService.getMe();
      await _localDb.saveSession(current.token, res.data);
      emit(AuthAuthenticated(user: res.data, token: current.token));
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await forceLogout('Sesi telah berakhir. Silakan login kembali.');
      }
    }
  }

  Future<AuthActionResult> logout() async {
    String message = 'Logout berhasil.';
    try {
      final res = await _apiService.logout();
      message = res.message;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        message = 'Sesi berakhir. Data lokal dibersihkan.';
      } else {
        message = 'Logout lokal berhasil.';
      }
    } finally {
      await _localDb.clearSessionAndLamaran();
      emit(AuthUnauthenticated(message: message, isError: false));
    }
    return AuthActionResult(success: true, message: message);
  }

  Future<void> forceLogout(String message) async {
    if (state is AuthUnauthenticated) return;
    await _localDb.clearSessionAndLamaran();
    emit(AuthUnauthenticated(message: message, isError: true));
  }
}
