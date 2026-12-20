import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../models/lowongan.dart';
import '../widgets/error_server_widget.dart';
import '../widgets/lamaran_card.dart';
import '../widgets/lowongan_card.dart';
import 'lamaran_form_page.dart';
import 'lowongan_form_page.dart';

class LowonganDetailPage extends StatefulWidget {
  final Lowongan lowongan;

  const LowonganDetailPage({
    super.key,
    required this.lowongan,
  });

  @override
  State<LowonganDetailPage> createState() => _LowonganDetailPageState();
}

class _LowonganDetailPageState extends State<LowonganDetailPage> {
  late Lowongan _data;
  bool _loadingDetail = false;

  @override
  void initState() {
    super.initState();
    _data = widget.lowongan;
    _fetchFresh();
  }

  Future<void> _fetchFresh() async {
    setState(() => _loadingDetail = true);
    final fresh = await context.read<LowonganCubit>().getDetail(_data.id);
    if (!mounted) return;
    setState(() {
      if (fresh != null) _data = fresh;
      _loadingDetail = false;
    });
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lowongan'),
        content: Text('Yakin ingin menghapus lowongan "${_data.posisi}"?'),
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
    if (confirm != true || !mounted) return;

    final result = await context.read<LowonganCubit>().deleteLowongan(_data.id);
    if (!mounted) return;
    showAppSnackBar(
      context,
      message: result.message,
      isError: !result.success,
    );
    if (result.success) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isAdmin = context.watch<AuthCubit>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Lowongan'),
        actions: [
          if (isAdmin) ...[
            IconButton(
              tooltip: 'Ubah',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final updated = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => LowonganFormPage(existing: _data),
                  ),
                );
                if (updated == true && mounted) {
                  _fetchFresh();
                }
              },
            ),
            IconButton(
              tooltip: 'Hapus',
              icon: Icon(Icons.delete_outline, color: cs.error),
              onPressed: _confirmDelete,
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchFresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (_loadingDetail) const LinearProgressIndicator(),
            if (_loadingDetail) const SizedBox(height: 10),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: cs.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _data.posisi,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DetailTile(
                      icon: Icons.business_outlined,
                      label: 'Perusahaan',
                      value: _data.perusahaan,
                    ),
                    _DetailTile(
                      icon: Icons.location_on_outlined,
                      label: 'Lokasi Kerja',
                      value: _data.lokasiKerja,
                    ),
                    _DetailTile(
                      icon: Icons.payments_outlined,
                      label: 'Gaji',
                      value: LowonganCard.formatGaji(_data.gaji),
                    ),
                    _DetailTile(
                      icon: Icons.schedule_outlined,
                      label: 'Diposting',
                      value: LamaranCard.formatTanggal(_data.createdAt),
                    ),
                    const Divider(height: 24),
                    const Text(
                      'Deskripsi Pekerjaan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (_data.deskripsi == null ||
                              _data.deskripsi!.trim().isEmpty)
                          ? 'Tidak ada deskripsi tambahan.'
                          : _data.deskripsi!,
                      style: const TextStyle(fontSize: 14, height: 1.45),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (isAdmin)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final updated = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => LowonganFormPage(existing: _data),
                          ),
                        );
                        if (updated == true && mounted) {
                          _fetchFresh();
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Ubah'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _confirmDelete,
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.error,
                        foregroundColor: cs.onError,
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Hapus'),
                    ),
                  ),
                ],
              )
            else
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          LamaranFormPage(initialLowonganId: _data.id),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.send_outlined),
                label: const Text('Lamar Posisi Ini'),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
