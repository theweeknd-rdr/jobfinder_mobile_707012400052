import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/lowongan.dart';

class LowonganCard extends StatelessWidget {
  final Lowongan lowongan;
  final VoidCallback onTap;

  const LowonganCard({
    super.key,
    required this.lowongan,
    required this.onTap,
  });

  static String formatGaji(int? gaji) {
    if (gaji == null) return '-';
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(gaji);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lowongan.posisi,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.business_outlined,
                      text: lowongan.perusahaan,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(height: 4),
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      text: lowongan.lokasiKerja,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(height: 4),
                    _InfoRow(
                      icon: Icons.payments_outlined,
                      text: 'Gaji: ${formatGaji(lowongan.gaji)}',
                      color: lowongan.gaji != null
                          ? cs.primary
                          : cs.onSurfaceVariant,
                      isBold: lowongan.gaji != null,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final bool isBold;

  const _InfoRow({
    required this.icon,
    required this.text,
    required this.color,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
