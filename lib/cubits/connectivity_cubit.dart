import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_db.dart';

class ConnectivityState {
  final bool isOnline;
  final DateTime? lastSync;
  final int reconnectedTick;

  const ConnectivityState({
    required this.isOnline,
    this.lastSync,
    this.reconnectedTick = 0,
  });

  ConnectivityState copyWith({
    bool? isOnline,
    DateTime? lastSync,
    int? reconnectedTick,
  }) {
    return ConnectivityState(
      isOnline: isOnline ?? this.isOnline,
      lastSync: lastSync ?? this.lastSync,
      reconnectedTick: reconnectedTick ?? this.reconnectedTick,
    );
  }
}

class ConnectivityCubit extends Cubit<ConnectivityState> {
  final LocalDb _localDb;
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _initialized = false;

  ConnectivityCubit({
    required this._localDb,
    Connectivity? connectivity,
  })  : _connectivity = connectivity ?? Connectivity(),
        super(const ConnectivityState(isOnline: true));

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<void> init() async {
    final lastSync = await _localDb.getLastSync();
    final results = await _connectivity.checkConnectivity();
    final online = _hasConnection(results);
    _initialized = true;
    emit(state.copyWith(isOnline: online, lastSync: lastSync));

    await _subscription?.cancel();
    _subscription = _connectivity.onConnectivityChanged.listen((nextResults) {
      final nextOnline = _hasConnection(nextResults);
      final wasOffline = !state.isOnline;
      if (_initialized && wasOffline && nextOnline) {
        emit(
          state.copyWith(
            isOnline: true,
            reconnectedTick: state.reconnectedTick + 1,
          ),
        );
      } else if (nextOnline != state.isOnline) {
        emit(state.copyWith(isOnline: nextOnline));
      }
    });
  }

  Future<bool> refreshStatus() async {
    final results = await _connectivity.checkConnectivity();
    final online = _hasConnection(results);
    if (online != state.isOnline) {
      emit(state.copyWith(isOnline: online));
    }
    return online;
  }

  Future<void> recordSyncSuccess() async {
    final now = DateTime.now();
    await _localDb.saveLastSync(now);
    emit(state.copyWith(lastSync: now));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
