import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../widgets/error_server_widget.dart';
import '../widgets/lowongan_card.dart';
import 'lowongan_detail_page.dart';
import 'lowongan_form_page.dart';

class LowonganListPage extends StatefulWidget {
  const LowonganListPage({super.key});

  @override
  State<LowonganListPage> createState() => _LowonganListPageState();
}

class _LowonganListPageState extends State<LowonganListPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _search(val);
    });
  }

  Future<void> _search([String? query]) async {
    await context
        .read<LowonganCubit>()
        .loadLowongan(search: query ?? _searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthCubit>().isAdmin;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Cari posisi, perusahaan, atau lokasi kerja',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _search('');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<LowonganCubit, LowonganState>(
              builder: (context, state) {
                if (state.isLoading && state.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.isServerError && state.items.isEmpty) {
                  return ErrorServerWidget(
                    message: state.errorMessage ?? 'Gagal terhubung ke server',
                    onRetry: () => _search(),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => _search(),
                  child: Column(
                    children: [
                      if (state.isServerError)
                        _RetryBanner(
                          message: state.errorMessage ?? 'Gagal terhubung ke server',
                          onRetry: () => _search(),
                        ),
                      Expanded(
                        child: state.items.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(24),
                                children: [
                                  const SizedBox(height: 60),
                                  Icon(
                                    Icons.work_off_outlined,
                                    size: 56,
                                    color: cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _searchController.text.trim().isEmpty
                                        ? 'Belum ada data lowongan.'
                                        : 'Lowongan tidak ditemukan.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                                itemCount: state.items.length,
                                itemBuilder: (context, index) {
                                  final item = state.items[index];
                                  return LowonganCard(
                                    lowongan: item,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              LowonganDetailPage(lowongan: item),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              heroTag: 'fab_add_lowongan',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LowonganFormPage()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Lowongan'),
            )
          : null,
    );
  }
}

class _RetryBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RetryBanner({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, size: 18, color: cs.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                color: cs.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: cs.onErrorContainer,
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}
