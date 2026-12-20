import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/connectivity_cubit.dart';
import '../cubits/lamaran_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../models/lamaran.dart';
import '../models/lowongan.dart';
import '../widgets/error_server_widget.dart';

class LamaranFormPage extends StatefulWidget {
  final Lamaran? existing;
  final int? initialLowonganId;

  const LamaranFormPage({
    super.key,
    this.existing,
    this.initialLowonganId,
  });

  @override
  State<LamaranFormPage> createState() => _LamaranFormPageState();
}

class _LamaranFormPageState extends State<LamaranFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _deskripsiController;

  int? _selectedLowonganId;
  String? _cvName;
  String? _cvPath;
  Uint8List? _cvBytes;
  int? _cvSizeBytes;
  String? _cvError;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _deskripsiController = TextEditingController(
      text: widget.existing?.deskripsiLamaran ?? '',
    );
    _selectedLowonganId =
        widget.existing?.lowonganId ?? widget.initialLowonganId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<LowonganCubit>().state.items.isEmpty) {
        context.read<LowonganCubit>().loadLowongan();
      }
    });
  }

  @override
  void dispose() {
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pickCv() async {
    try {
      // Menggunakan FileType.any agar validasi ekstensi lokal bisa diuji langsung.
      final picked = await FilePicker.pickFile(
        type: FileType.any,
      );
      if (picked == null) return;

      final sizeBytes = picked.lengthSync() ?? await picked.length();
      final validationError = LamaranCubit.validateCvFile(
        fileName: picked.name,
        sizeBytes: sizeBytes,
      );
      if (!mounted) return;

      if (validationError != null) {
        setState(() {
          _cvName = null;
          _cvPath = null;
          _cvBytes = null;
          _cvSizeBytes = null;
          _cvError = validationError;
        });
        showAppSnackBar(context, message: validationError, isError: true);
        return;
      }

      Uint8List? bytes;
      final localPath = picked.path;
      if (localPath == null || localPath.isEmpty) {
        bytes = await picked.readAsBytes();
      }
      if (!mounted) return;

      setState(() {
        _cvName = picked.name;
        _cvPath = localPath;
        _cvBytes = bytes;
        _cvSizeBytes = sizeBytes;
        _cvError = null;
      });
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        message: 'Gagal memilih file CV.',
        isError: true,
      );
    }
  }

  String _formatSize(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _submit() async {
    if (!context.read<ConnectivityCubit>().state.isOnline) {
      showAppSnackBar(
        context,
        message: 'Perubahan hanya dapat dilakukan saat online',
        isError: true,
      );
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_isEdit && _cvName == null) {
      const msg = 'File CV wajib dipilih (PDF, DOC, atau DOCX, maks 2 MB).';
      setState(() => _cvError = msg);
      showAppSnackBar(context, message: msg, isError: true);
      return;
    }

    if (_cvError != null) {
      showAppSnackBar(context, message: _cvError!, isError: true);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final cubit = context.read<LamaranCubit>();

    final result = _isEdit
        ? await cubit.updateLamaran(
            id: widget.existing!.id,
            lowonganId: _selectedLowonganId!,
            deskripsiLamaran: _deskripsiController.text,
            cvPath: _cvPath,
            cvBytes: _cvBytes,
            cvName: _cvName,
            cvSizeBytes: _cvSizeBytes,
          )
        : await cubit.createLamaran(
            lowonganId: _selectedLowonganId!,
            deskripsiLamaran: _deskripsiController.text,
            cvPath: _cvPath,
            cvBytes: _cvBytes,
            cvName: _cvName!,
            cvSizeBytes: _cvSizeBytes,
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
    final cs = Theme.of(context).colorScheme;
    final lowonganItems = context.watch<LowonganCubit>().state.items;
    final dropdownOptions = <Lowongan>[...lowonganItems];

    if (_selectedLowonganId != null &&
        !dropdownOptions.any((l) => l.id == _selectedLowonganId)) {
      dropdownOptions.add(
        widget.existing?.lowongan ??
            Lowongan(
              id: _selectedLowonganId!,
              posisi: 'Lowongan #$_selectedLowonganId',
              perusahaan: '',
              lokasiKerja: '',
              createdAt: '',
            ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Lamaran' : 'Kirim Lamaran'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _selectedLowonganId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pilih Lowongan *',
                  prefixIcon: Icon(Icons.work_outline),
                  border: OutlineInputBorder(),
                ),
                items: dropdownOptions.map((item) {
                  final text = item.perusahaan.isEmpty
                      ? item.posisi
                      : '${item.posisi} - ${item.perusahaan}';
                  return DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(
                      text,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedLowonganId = val),
                validator: (val) =>
                    val == null ? 'Lowongan wajib dipilih' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Lamaran *',
                  hintText: 'Tuliskan ringkasan pengalaman atau motivasi Anda',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val?.trim().isEmpty ?? true)
                    ? 'Deskripsi lamaran wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),
              const Text(
                'Upload CV (PDF, DOC, DOCX • maks 2 MB)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickCv,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(_isEdit ? 'Ganti File CV (opsional)' : 'Pilih File CV'),
              ),
              if (_cvName != null) ...[
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  color: cs.primaryContainer.withValues(alpha: 0.45),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.insert_drive_file_outlined),
                    title: Text(
                      _cvName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      _formatSize(_cvSizeBytes),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        setState(() {
                          _cvName = null;
                          _cvPath = null;
                          _cvBytes = null;
                          _cvSizeBytes = null;
                        });
                      },
                    ),
                  ),
                ),
              ] else if (_isEdit &&
                  widget.existing?.namaCv != null &&
                  widget.existing!.namaCv!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'CV saat ini: ${widget.existing!.namaCv}',
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                ),
              ],
              if (_cvError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _cvError!,
                  style: TextStyle(fontSize: 12.5, color: cs.error),
                ),
              ],
              const SizedBox(height: 24),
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
                    : const Icon(Icons.send_outlined),
                label: Text(_isEdit ? 'Simpan Perubahan' : 'Kirim Lamaran'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
