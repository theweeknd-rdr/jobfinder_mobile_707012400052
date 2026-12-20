import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../config/api_config.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/lamaran_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../widgets/error_server_widget.dart';

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text(
          'Keluar dari akun? Data sesi dan lamaran tersimpan di perangkat akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AuthCubit>().logout();
    }
  }

  Future<void> _syncNow(BuildContext context) async {
    final online = await context.read<ConnectivityCubit>().refreshStatus();
    if (!context.mounted) return;
    if (!online) {
      showAppSnackBar(
        context,
        message: 'Tidak ada koneksi internet untuk sinkronisasi.',
        isError: true,
      );
      return;
    }
    await Future.wait([
      context.read<AuthCubit>().refreshProfile(),
      context.read<LowonganCubit>().loadLowongan(),
      context.read<LamaranCubit>().loadLamaran(),
    ]);
    if (context.mounted) {
      final hasServerError =
          context.read<LowonganCubit>().state.isServerError ||
              context.read<LamaranCubit>().state.isServerError;
      showAppSnackBar(
        context,
        message: hasServerError
            ? 'Gagal terhubung ke server'
            : 'Sinkronisasi data selesai.',
        isError: hasServerError,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final isDark = context.watch<ThemeCubit>().isDark;
    final conn = context.watch<ConnectivityCubit>().state;
    final syncLabel = conn.lastSync == null
        ? 'Belum pernah sinkron'
        : DateFormat('dd/MM/yyyy HH:mm').format(conn.lastSync!.toLocal());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: cs.primaryContainer,
                  child: Icon(
                    Icons.person,
                    size: 38,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.name ?? '-',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '-',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                Chip(
                  avatar: Icon(
                    (user?.isAdmin ?? false)
                        ? Icons.admin_panel_settings_outlined
                        : Icons.badge_outlined,
                    size: 16,
                  ),
                  label: Text(
                    (user?.isAdmin ?? false) ? 'Administrator' : 'Pelamar',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Column(
            children: [
              SwitchListTile(
                secondary: Icon(
                  isDark ? Icons.dark_mode : Icons.light_mode,
                  color: cs.primary,
                ),
                title: const Text('Mode Gelap'),
                subtitle: const Text('Disimpan di database lokal SQLite'),
                value: isDark,
                onChanged: (val) =>
                    context.read<ThemeCubit>().setDarkMode(val),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.sync),
                title: const Text('Sinkronkan Data Sekarang'),
                subtitle: Text('Terakhir: $syncLabel'),
                onTap: () => _syncNow(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('Alamat Server API'),
                subtitle: const Text(ApiConfig.baseUrl),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => _confirmLogout(context),
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: const Icon(Icons.logout),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}
