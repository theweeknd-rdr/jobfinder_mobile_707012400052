import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';
import '../models/lamaran.dart';
import 'error_server_widget.dart';

Future<void> openCvUrl(BuildContext context, String? rawUrl) async {
  final resolved = ApiConfig.resolveUrl(rawUrl);
  if (resolved == null) {
    showAppSnackBar(
      context,
      message: 'URL CV tidak tersedia.',
      isError: true,
    );
    return;
  }
  final uri = Uri.tryParse(resolved);
  if (!ApiConfig.isAllowedCvUri(uri)) {
    showAppSnackBar(
      context,
      message: 'URL CV tidak valid.',
      isError: true,
    );
    return;
  }
  try {
    final launched = await launchUrl(
      uri!,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      showAppSnackBar(
        context,
        message: 'Tidak dapat membuka file CV.',
        isError: true,
      );
    }
  } catch (_) {
    if (context.mounted) {
      showAppSnackBar(
        context,
        message: 'Tidak ada aplikasi untuk membuka file CV.',
        isError: true,
      );
    }
  }
}

class LamaranCard extends StatelessWidget {
  final Lamaran lamaran;
  final bool isAdmin;
  final VoidCallback? onOpenCv;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const LamaranCard({
    super.key,
    required this.lamaran,
    required this.isAdmin,
    this.onOpenCv,
    this.onEdit,
    this.onDelete,
  });

  static String formatTanggal(String raw) {
    if (raw.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd/MM/yyyy HH:mm').format(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final posisi = (lamaran.lowongan?.posisi.isNotEmpty ?? false)
        ? lamaran.lowongan!.posisi
        : 'Lowongan #${lamaran.lowonganId}';
    final perusahaan = lamaran.lowongan?.perusahaan ?? '';
    final pelamarName = lamaran.user?.name ?? '';
    final hasCv = (lamaran.cvUrl != null && lamaran.cvUrl!.trim().isNotEmpty);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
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
            Text(
              posisi,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (isAdmin && pelamarName.isNotEmpty) ...[
              const SizedBox(height: 6),
              _MetaRow(
                icon: Icons.person_outline,
                text: 'Pelamar: $pelamarName',
                color: cs.primary,
              ),
            ],
            if (perusahaan.isNotEmpty) ...[
              const SizedBox(height: 4),
              _MetaRow(
                icon: Icons.business_outlined,
                text: perusahaan,
                color: cs.onSurfaceVariant,
              ),
            ],
            const SizedBox(height: 4),
            _MetaRow(
              icon: Icons.notes_outlined,
              text: lamaran.deskripsiLamaran,
              color: cs.onSurface,
              maxLines: 3,
            ),
            if (lamaran.namaCv != null && lamaran.namaCv!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              _MetaRow(
                icon: Icons.description_outlined,
                text: 'CV: ${lamaran.namaCv}',
                color: cs.onSurfaceVariant,
              ),
            ],
            const SizedBox(height: 4),
            _MetaRow(
              icon: Icons.schedule_outlined,
              text: formatTanggal(lamaran.createdAt),
              color: cs.onSurfaceVariant,
            ),
            if (hasCv || onEdit != null || onDelete != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (hasCv && onOpenCv != null)
                    OutlinedButton.icon(
                      onPressed: onOpenCv,
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                      label: const Text('Lihat CV'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  if (onEdit != null)
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Ubah'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  if (onDelete != null)
                    OutlinedButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Hapus'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(color: cs.error.withValues(alpha: 0.6)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final int maxLines;

  const _MetaRow({
    required this.icon,
    required this.text,
    required this.color,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: color),
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
