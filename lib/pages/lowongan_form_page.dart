import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/lowongan_cubit.dart';
import '../models/lowongan.dart';
import '../widgets/error_server_widget.dart';

class LowonganFormPage extends StatefulWidget {
  final Lowongan? existing;

  const LowonganFormPage({
    super.key,
    this.existing,
  });

  @override
  State<LowonganFormPage> createState() => _LowonganFormPageState();
}

class _LowonganFormPageState extends State<LowonganFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _posisiController;
  late final TextEditingController _perusahaanController;
  late final TextEditingController _lokasiController;
  late final TextEditingController _gajiController;
  late final TextEditingController _deskripsiController;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _posisiController = TextEditingController(text: e?.posisi ?? '');
    _perusahaanController = TextEditingController(text: e?.perusahaan ?? '');
    _lokasiController = TextEditingController(text: e?.lokasiKerja ?? '');
    _gajiController = TextEditingController(
      text: e?.gaji?.toString() ?? '',
    );
    _deskripsiController = TextEditingController(text: e?.deskripsi ?? '');
  }

  @override
  void dispose() {
    _posisiController.dispose();
    _perusahaanController.dispose();
    _lokasiController.dispose();
    _gajiController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final gajiRaw = _gajiController.text.trim();
    final gaji = gajiRaw.isEmpty ? null : int.tryParse(gajiRaw);

    setState(() => _saving = true);
    final cubit = context.read<LowonganCubit>();
    final result = _isEdit
        ? await cubit.updateLowongan(
            id: widget.existing!.id,
            posisi: _posisiController.text,
            perusahaan: _perusahaanController.text,
            lokasiKerja: _lokasiController.text,
            gaji: gaji,
            deskripsi: _deskripsiController.text,
          )
        : await cubit.createLowongan(
            posisi: _posisiController.text,
            perusahaan: _perusahaanController.text,
            lokasiKerja: _lokasiController.text,
            gaji: gaji,
            deskripsi: _deskripsiController.text,
          );
    if (!mounted) return;
    setState(() => _saving = false);

    showAppSnackBar(
      context,
      message: result.message,
      isError: !result.success,
    );
    if (result.success) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Lowongan' : 'Tambah Lowongan'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _posisiController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Posisi *',
                  prefixIcon: Icon(Icons.work_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val?.trim().isEmpty ?? true)
                    ? 'Posisi wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _perusahaanController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Perusahaan *',
                  prefixIcon: Icon(Icons.business_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val?.trim().isEmpty ?? true)
                    ? 'Perusahaan wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _lokasiController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Lokasi Kerja *',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val?.trim().isEmpty ?? true)
                    ? 'Lokasi kerja wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _gajiController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Gaji (opsional, angka)',
                  prefixIcon: Icon(Icons.payments_outlined),
                  hintText: 'Contoh: 4500000',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  final raw = val?.trim() ?? '';
                  if (raw.isEmpty) return null;
                  final parsed = int.tryParse(raw);
                  if (parsed == null || parsed < 0) {
                    return 'Gaji harus berupa angka bulat positif';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Lowongan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
