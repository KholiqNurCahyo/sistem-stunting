// Model data untuk respons JSON dari api_mobile.php (TiDB Cloud via Vercel)

class PenjelasanGizi {
  final String labelAwam;
  final String zona;
  final String selisihBadge;
  final String ringkasanAngka;
  final String artiSkor;
  final String rentangNormal;
  final String medianStr;
  final double posisiPersen;

  const PenjelasanGizi({
    required this.labelAwam,
    required this.zona,
    required this.selisihBadge,
    required this.ringkasanAngka,
    required this.artiSkor,
    required this.rentangNormal,
    required this.medianStr,
    required this.posisiPersen,
  });

  factory PenjelasanGizi.fromJson(Map<String, dynamic> json) {
    return PenjelasanGizi(
      labelAwam: (json['label_awam'] ?? '-').toString(),
      zona: (json['zona'] ?? '-').toString(),
      selisihBadge: (json['selisih_badge'] ?? '-').toString(),
      ringkasanAngka: (json['ringkasan_angka'] ?? '-').toString(),
      artiSkor: (json['arti_skor'] ?? '-').toString(),
      rentangNormal: (json['rentang_normal'] ?? '—').toString(),
      medianStr: (json['median_str'] ?? '—').toString(),
      posisiPersen: _toDouble(json['posisi_persen'], fallback: 50.0),
    );
  }
}

class ReferensiRentang {
  final double minNormal;
  final double maxNormal;
  final double median;

  const ReferensiRentang({
    required this.minNormal,
    required this.maxNormal,
    required this.median,
  });

  factory ReferensiRentang.fromJson(Map<String, dynamic> json) {
    return ReferensiRentang(
      minNormal: _toDouble(json['min_normal']),
      maxNormal: _toDouble(json['max_normal']),
      median: _toDouble(json['median']),
    );
  }
}

class RingkasanPemeriksaan {
  final String tanggalPeriksa;
  final double tinggiCm;
  final double beratKg;
  final int umurBulan;
  final String statusTbu;
  final double zscoreTbu;
  final String statusBbu;

  const RingkasanPemeriksaan({
    required this.tanggalPeriksa,
    required this.tinggiCm,
    required this.beratKg,
    required this.umurBulan,
    required this.statusTbu,
    required this.zscoreTbu,
    required this.statusBbu,
  });

  factory RingkasanPemeriksaan.fromJson(Map<String, dynamic> json) {
    return RingkasanPemeriksaan(
      tanggalPeriksa: (json['tanggal_periksa'] ?? '').toString(),
      tinggiCm: _toDouble(json['tinggi_cm']),
      beratKg: _toDouble(json['berat_kg']),
      umurBulan: _toInt(json['umur_bulan']),
      statusTbu: (json['status_tbu'] ?? 'Normal').toString(),
      zscoreTbu: _toDouble(json['zscore_tbu']),
      statusBbu: (json['status_bbu'] ?? 'Normal').toString(),
    );
  }
}

class AnakSummary {
  final int id;
  final String nama;
  final String? nik;
  final String tanggalLahir;
  final String usiaSekarang;
  final String jenisKelamin;
  final String? namaIbu;
  final String? namaAyah;
  final String? alamat;
  final String? noHp;
  final int totalPeriksa;
  final String? statusTerakhir;
  final RingkasanPemeriksaan? pemeriksaanTerakhir;

  const AnakSummary({
    required this.id,
    required this.nama,
    this.nik,
    required this.tanggalLahir,
    required this.usiaSekarang,
    required this.jenisKelamin,
    this.namaIbu,
    this.namaAyah,
    this.alamat,
    this.noHp,
    this.totalPeriksa = 0,
    this.statusTerakhir,
    this.pemeriksaanTerakhir,
  });

  factory AnakSummary.fromJson(Map<String, dynamic> json) {
    final last = json['pemeriksaan_terakhir'];
    return AnakSummary(
      id: _toInt(json['id']),
      nama: (json['nama'] ?? '').toString(),
      nik: json['nik']?.toString(),
      tanggalLahir: (json['tanggal_lahir'] ?? '').toString(),
      usiaSekarang: (json['usia_sekarang'] ?? '-').toString(),
      jenisKelamin: (json['jenis_kelamin'] ?? 'L').toString(),
      namaIbu: json['nama_ibu']?.toString(),
      namaAyah: json['nama_ayah']?.toString(),
      alamat: json['alamat']?.toString(),
      noHp: json['no_hp']?.toString(),
      totalPeriksa: _toInt(json['total_periksa']),
      statusTerakhir: json['status_terakhir']?.toString(),
      pemeriksaanTerakhir: last is Map<String, dynamic>
          ? RingkasanPemeriksaan.fromJson(last)
          : null,
    );
  }
}

