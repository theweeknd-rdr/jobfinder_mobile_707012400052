import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/lamaran_cubit.dart';
import '../models/lamaran.dart';
import '../widgets/error_server_widget.dart';
import '../widgets/lamaran_card.dart';
import 'lamaran_form_page.dart';

class LamaranListPage extends StatelessWidget {
  const LamaranListPage({super.key});

  Future<void> _confirmDelete(BuildContext context, Lamaran item) async {
    if (!context.read<ConnectivityCubit>().state.isOnline) {
      showAppSnackBar(
        context,
        message: 'Perubahan hanya dapat dilakukan saat online',
        isError: true,
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lamaran'),
        content: const Text('Yakin ingin menghapus lamaran ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;

    final result = await context.read<LamaranCubit>().deleteLamaran(item.id);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: result.message,
      isError: !result.success,
    );
  }

  void _openForm(BuildContext context, {Lamaran? existing}) {
    if (!context.read<ConnectivityCubit>().state.isOnline) {
      showAppSnackBar(
        context,
        message: 'Perubahan hanya dapat dilakukan saat online',
        isError: true,
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LamaranFormPage(existing: existing)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final isAdmin = user?.isAdmin ?? false;

    return Scaffold(
      body: BlocBuilder<LamaranCubit, LamaranState>(
        builder: (context, state) {
          if (state.isLoading && state.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.isServerError && state.items.isEmpty) {
            return ErrorServerWidget(
              message: state.errorMessage ?? 'Gagal terhubung ke server',
              onRetry: () => context.read<LamaranCubit>().loadLamaran(),
            );
          }

          final heading = isAdmin
              ? 'Semua Lamaran (${state.items.length})'
              : 'Lamaran Saya (${state.items.length})';

          return RefreshIndicator(
            onRefresh: () => context.read<LamaranCubit>().loadLamaran(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              children: [
                if (state.isServerError)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: cs.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          size: 18,
                          color: cs.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state.errorMessage ?? 'Gagal terhubung ke server',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: cs.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              context.read<LamaranCubit>().loadLamaran(),
                          style: TextButton.styleFrom(
                            foregroundColor: cs.onErrorContainer,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Icon(Icons.description_outlined, size: 18, color: cs.primary),
                    const SizedBox(width: 6),
                    Text(
                      heading,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (state.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 64),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 54,
                          color: cs.onSurfaceVariant,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isAdmin
                              ? 'Belum ada lamaran masuk.'
                              : 'Anda belum mengirim lamaran.',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                else
                  ...state.items.map(
                    (item) => LamaranCard(
                      lamaran: item,
                      isAdmin: isAdmin,
                      onOpenCv: () => openCvUrl(context, item.cvUrl),
                      onEdit: isAdmin
                          ? null
                          : () => _openForm(context, existing: item),
                      onDelete: () => _confirmDelete(context, item),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: isAdmin
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab_add_lamaran',
              onPressed: () => _openForm(context),
              icon: const Icon(Icons.add),
              label: const Text('Kirim Lamaran'),
            ),
    );
  }
}
