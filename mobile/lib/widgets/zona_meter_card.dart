import 'package:flutter/material.dart';

import '../models/balita_models.dart';
import 'rich_html_text.dart';

/// Palet warna cerah dan ramah orang tua awam
class AppPalette {
  static const Color bg = Color(0xFFF6FAFC);
  static const Color surface = Colors.white;
  static const Color primary = Color(0xFF0891B2); // Cyan cerah klinis
  static const Color primaryDark = Color(0xFF0E7490);
  static const Color primarySoft = Color(0xFFE0F7FA);
  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF475569);
  static const Color border = Color(0xFFE2E8F0);

  static const Color green = Color(0xFF16A34A);
  static const Color greenSoft = Color(0xFFDCFCE7);
  static const Color amber = Color(0xFFD97706);
  static const Color amberSoft = Color(0xFFFEF3C7);
  static const Color red = Color(0xFFDC2626);
  static const Color redSoft = Color(0xFFFEE2E2);
  static const Color blue = Color(0xFF0284C7);
  static const Color blueSoft = Color(0xFFE0F2FE);
}

({Color accent, Color softBg, IconData icon}) statusTheme(String status) {
  switch (status) {
    case 'Sangat Pendek':
    case 'Sangat Kurang':
      return (
        accent: AppPalette.red,
        softBg: AppPalette.redSoft,
        icon: Icons.warning_rounded,
      );
    case 'Pendek':
    case 'Kurang':
    case 'Risiko Lebih':
      return (
        accent: AppPalette.amber,
        softBg: AppPalette.amberSoft,
        icon: Icons.info_rounded,
      );
    case 'Tinggi':
      return (
        accent: AppPalette.blue,
        softBg: AppPalette.blueSoft,
        icon: Icons.verified_rounded,
      );
    default:
      return (
        accent: AppPalette.green,
        softBg: AppPalette.greenSoft,
        icon: Icons.check_circle_rounded,
      );
  }
}

/// Kartu indikator visual Tinggi / Berat Badan yang mudah dipahami orang tua awam
class ZonaMeterCard extends StatelessWidget {
  final String judul;
  final String angkaUtama;
  final String status;
  final double zscore;
  final PenjelasanGizi penjelasan;
  final bool isTinggi;

  const ZonaMeterCard({
    super.key,
    required this.judul,
    required this.angkaUtama,
    required this.status,
    required this.zscore,
    required this.penjelasan,
    this.isTinggi = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = statusTheme(status);
    final pos = (penjelasan.posisiPersen / 100.0).clamp(0.04, 0.96);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.muted,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.softBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  penjelasan.selisihBadge,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                angkaUtama,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  penjelasan.labelAwam,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Meter warna zona
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final markerX = (width * pos) - 9;
              return SizedBox(
                height: 26,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Row(
                        children: isTinggi
                            ? const [
                                Expanded(flex: 25, child: ColoredBox(color: Color(0xFFFCA5A5), child: SizedBox(height: 12))),
                                Expanded(flex: 20, child: ColoredBox(color: Color(0xFFFCD34D), child: SizedBox(height: 12))),
                                Expanded(flex: 45, child: ColoredBox(color: Color(0xFF86EFAC), child: SizedBox(height: 12))),
                                Expanded(flex: 10, child: ColoredBox(color: Color(0xFF7DD3FC), child: SizedBox(height: 12))),
                              ]
                            : const [
                                Expanded(flex: 20, child: ColoredBox(color: Color(0xFFFCA5A5), child: SizedBox(height: 12))),
                                Expanded(flex: 20, child: ColoredBox(color: Color(0xFFFCD34D), child: SizedBox(height: 12))),
                                Expanded(flex: 45, child: ColoredBox(color: Color(0xFF86EFAC), child: SizedBox(height: 12))),
                                Expanded(flex: 15, child: ColoredBox(color: Color(0xFFFDE68A), child: SizedBox(height: 12))),
                              ],
                      ),
                    ),
                    Positioned(
                      left: markerX.clamp(0.0, width - 18),
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.accent, width: 4),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x26000000),
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isTinggi ? 'Sangat Pendek' : 'Sangat Kurang',
                style: const TextStyle(fontSize: 10, color: AppPalette.muted),
              ),
              const Text(
                'Normal (Aman)',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.green,
                ),
              ),
              Text(
                isTinggi ? 'Tinggi' : 'Lebih',
                style: const TextStyle(fontSize: 10, color: AppPalette.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichStrongText(
                  penjelasan.ringkasanAngka,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 6),
                RichStrongText(
                  penjelasan.artiSkor,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: AppPalette.muted,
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

/// Format tanggal YYYY-MM-DD ke dd/MM/yyyy agar mudah dibaca orang tua
String formatTanggalIndo(String isoDate) {
  final parts = isoDate.split('-');
  if (parts.length == 3) {
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }
  return isoDate;
}