class PemeriksaanDetail {
  final int id;
  final int anakId;
  final String tanggalPeriksa;
  final int umurBulan;
  final double beratKg;
  final double tinggiCm;
  final String jenisPengukuran;
  final double zscoreTbu;
  final String statusTbu;
  final double zscoreBbu;
  final String statusBbu;
  final String? catatan;
  final String namaPetugas;
  final PenjelasanGizi? penjelasanTbu;
  final PenjelasanGizi? penjelasanBbu;

  const PemeriksaanDetail({
    required this.id,
    required this.anakId,
    required this.tanggalPeriksa,
    required this.umurBulan,
    required this.beratKg,
    required this.tinggiCm,
    required this.jenisPengukuran,
    required this.zscoreTbu,
    required this.statusTbu,
    required this.zscoreBbu,
    required this.statusBbu,
    this.catatan,
    required this.namaPetugas,
    this.penjelasanTbu,
    this.penjelasanBbu,
  });

  factory PemeriksaanDetail.fromJson(Map<String, dynamic> json) {
    return PemeriksaanDetail(
      id: _toInt(json['id']),
      anakId: _toInt(json['anak_id']),
      tanggalPeriksa: (json['tanggal_periksa'] ?? '').toString(),
      umurBulan: _toInt(json['umur_bulan']),
      beratKg: _toDouble(json['berat_kg']),
      tinggiCm: _toDouble(json['tinggi_cm']),
      jenisPengukuran: (json['jenis_pengukuran'] ?? 'TB').toString(),
      zscoreTbu: _toDouble(json['zscore_tbu']),
      statusTbu: (json['status_tbu'] ?? 'Normal').toString(),
      zscoreBbu: _toDouble(json['zscore_bbu']),
      statusBbu: (json['status_bbu'] ?? 'Normal').toString(),
      catatan: json['catatan']?.toString(),
      namaPetugas: (json['nama_petugas'] ?? 'Petugas Posyandu').toString(),
      penjelasanTbu: json['penjelasan_tbu'] is Map<String, dynamic>
          ? PenjelasanGizi.fromJson(
              json['penjelasan_tbu'] as Map<String, dynamic>)
          : null,
      penjelasanBbu: json['penjelasan_bbu'] is Map<String, dynamic>
          ? PenjelasanGizi.fromJson(
              json['penjelasan_bbu'] as Map<String, dynamic>)
          : null,
    );
  }
}

class DetailAnakResponse {
  final AnakSummary anak;
  final PemeriksaanDetail? terakhir;
  final List<PemeriksaanDetail> riwayat;

  const DetailAnakResponse({
    required this.anak,
    required this.terakhir,
    required this.riwayat,
  });

  factory DetailAnakResponse.fromJson(Map<String, dynamic> json) {
    final rawRiwayat = json['riwayat'] as List<dynamic>? ?? [];
    return DetailAnakResponse(
      anak: AnakSummary.fromJson(json['anak'] as Map<String, dynamic>),
      terakhir: json['terakhir'] is Map<String, dynamic>
          ? PemeriksaanDetail.fromJson(json['terakhir'] as Map<String, dynamic>)
          : null,
      riwayat: rawRiwayat
          .whereType<Map<String, dynamic>>()
          .map(PemeriksaanDetail.fromJson)
          .toList(),
    );
  }
}

class HasilDeteksiMandiri {
  final int umurBulan;
  final String jk;
  final double tinggiCm;
  final double beratKg;
  final String jenisUkur;
  final String statusTbu;
  final double zscoreTbu;
  final String rekomendasiTbu;
  final String statusBbu;
  final double zscoreBbu;
  final String rekomendasiBbu;
  final PenjelasanGizi penjelasanTbu;
  final PenjelasanGizi penjelasanBbu;

  const HasilDeteksiMandiri({
    required this.umurBulan,
    required this.jk,
    required this.tinggiCm,
    required this.beratKg,
    required this.jenisUkur,
    required this.statusTbu,
    required this.zscoreTbu,
    required this.rekomendasiTbu,
    required this.statusBbu,
    required this.zscoreBbu,
    required this.rekomendasiBbu,
    required this.penjelasanTbu,
    required this.penjelasanBbu,
  });

