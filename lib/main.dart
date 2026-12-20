import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubits/auth_cubit.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/lamaran_cubit.dart';
import 'cubits/lowongan_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'pages/splash_page.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final localDb = LocalDb();
  final apiService = ApiService(localDb: localDb);
  final themeCubit = ThemeCubit(localDb: localDb);
  final connectivityCubit = ConnectivityCubit(localDb: localDb);

  await Future.wait([
    themeCubit.loadTheme(),
    connectivityCubit.init(),
  ]);

  runApp(
    JobFinderApp(
      localDb: localDb,
      apiService: apiService,
      themeCubit: themeCubit,
      connectivityCubit: connectivityCubit,
    ),
  );
}

class JobFinderApp extends StatelessWidget {
  final LocalDb localDb;
  final ApiService apiService;
  final ThemeCubit themeCubit;
  final ConnectivityCubit connectivityCubit;

  const JobFinderApp({
    super.key,
    required this.localDb,
    required this.apiService,
    required this.themeCubit,
    required this.connectivityCubit,
  });

  static const _seedColor = Color(0xFF1E56A0);

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: themeCubit),
        BlocProvider.value(value: connectivityCubit),
        BlocProvider(
          create: (_) => AuthCubit(
            apiService: apiService,
            localDb: localDb,
          ),
        ),
        BlocProvider(
          create: (ctx) => LowonganCubit(
            apiService: apiService,
            localDb: localDb,
            connectivityCubit: connectivityCubit,
            onUnauthorized: ctx.read<AuthCubit>().forceLogout,
          ),
        ),
        BlocProvider(
          create: (ctx) => LamaranCubit(
            apiService: apiService,
            localDb: localDb,
            connectivityCubit: connectivityCubit,
            onUnauthorized: ctx.read<AuthCubit>().forceLogout,
          ),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'JobFinder Kabupaten Bandung',
            debugShowCheckedModeBanner: false,
            themeMode: themeMode,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: _seedColor,
                brightness: Brightness.light,
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: _seedColor,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: _seedColor,
                brightness: Brightness.dark,
              ),
            ),
            home: const SplashPage(),
          );
        },
      ),
    );
  }
}
