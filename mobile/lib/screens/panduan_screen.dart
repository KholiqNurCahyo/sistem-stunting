import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../widgets/zona_meter_card.dart';

class PanduanScreen extends StatelessWidget {
  final VoidCallback? onOpenLogin;
  final Future<void> Function()? onLogout;

  const PanduanScreen({
    super.key,
    this.onOpenLogin,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final petugas = ApiService.currentPetugas;

    return Scaffold(
      backgroundColor: AppPalette.bg,
      appBar: AppBar(
        title: const Text('Panduan Orang Tua'),
        backgroundColor: AppPalette.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildAccountStatusCard(petugas),
          const SizedBox(height: 16),
          const Text(
            'Cara Membaca Hasil Anak (Untuk Orang Tua)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 10),
          _zonaInfoCard(
            'Zona Hijau (Normal / Aman)',
            'Tinggi dan berat anak sudah sesuai usianya (Skor Z antara -2.0 sampai +3.0). Pertahankan makan bergizi.',
            AppPalette.green,
            AppPalette.greenSoft,
            Icons.check_circle_rounded,
          ),
          _zonaInfoCard(
            'Zona Kuning (Perlu Perhatian)',
            'Ukuran mulai tertinggal dari batas normal (Skor Z -3.0 sampai -2.0). Tambah telur/ikan setiap hari & pantau tiap bulan.',
            AppPalette.amber,
            AppPalette.amberSoft,
            Icons.info_rounded,
          ),
          _zonaInfoCard(
            'Zona Merah (Butuh Penanganan)',
            'Tinggi/berat jauh di bawah standar (Skor Z di bawah -3.0). Segera konsultasi ke Bidan Desa atau Puskesmas.',
            AppPalette.red,
            AppPalette.redSoft,
            Icons.warning_rounded,
          ),
          const SizedBox(height: 16),
          _buildTipsCard(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildAccountStatusCard(dynamic petugas) {
    final bool isLoggedIn = petugas != null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor:
                isLoggedIn ? AppPalette.primarySoft : const Color(0xFFF1F5F9),
            child: Icon(
              isLoggedIn ? Icons.verified_user_rounded : Icons.person_outline_rounded,
              color: isLoggedIn ? AppPalette.primaryDark : AppPalette.muted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLoggedIn ? petugas.nama : 'Mode Orang Tua / Warga',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isLoggedIn
                      ? 'Login aktif sebagai ${petugas.role.toUpperCase()} (tersimpan 2 bulan).'
                      : 'Akses melihat hasil timbang, cek mandiri & panduan.',
                  style: const TextStyle(fontSize: 12.5, color: AppPalette.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isLoggedIn)
            OutlinedButton(
              onPressed: onLogout == null ? null : () => onLogout!(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppPalette.red,
                side: const BorderSide(color: AppPalette.red),
              ),
              child: const Text('Keluar'),
            )
          else
            FilledButton(
              onPressed: onOpenLogin,
              style: FilledButton.styleFrom(backgroundColor: AppPalette.primary),
              child: const Text('Login'),
            ),
        ],
      ),
    );
  }

  Widget _zonaInfoCard(
    String judul,
    String desc,
    Color accent,
    Color softBg,
    IconData icon,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withAlpha(64)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppPalette.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kunci Cegah Stunting di Rumah',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 8),
          Text('• Berikan protein hewani setiap hari (telur, ikan, ayam, daging).',
              style: TextStyle(fontSize: 13, height: 1.45)),
          Text('• Lanjutkan ASI eksklusif 0–6 bulan dan MP-ASI bergizi seimbang.',
              style: TextStyle(fontSize: 13, height: 1.45)),
          Text('• Datang rutin ke Posyandu sebulan sekali untuk memantau grafik anak.',
              style: TextStyle(fontSize: 13, height: 1.45)),
        ],
      ),
    );
  }
}
