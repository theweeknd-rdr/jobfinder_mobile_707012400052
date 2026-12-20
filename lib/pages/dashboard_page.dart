import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/lamaran_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../widgets/error_server_widget.dart';
import '../widgets/lamaran_card.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Future<void> _refresh(BuildContext context) async {
    await Future.wait([
      context.read<LowonganCubit>().loadLowongan(),
      context.read<LamaranCubit>().loadLamaran(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final isAdmin = user?.isAdmin ?? false;
    final lowonganState = context.watch<LowonganCubit>().state;
    final lamaranState = context.watch<LamaranCubit>().state;

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 0,
            color: cs.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.work_outline,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${user?.name ?? 'Pengguna'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAdmin ? 'Administrator' : 'Pelamar',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (isAdmin) ...[
            Row(
              children: [
                Expanded(
                  child: _StatBox(
                    icon: Icons.work_outline,
                    label: 'Lowongan',
                    count: lowonganState.items.length,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatBox(
                    icon: Icons.description_outlined,
                    label: 'Lamaran',
                    count: lamaranState.items.length,
                    color: const Color(0xFF00796B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Lamaran Terbaru',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (lamaranState.isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (lamaranState.isServerError && lamaranState.items.isEmpty)
              ErrorServerWidget(onRetry: () => _refresh(context))
            else if (lamaranState.items.isEmpty)
              _EmptyBox(
                icon: Icons.inbox_outlined,
                text: 'Belum ada lamaran masuk.',
              )
            else
              ...lamaranState.items.take(5).map(
                    (item) => LamaranCard(
                      lamaran: item,
                      isAdmin: true,
                      onOpenCv: () => openCvUrl(context, item.cvUrl),
                    ),
                  ),
          ] else ...[
            const Text(
              'Lamaran Saya',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (lamaranState.isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (lamaranState.isServerError && lamaranState.items.isEmpty)
              ErrorServerWidget(onRetry: () => _refresh(context))
            else if (lamaranState.items.isEmpty)
              const _EmptyBox(
                icon: Icons.description_outlined,
                text: 'Anda belum mengirim lamaran.',
              )
            else
              ...lamaranState.items.map(
                (item) => LamaranCard(
                  lamaran: item,
                  isAdmin: false,
                  onOpenCv: () => openCvUrl(context, item.cvUrl),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _StatBox({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 10),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptyBox({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
        child: Column(
          children: [
            Icon(icon, size: 42, color: cs.onSurfaceVariant),
            const SizedBox(height: 8),
            Text(
              text,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
