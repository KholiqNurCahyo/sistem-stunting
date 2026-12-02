import 'package:flutter/material.dart';

import '../models/balita_models.dart';
import '../services/api_service.dart';
import '../widgets/kader_forms.dart';
import '../widgets/zona_meter_card.dart';

class DetailAnakScreen extends StatefulWidget {
  final int anakId;
  final String namaAwal;

  const DetailAnakScreen({
    super.key,
    required this.anakId,
    required this.namaAwal,
  });

  @override
  State<DetailAnakScreen> createState() => _DetailAnakScreenState();
}

class _DetailAnakScreenState extends State<DetailAnakScreen> {
  late Future<DetailAnakResponse> _future;
  bool _changed = false;

  bool get _isPetugas => ApiService.currentPetugas != null;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getDetailAnak(widget.anakId);
  }

  void _reload({bool markChanged = false}) {
    setState(() {
      if (markChanged) _changed = true;
      _future = ApiService.getDetailAnak(widget.anakId);
    });
  }

  Future<void> _editAnak(AnakSummary anak) async {
    final updated = await showAnakFormSheet(context, existing: anak);
    if (updated != null && mounted) {
      _reload(markChanged: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil balita berhasil diperbarui.')),
      );
    }
  }

  Future<void> _hapusAnak(AnakSummary anak) async {
    final ok = await confirmDeleteDialog(
      context,
      title: 'Hapus Data Balita?',
      message:
          'Data ${anak.nama} beserta seluruh riwayat penimbangannya akan dihapus permanen.',
    );
    if (!ok || !mounted) return;
    try {
      await ApiService.hapusAnak(anak.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppPalette.red, content: Text(e.toString())),
      );
    }
  }

  Future<void> _tambahPeriksa(AnakSummary anak) async {
    final saved = await showPemeriksaanFormSheet(
      context,
      anakList: [anak],
      initialAnak: anak,
    );
    if (saved != null && mounted) {
      _reload(markChanged: true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppPalette.primaryDark,
          content: Text('Pemeriksaan disimpan (${saved.statusTbu}).'),
        ),
      );
    }
  }

  Future<void> _editPeriksa(AnakSummary anak, PemeriksaanDetail p) async {
    final saved = await showPemeriksaanFormSheet(
      context,
      anakList: [anak],
      initialAnakId: anak.id,
      editPemeriksaanId: p.id,
      initialTanggal: p.tanggalPeriksa,
      initialTinggi: p.tinggiCm,
      initialBerat: p.beratKg,
      initialJenisUkur: p.jenisPengukuran,
      initialCatatan: p.catatan,
    );
    if (saved != null && mounted) {
      _reload(markChanged: true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppPalette.primaryDark,
          content: Text('Pemeriksaan diperbarui (${saved.statusTbu}).'),
        ),
      );
    }
  }

  Future<void> _hapusPeriksa(PemeriksaanDetail p) async {
    final ok = await confirmDeleteDialog(
      context,
      title: 'Hapus Data Pemeriksaan?',
      message:
          'Catatan pemeriksaan tanggal ${formatTanggalIndo(p.tanggalPeriksa)} akan dihapus.',
    );
    if (!ok || !mounted) return;
    try {
      await ApiService.hapusPemeriksaan(p.id);
      if (!mounted) return;
      _reload(markChanged: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data pemeriksaan berhasil dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppPalette.red, content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _changed);
        }
      },
      child: FutureBuilder<DetailAnakResponse>(
        future: _future,
        builder: (context, snapshot) {
          final anakData = snapshot.data?.anak;
          return Scaffold(
            backgroundColor: AppPalette.bg,
            appBar: AppBar(
              title: Text(anakData?.nama ?? widget.namaAwal),
              backgroundColor: AppPalette.surface,
              surfaceTintColor: Colors.transparent,
              actions: [
                if (_isPetugas && anakData != null) ...[
                  IconButton(
                    onPressed: () => _editAnak(anakData),
                    icon: const Icon(Icons.edit_rounded),
                    tooltip: 'Edit Profil Balita',
                  ),
                  IconButton(
                    onPressed: () => _hapusAnak(anakData),
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppPalette.red),
                    tooltip: 'Hapus Balita',
                  ),
                ],
                IconButton(
                  onPressed: () => _reload(),
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: 'Muat ulang data',
                ),
              ],
            ),
            floatingActionButton: (_isPetugas && anakData != null)
                ? FloatingActionButton.extended(
                    onPressed: () => _tambahPeriksa(anakData),
                    backgroundColor: AppPalette.green,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.add_chart_rounded),
                    label: const Text('Catat Timbang'),
                  )
                : null,
            body: _buildBody(snapshot),
          );
        },
      ),
    );
  }

  Widget _buildBody(AsyncSnapshot<DetailAnakResponse> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: AppPalette.primary),
      );
    }

    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 48, color: AppPalette.amber),
              const SizedBox(height: 12),
              Text(
                snapshot.error.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppPalette.ink),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _reload(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final data = snapshot.data!;
    final anak = data.anak;
    final terakhir = data.terakhir;

    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, _isPetugas ? 84 : 24),
        children: [
          _buildProfilCard(anak),
          const SizedBox(height: 14),
          if (terakhir == null)
            _buildBelumDiperiksa(anak.nama)
          else ...[
            _buildStatusUtamaCard(terakhir),
            const SizedBox(height: 14),
            if (terakhir.penjelasanTbu != null)
              ZonaMeterCard(
                judul:
                    'Tinggi / Panjang Badan (${terakhir.jenisPengukuran == 'PB' ? 'Telentang' : 'Berdiri'})',
                angkaUtama: '${terakhir.tinggiCm.toStringAsFixed(1)} cm',
                status: terakhir.statusTbu,
                zscore: terakhir.zscoreTbu,
                penjelasan: terakhir.penjelasanTbu!,
                isTinggi: true,
              ),
            const SizedBox(height: 14),
            if (terakhir.penjelasanBbu != null)
              ZonaMeterCard(
                judul: 'Berat Badan Anak',
                angkaUtama: '${terakhir.beratKg.toStringAsFixed(2)} kg',
                status: terakhir.statusBbu,
                zscore: terakhir.zscoreBbu,
                penjelasan: terakhir.penjelasanBbu!,
                isTinggi: false,
              ),
            const SizedBox(height: 14),
            _buildTipsRumah(),
            const SizedBox(height: 18),
            const Text(
              'Riwayat Penimbangan Posyandu',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppPalette.ink,
              ),
            ),
            const SizedBox(height: 10),
            ...data.riwayat.map((p) => _buildRiwayatItem(anak, p)),
          ],
        ],
      ),
    );
  }

  Widget _buildProfilCard(AnakSummary anak) {
    final isL = anak.jenisKelamin == 'L';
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
              CircleAvatar(
                radius: 24,
                backgroundColor:
                    isL ? const Color(0xFFE0F2FE) : const Color(0xFFFCE7F3),
                child: Icon(
                  Icons.child_care_rounded,
                  color:
                      isL ? const Color(0xFF0284C7) : const Color(0xFFDB2777),
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      anak.nama,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${isL ? 'Laki-laki' : 'Perempuan'} • Usia ${anak.usiaSekarang}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppPalette.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: AppPalette.border),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _infoMini('Tanggal Lahir', formatTanggalIndo(anak.tanggalLahir)),
              _infoMini('Nama Ibu',
                  anak.namaIbu?.isNotEmpty == true ? anak.namaIbu! : '—'),
              if (anak.namaAyah?.isNotEmpty == true)
                _infoMini('Nama Ayah', anak.namaAyah!),
              if (anak.noHp?.isNotEmpty == true)
                _infoMini('No. HP', anak.noHp!),
              _infoMini('Alamat',
                  anak.alamat?.isNotEmpty == true ? anak.alamat! : '—'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoMini(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppPalette.muted)),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppPalette.ink,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusUtamaCard(PemeriksaanDetail p) {
    final theme = statusTheme(p.statusTbu);
    String judul = 'Pertumbuhan Normal';
    String pesan =
        'Tinggi badan anak sesuai standar seusianya. Pertahankan pola makan bergizi dan rutin timbang di Posyandu.';

    if (p.statusTbu == 'Sangat Pendek') {
      judul = 'Perlu Penanganan: Sangat Pendek';
      pesan =
          'Tinggi badan berada jauh di bawah standar. Segera konsultasikan ke Bidan Desa atau Puskesmas untuk evaluasi gizi.';
    } else if (p.statusTbu == 'Pendek') {
      judul = 'Perlu Perhatian: Pendek (Risiko Stunting)';
      pesan =
          'Tinggi badan masih di bawah batas normal. Tambah asupan protein hewani (telur/ikan setiap hari) dan pantau bulan depan.';
    } else if (p.statusTbu == 'Tinggi') {
      judul = 'Pertumbuhan Sangat Baik (Tinggi)';
      pesan =
          'Tinggi badan anak di atas rata-rata seusianya. Pertahankan asupan makanan bergizi seimbang.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.softBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.accent.withAlpha(90)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(theme.icon, color: theme.accent, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: theme.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pesan,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pemeriksaan terakhir: ${formatTanggalIndo(p.tanggalPeriksa)} (usia ${p.umurBulan} bln)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

  Widget _buildTipsRumah() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.primarySoft.withAlpha(140),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.primary.withAlpha(64)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '3 Langkah Praktis di Rumah',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppPalette.primaryDark,
            ),
          ),
          SizedBox(height: 8),
          Text(
              '1. Protein hewani harian: minimal 1 butir telur atau ikan setiap hari.',
              style:
                  TextStyle(fontSize: 13, color: AppPalette.ink, height: 1.4)),
          SizedBox(height: 4),
          Text(
              '2. Timbang rutin tiap bulan di Posyandu untuk memantau kenaikan tinggi & berat.',
              style:
                  TextStyle(fontSize: 13, color: AppPalette.ink, height: 1.4)),
          SizedBox(height: 4),
          Text('3. Pastikan air minum matang dan cuci tangan pakai sabun.',
              style:
                  TextStyle(fontSize: 13, color: AppPalette.ink, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildRiwayatItem(AnakSummary anak, PemeriksaanDetail p) {
    final theme = statusTheme(p.statusTbu);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${formatTanggalIndo(p.tanggalPeriksa)} • ${p.umurBulan} bln',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.softBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  p.statusTbu,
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
            children: [
              Text(
                'Tinggi: ${p.tinggiCm.toStringAsFixed(1)} cm',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 16),
              Text(
                'Berat: ${p.beratKg.toStringAsFixed(2)} kg',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (p.catatan != null && p.catatan!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Catatan: ${p.catatan}',
              style: const TextStyle(fontSize: 12, color: AppPalette.muted),
            ),
          ],
          if (_isPetugas) ...[
            const Divider(height: 16, color: AppPalette.border),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _editPeriksa(anak, p),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: () => _hapusPeriksa(p),
                  style: TextButton.styleFrom(foregroundColor: AppPalette.red),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBelumDiperiksa(String nama) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.scale_rounded, size: 42, color: AppPalette.primary),
          const SizedBox(height: 10),
          const Text(
            'Belum Ada Data Penimbangan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '$nama sudah terdaftar di Posyandu. Silakan hadir pada jadwal penimbangan berikutnya.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
        ],
      ),
    );
  }
}
