import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../models/lamaran.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'connectivity_cubit.dart';

class LamaranState {
  final List<Lamaran> items;
  final bool isLoading;
  final bool isSyncing;
  final bool isServerError;
  final String? errorMessage;

  const LamaranState({
    this.items = const [],
    this.isLoading = false,
    this.isSyncing = false,
    this.isServerError = false,
    this.errorMessage,
  });

  LamaranState copyWith({
    List<Lamaran>? items,
    bool? isLoading,
    bool? isSyncing,
    bool? isServerError,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LamaranState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      isServerError: isServerError ?? this.isServerError,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class LamaranActionResult {
  final bool success;
  final String message;
  final bool isForbidden;
  final bool isUnauthorized;
  final bool isServerError;

  const LamaranActionResult({
    required this.success,
    required this.message,
    this.isForbidden = false,
    this.isUnauthorized = false,
    this.isServerError = false,
  });
}

class LamaranCubit extends Cubit<LamaranState> {
  static const int maxCvBytes = 2 * 1024 * 1024;
  static const Set<String> allowedCvExtensions = {'pdf', 'doc', 'docx'};

  final ApiService _apiService;
  final LocalDb _localDb;
  final ConnectivityCubit _connectivityCubit;
  final Future<void> Function(String message)? _onUnauthorized;

  LamaranCubit({
    required this._apiService,
    required this._localDb,
    required this._connectivityCubit,
    this._onUnauthorized,
  })  : super(const LamaranState());

  static String? validateCvFile({
    required String fileName,
    int? sizeBytes,
  }) {
    final ext = p.extension(fileName).replaceFirst('.', '').toLowerCase();
    if (!allowedCvExtensions.contains(ext)) {
      return 'Format file CV harus PDF, DOC, atau DOCX.';
    }
    if (sizeBytes != null && sizeBytes > maxCvBytes) {
      return 'Ukuran file CV maksimal 2 MB.';
    }
    return null;
  }

  Future<void> loadLamaran() async {
    final cached = await _localDb.getLamaran();
    emit(
      state.copyWith(
        items: cached,
        isLoading: cached.isEmpty,
        isSyncing: true,
        isServerError: false,
        clearError: true,
      ),
    );

    if (!_connectivityCubit.state.isOnline) {
      emit(state.copyWith(isLoading: false, isSyncing: false));
      return;
    }

    try {
      final res = await _apiService.getLamaran();
      await _localDb.replaceAllLamaran(res.data);
      await _connectivityCubit.recordSyncSuccess();
      emit(
        state.copyWith(
          items: res.data,
          isLoading: false,
          isSyncing: false,
          isServerError: false,
          clearError: true,
        ),
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
        return;
      }
      emit(
        state.copyWith(
          items: cached,
          isLoading: false,
          isSyncing: false,
          isServerError: e.isTimeout,
          errorMessage: e.message,
        ),
      );
    }
  }

  Future<LamaranActionResult> createLamaran({
    required int lowonganId,
    required String deskripsiLamaran,
    String? cvPath,
    Uint8List? cvBytes,
    required String cvName,
    int? cvSizeBytes,
  }) async {
    if (!_connectivityCubit.state.isOnline) {
      return const LamaranActionResult(
        success: false,
        message: 'Perubahan hanya dapat dilakukan saat online',
      );
    }

    final fileError = validateCvFile(fileName: cvName, sizeBytes: cvSizeBytes);
    if (fileError != null) {
      return LamaranActionResult(success: false, message: fileError);
    }

    try {
      final res = await _apiService.createLamaran(
        lowonganId: lowonganId,
        deskripsiLamaran: deskripsiLamaran.trim(),
        cvPath: cvPath,
        cvBytes: cvBytes,
        cvName: cvName,
      );
      await _localDb.saveLamaran(res.data);
      await loadLamaran();
      return LamaranActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
      }
      return LamaranActionResult(
        success: false,
        message: e.message,
        isForbidden: e.isForbidden,
        isUnauthorized: e.isUnauthorized,
        isServerError: e.isTimeout,
      );
    }
  }

  Future<LamaranActionResult> updateLamaran({
    required int id,
    required int lowonganId,
    required String deskripsiLamaran,
    String? cvPath,
    Uint8List? cvBytes,
    String? cvName,
    int? cvSizeBytes,
  }) async {
    if (!_connectivityCubit.state.isOnline) {
      return const LamaranActionResult(
        success: false,
        message: 'Perubahan hanya dapat dilakukan saat online',
      );
    }

    if (cvName != null && cvName.isNotEmpty) {
      final fileError = validateCvFile(
        fileName: cvName,
        sizeBytes: cvSizeBytes,
      );
      if (fileError != null) {
        return LamaranActionResult(success: false, message: fileError);
      }
    }

    try {
      final res = await _apiService.updateLamaran(
        id: id,
        lowonganId: lowonganId,
        deskripsiLamaran: deskripsiLamaran.trim(),
        cvPath: cvPath,
        cvBytes: cvBytes,
        cvName: cvName,
      );
      await _localDb.saveLamaran(res.data);
      await loadLamaran();
      return LamaranActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
      }
      return LamaranActionResult(
        success: false,
        message: e.message,
        isForbidden: e.isForbidden,
        isUnauthorized: e.isUnauthorized,
        isServerError: e.isTimeout,
      );
    }
  }

  Future<LamaranActionResult> deleteLamaran(int id) async {
    if (!_connectivityCubit.state.isOnline) {
      return const LamaranActionResult(
        success: false,
        message: 'Perubahan hanya dapat dilakukan saat online',
      );
    }

    try {
      final res = await _apiService.deleteLamaran(id);
      await _localDb.deleteLamaran(id);
      await loadLamaran();
      return LamaranActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
      }
      return LamaranActionResult(
        success: false,
        message: e.message,
        isForbidden: e.isForbidden,
        isUnauthorized: e.isUnauthorized,
        isServerError: e.isTimeout,
      );
    }
  }

  void clearMemory() {
    emit(const LamaranState());
  }
}
