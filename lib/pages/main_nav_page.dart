import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/lamaran_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../widgets/connectivity_banner.dart';
import '../widgets/error_server_widget.dart';
import 'dashboard_page.dart';
import 'lamaran_list_page.dart';
import 'login_page.dart';
import 'lowongan_list_page.dart';
import 'profil_page.dart';

class MainNavPage extends StatefulWidget {
  const MainNavPage({super.key});

  @override
  State<MainNavPage> createState() => _MainNavPageState();
}

class _MainNavPageState extends State<MainNavPage> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncAll();
    });
  }

  Future<void> _syncAll() async {
    final lowonganCubit = context.read<LowonganCubit>();
    final lamaranCubit = context.read<LamaranCubit>();
    await Future.wait([
      lowonganCubit.loadLowongan(),
      lamaranCubit.loadLamaran(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeCubit>().isDark;

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state is AuthUnauthenticated) {
              context.read<LamaranCubit>().clearMemory();
              if (state.message != null && state.message!.isNotEmpty) {
                showAppSnackBar(
                  context,
                  message: state.message!,
                  isError: state.isError,
                );
              }
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (_) => false,
              );
            }
          },
        ),
        BlocListener<ConnectivityCubit, ConnectivityState>(
          listenWhen: (prev, curr) =>
              prev.reconnectedTick != curr.reconnectedTick,
          listener: (context, state) {
            showAppSnackBar(
              context,
              message: 'Kembali online, menyinkronkan data...',
              isError: false,
            );
            _syncAll();
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'JobFinder - Portal Lowongan Kerja Kabupaten Bandung',
            maxLines: 2,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
              onPressed: () => context.read<ThemeCubit>().toggleTheme(),
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            const ConnectivityBanner(),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: const [
                  DashboardPage(),
                  LowonganListPage(),
                  LamaranListPage(),
                  ProfilPage(),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.work_outline),
              activeIcon: Icon(Icons.work),
              label: 'Lowongan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.description_outlined),
              activeIcon: Icon(Icons.description),
              label: 'Lamaran',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