  factory HasilDeteksiMandiri.fromJson(Map<String, dynamic> json) {
    final input = json['input'] as Map<String, dynamic>? ?? {};
    final tbu = json['tbu'] as Map<String, dynamic>? ?? {};
    final bbu = json['bbu'] as Map<String, dynamic>? ?? {};
    return HasilDeteksiMandiri(
      umurBulan: _toInt(input['umur_bulan']),
      jk: (input['jk'] ?? 'L').toString(),
      tinggiCm: _toDouble(input['tinggi_cm']),
      beratKg: _toDouble(input['berat_kg']),
      jenisUkur: (input['jenis_ukur'] ?? 'TB').toString(),
      statusTbu: (tbu['status'] ?? 'Normal').toString(),
      zscoreTbu: _toDouble(tbu['zscore']),
      rekomendasiTbu: (tbu['rekomendasi'] ?? '').toString(),
      statusBbu: (bbu['status'] ?? 'Normal').toString(),
      zscoreBbu: _toDouble(bbu['zscore']),
      rekomendasiBbu: (bbu['rekomendasi'] ?? '').toString(),
      penjelasanTbu: PenjelasanGizi.fromJson(
          json['penjelasan_tbu'] as Map<String, dynamic>? ?? {}),
      penjelasanBbu: PenjelasanGizi.fromJson(
          json['penjelasan_bbu'] as Map<String, dynamic>? ?? {}),
    );
  }
}

class PetugasUser {
  final int id;
  final String nama;
  final String username;
  final String role;
  final String token;

  const PetugasUser({
    required this.id,
    required this.nama,
    required this.username,
    required this.role,
    required this.token,
  });
}

class DashboardStats {
  final int totalAnak;
  final int totalPemeriksaan;
  final int totalDiperiksa;
  final int totalStunting;

  const DashboardStats({
    required this.totalAnak,
    required this.totalPemeriksaan,
    required this.totalDiperiksa,
    required this.totalStunting,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalAnak: _toInt(json['total_anak']),
      totalPemeriksaan: _toInt(json['total_pemeriksaan']),
      totalDiperiksa: _toInt(json['total_diperiksa']),
      totalStunting: _toInt(json['total_stunting']),
    );
  }
}

class PemeriksaanListItem {
  final int id;
  final int anakId;
  final String namaAnak;
  final String jenisKelamin;
  final String? namaIbu;
  final String tanggalPeriksa;
  final int umurBulan;
  final double beratKg;
  final double tinggiCm;
  final String jenisPengukuran;
  final double zscoreTbu;
  final String statusTbu;
  final double zscoreBbu;
  final String statusBbu;
  final String? catatan;
  final String namaPetugas;

  const PemeriksaanListItem({
    required this.id,
    required this.anakId,
    required this.namaAnak,
    required this.jenisKelamin,
    this.namaIbu,
    required this.tanggalPeriksa,
    required this.umurBulan,
    required this.beratKg,
    required this.tinggiCm,
    required this.jenisPengukuran,
    required this.zscoreTbu,
    required this.statusTbu,
    required this.zscoreBbu,
    required this.statusBbu,
    this.catatan,
    required this.namaPetugas,
  });

  factory PemeriksaanListItem.fromJson(Map<String, dynamic> json) {
    return PemeriksaanListItem(
      id: _toInt(json['id']),
      anakId: _toInt(json['anak_id']),
      namaAnak: (json['nama_anak'] ?? '').toString(),
      jenisKelamin: (json['jenis_kelamin'] ?? 'L').toString(),
      namaIbu: json['nama_ibu']?.toString(),
      tanggalPeriksa: (json['tanggal_periksa'] ?? '').toString(),
      umurBulan: _toInt(json['umur_bulan']),
      beratKg: _toDouble(json['berat_kg']),
      tinggiCm: _toDouble(json['tinggi_cm']),
      jenisPengukuran: (json['jenis_pengukuran'] ?? 'TB').toString(),
      zscoreTbu: _toDouble(json['zscore_tbu']),
      statusTbu: (json['status_tbu'] ?? 'Normal').toString(),
      zscoreBbu: _toDouble(json['zscore_bbu']),
      statusBbu: (json['status_bbu'] ?? 'Normal').toString(),
      catatan: json['catatan']?.toString(),
      namaPetugas: (json['nama_petugas'] ?? 'Petugas Posyandu').toString(),
    );
  }
}

class AppUserItem {
  final int id;
  final String nama;
  final String username;
  final String? email;
  final String role;

  const AppUserItem({
    required this.id,
    required this.nama,
    required this.username,
    this.email,
    required this.role,
  });

  factory AppUserItem.fromJson(Map<String, dynamic> json) {
    return AppUserItem(
      id: _toInt(json['id']),
      nama: (json['nama'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: json['email']?.toString(),
      role: (json['role'] ?? 'petugas').toString(),
    );
  }
}

int _toInt(dynamic val, {int fallback = 0}) {
  if (val is int) return val;
  if (val is num) return val.toInt();
  return int.tryParse(val?.toString() ?? '') ?? fallback;
}

double _toDouble(dynamic val, {double fallback = 0.0}) {
  if (val is double) return val;
  if (val is num) return val.toDouble();
  return double.tryParse(val?.toString() ?? '') ?? fallback;
}
