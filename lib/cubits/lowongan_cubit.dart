import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/lowongan.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'connectivity_cubit.dart';

class LowonganState {
  final List<Lowongan> items;
  final bool isLoading;
  final bool isSyncing;
  final bool isServerError;
  final String? errorMessage;
  final String searchQuery;

  const LowonganState({
    this.items = const [],
    this.isLoading = false,
    this.isSyncing = false,
    this.isServerError = false,
    this.errorMessage,
    this.searchQuery = '',
  });

  LowonganState copyWith({
    List<Lowongan>? items,
    bool? isLoading,
    bool? isSyncing,
    bool? isServerError,
    String? errorMessage,
    bool clearError = false,
    String? searchQuery,
  }) {
    return LowonganState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      isServerError: isServerError ?? this.isServerError,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class LowonganActionResult {
  final bool success;
  final String message;
  final bool isForbidden;
  final bool isUnauthorized;
  final bool isServerError;

  const LowonganActionResult({
    required this.success,
    required this.message,
    this.isForbidden = false,
    this.isUnauthorized = false,
    this.isServerError = false,
  });
}

class LowonganCubit extends Cubit<LowonganState> {
  final ApiService _apiService;
  final LocalDb _localDb;
  final ConnectivityCubit _connectivityCubit;
  final Future<void> Function(String message)? _onUnauthorized;

  LowonganCubit({
    required this._apiService,
    required this._localDb,
    required this._connectivityCubit,
    this._onUnauthorized,
  })  : super(const LowonganState());

  Future<void> loadLowongan({String? search}) async {
    final query = (search ?? state.searchQuery).trim();
    final cached = await _localDb.getLowongan(search: query);

    emit(
      state.copyWith(
        items: cached,
        isLoading: cached.isEmpty,
        isSyncing: true,
        isServerError: false,
        clearError: true,
        searchQuery: query,
      ),
    );

    if (!_connectivityCubit.state.isOnline) {
      emit(state.copyWith(isLoading: false, isSyncing: false));
      return;
    }

    try {
      final res = await _apiService.getLowongan(search: query);
      if (query.isEmpty) {
        await _localDb.replaceAllLowongan(res.data);
      } else {
        for (final item in res.data) {
          await _localDb.saveLowongan(item);
        }
      }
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

  Future<Lowongan?> getDetail(int id) async {
    final cached = await _localDb.getLowonganById(id);
    if (!_connectivityCubit.state.isOnline) return cached;

    try {
      final res = await _apiService.getLowonganDetail(id);
      await _localDb.saveLowongan(res.data);
      return res.data;
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
      }
      return cached;
    }
  }

  Future<LowonganActionResult> createLowongan({
    required String posisi,
    required String perusahaan,
    required String lokasiKerja,
    String? deskripsi,
    int? gaji,
  }) async {
    if (!_connectivityCubit.state.isOnline) {
      return const LowonganActionResult(
        success: false,
        message: 'Perubahan hanya dapat dilakukan saat online',
      );
    }

    try {
      final res = await _apiService.createLowongan(
        posisi: posisi.trim(),
        perusahaan: perusahaan.trim(),
        lokasiKerja: lokasiKerja.trim(),
        deskripsi: deskripsi,
        gaji: gaji,
      );
      await _localDb.saveLowongan(res.data);
      await loadLowongan(search: state.searchQuery);
      return LowonganActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
      }
      return LowonganActionResult(
        success: false,
        message: e.message,
        isForbidden: e.isForbidden,
        isUnauthorized: e.isUnauthorized,
        isServerError: e.isTimeout,
      );
    }
  }

  Future<LowonganActionResult> updateLowongan({
    required int id,
    required String posisi,
    required String perusahaan,
    required String lokasiKerja,
    String? deskripsi,
    int? gaji,
  }) async {
    if (!_connectivityCubit.state.isOnline) {
      return const LowonganActionResult(
        success: false,
        message: 'Perubahan hanya dapat dilakukan saat online',
      );
    }

    try {
      final res = await _apiService.updateLowongan(
        id: id,
        posisi: posisi.trim(),
        perusahaan: perusahaan.trim(),
        lokasiKerja: lokasiKerja.trim(),
        deskripsi: deskripsi,
        gaji: gaji,
      );
      await _localDb.saveLowongan(res.data);
      await loadLowongan(search: state.searchQuery);
      return LowonganActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
      }
      return LowonganActionResult(
        success: false,
        message: e.message,
        isForbidden: e.isForbidden,
        isUnauthorized: e.isUnauthorized,
        isServerError: e.isTimeout,
      );
    }
  }

  Future<LowonganActionResult> deleteLowongan(int id) async {
    if (!_connectivityCubit.state.isOnline) {
      return const LowonganActionResult(
        success: false,
        message: 'Perubahan hanya dapat dilakukan saat online',
      );
    }

    try {
      final res = await _apiService.deleteLowongan(id);
      await _localDb.deleteLowongan(id);
      await loadLowongan(search: state.searchQuery);
      return LowonganActionResult(success: true, message: res.message);
    } on ApiException catch (e) {
      if (e.isUnauthorized && _onUnauthorized != null) {
        await _onUnauthorized('Sesi telah berakhir. Silakan login kembali.');
      }
      return LowonganActionResult(
        success: false,
        message: e.message,
        isForbidden: e.isForbidden,
        isUnauthorized: e.isUnauthorized,
        isServerError: e.isTimeout,
      );
    }
  }
}
