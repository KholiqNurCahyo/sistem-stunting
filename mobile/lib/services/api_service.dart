import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/balita_models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static const Duration _timeout = Duration(seconds: 20);
  static const String _sessionKey = 'situmbuh_petugas_session_v1';
  static const int _sessionDurationDays = 60; // 2 bulan otomatis logout

  /// Menyimpan sesi login kader yang sedang aktif di aplikasi
  static PetugasUser? currentPetugas;

  static Future<Map<String, dynamic>> checkHealth() async {
    return _get('info');
  }

  static Future<List<AnakSummary>> cariAnak(
    String query, {
    String? jk,
    String? usia,
  }) async {
    final params = <String, String>{
      'q': query.trim(),
      if (jk != null && jk.isNotEmpty) 'jk': jk,
      if (usia != null && usia.isNotEmpty) 'usia': usia,
    };
    final json = await _get('cari_anak', params);
    final list = json['data'] as List<dynamic>? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AnakSummary.fromJson)
        .toList();
  }

  static Future<DetailAnakResponse> getDetailAnak(int id) async {
    final json = await _get('detail_anak', {'id': id.toString()});
    return DetailAnakResponse.fromJson(json);
  }

  static Future<HasilDeteksiMandiri> hitungMandiri({
    required String jk,
    required String modeUmur,
    String? tglLahir,
    String? tglUkur,
    int? umurBulan,
    required double tinggiCm,
    required double beratKg,
    required String jenisUkur,
  }) async {
    final json = await _post('hitung', {
      'jk': jk,
      'mode_umur': modeUmur,
      if (tglLahir != null) 'tgl_lahir': tglLahir,
      if (tglUkur != null) 'tgl_ukur': tglUkur,
      if (umurBulan != null) 'umur_bulan': umurBulan,
      'tinggi_cm': tinggiCm,
      'berat_kg': beratKg,
      'jenis_ukur': jenisUkur,
    });
    return HasilDeteksiMandiri.fromJson(json);
  }

  static Future<PetugasUser> loginPetugas({
    required String username,
    required String password,
  }) async {
    final json = await _post('login', {
      'username': username.trim(),
      'password': password,
    });
    final u = json['user'] as Map<String, dynamic>? ?? {};
    final petugas = PetugasUser(
      id: (u['id'] as num?)?.toInt() ?? 0,
      nama: (u['nama'] ?? 'Petugas').toString(),
      username: (u['username'] ?? '').toString(),
      role: (u['role'] ?? 'petugas').toString(),
      token: (json['token'] ?? '').toString(),
    );
    currentPetugas = petugas;

    try {
      final prefs = await SharedPreferences.getInstance();
      final serverExpSec = (json['expires_at'] as num?)?.toInt();
      final localExpMs = DateTime.now()
          .add(const Duration(days: _sessionDurationDays))
          .millisecondsSinceEpoch;
      final expiresAtMs = serverExpSec != null
          ? (serverExpSec * 1000 < localExpMs ? serverExpSec * 1000 : localExpMs)
          : localExpMs;

      await prefs.setString(
        _sessionKey,
        jsonEncode({
          'id': petugas.id,
          'nama': petugas.nama,
          'username': petugas.username,
          'role': petugas.role,
          'token': petugas.token,
          'expires_at_ms': expiresAtMs,
        }),
      );
    } catch (_) {
      // Abaikan jika plugin penyimpanan belum terdaftar (misal saat hot-reload pertama)
    }

    return petugas;
  }

  /// Memulihkan sesi login tersimpan; otomatis logout jika melewati 2 bulan (60 hari)
  static Future<PetugasUser?> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionKey);
      if (raw == null || raw.isEmpty) {
        currentPetugas = null;
        return null;
      }

      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) {
        await prefs.remove(_sessionKey);
        currentPetugas = null;
        return null;
      }

      final expiresAtMs = (map['expires_at_ms'] as num?)?.toInt() ?? 0;
      final token = (map['token'] ?? '').toString();
      if (token.isEmpty ||
          DateTime.now().millisecondsSinceEpoch >= expiresAtMs) {
        await prefs.remove(_sessionKey);
        currentPetugas = null;
        return null;
      }

      final petugas = PetugasUser(
        id: (map['id'] as num?)?.toInt() ?? 0,
        nama: (map['nama'] ?? 'Petugas').toString(),
        username: (map['username'] ?? '').toString(),
        role: (map['role'] ?? 'petugas').toString(),
        token: token,
      );
      currentPetugas = petugas;
      return petugas;
    } catch (_) {
      currentPetugas = null;
      return null;
    }
  }

  static Future<void> logoutPetugas() async {
    currentPetugas = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
    } catch (_) {}
  }

  static Future<({DashboardStats stats, List<AnakSummary> anak})>
      getDaftarAnakPetugas([String query = '']) async {
    final json = await _getWithToken(
      'daftar_anak',
      params: query.trim().isEmpty ? null : {'q': query.trim()},
      token: currentPetugas?.token,
    );
    final stats = DashboardStats.fromJson(
      json['stats'] as Map<String, dynamic>? ?? {},
    );
    final list = json['data'] as List<dynamic>? ?? [];
    final items = list
        .whereType<Map<String, dynamic>>()
        .map(AnakSummary.fromJson)
        .toList();
    return (stats: stats, anak: items);
  }

  static Future<AnakSummary> tambahAnak({
    required String nama,
    required String tanggalLahir,
    required String jenisKelamin,
    String? nik,
    String? namaIbu,
    String? namaAyah,
    String? alamat,
    String? noHp,
  }) {
    return _simpanAnak(
      action: 'tambah_anak',
      nama: nama,
      tanggalLahir: tanggalLahir,
      jenisKelamin: jenisKelamin,
      nik: nik,
      namaIbu: namaIbu,
      namaAyah: namaAyah,
      alamat: alamat,
      noHp: noHp,
    );
  }

  static Future<AnakSummary> editAnak({
    required int id,
    required String nama,
    required String tanggalLahir,
    required String jenisKelamin,
    String? nik,
    String? namaIbu,
    String? namaAyah,
    String? alamat,
    String? noHp,
  }) {
    return _simpanAnak(
      action: 'edit_anak',
      id: id,
      nama: nama,
      tanggalLahir: tanggalLahir,
      jenisKelamin: jenisKelamin,
      nik: nik,
      namaIbu: namaIbu,
      namaAyah: namaAyah,
      alamat: alamat,
      noHp: noHp,
    );
  }

  static Future<AnakSummary> _simpanAnak({
    required String action,
    int? id,
    required String nama,
    required String tanggalLahir,
    required String jenisKelamin,
    String? nik,
    String? namaIbu,
    String? namaAyah,
    String? alamat,
    String? noHp,
  }) async {
    final json = await _post(
      action,
      {
        if (id != null) 'id': id,
        'nama': nama.trim(),
        'tanggal_lahir': tanggalLahir.trim(),
        'jenis_kelamin': jenisKelamin,
        'nik': nik?.trim() ?? '',
        'nama_ibu': namaIbu?.trim() ?? '',
        'nama_ayah': namaAyah?.trim() ?? '',
        'alamat': alamat?.trim() ?? '',
        'no_hp': noHp?.trim() ?? '',
      },
      token: currentPetugas?.token,
    );
    return AnakSummary.fromJson(json['anak'] as Map<String, dynamic>);
  }

  static Future<void> hapusAnak(int id) async {
    await _post('hapus_anak', {'id': id}, token: currentPetugas?.token);
  }

  static Future<List<PemeriksaanListItem>> getDaftarPemeriksaan({
    String query = '',
    String statusTbu = '',
  }) async {
    final params = <String, String>{};
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    if (statusTbu.trim().isNotEmpty) params['status_tbu'] = statusTbu.trim();

    final json = await _getWithToken(
      'daftar_pemeriksaan',
      params: params.isEmpty ? null : params,
      token: currentPetugas?.token,
    );
    final list = json['data'] as List<dynamic>? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(PemeriksaanListItem.fromJson)
        .toList();
  }

  static Future<PemeriksaanDetail> tambahPemeriksaan({
    required int anakId,
    required String tanggalPeriksa,
    required double beratKg,
    required double tinggiCm,
    required String jenisPengukuran,
    String? catatan,
  }) {
    return _simpanPemeriksaan(
      action: 'tambah_pemeriksaan',
      anakId: anakId,
      tanggalPeriksa: tanggalPeriksa,
      beratKg: beratKg,
      tinggiCm: tinggiCm,
      jenisPengukuran: jenisPengukuran,
      catatan: catatan,
    );
  }

  static Future<PemeriksaanDetail> editPemeriksaan({
    required int id,
    required int anakId,
    required String tanggalPeriksa,
    required double beratKg,
    required double tinggiCm,
    required String jenisPengukuran,
    String? catatan,
  }) {
    return _simpanPemeriksaan(
      action: 'edit_pemeriksaan',
      id: id,
      anakId: anakId,
      tanggalPeriksa: tanggalPeriksa,
      beratKg: beratKg,
      tinggiCm: tinggiCm,
      jenisPengukuran: jenisPengukuran,
      catatan: catatan,
    );
  }

  static Future<PemeriksaanDetail> _simpanPemeriksaan({
    required String action,
    int? id,
    required int anakId,
    required String tanggalPeriksa,
    required double beratKg,
    required double tinggiCm,
    required String jenisPengukuran,
    String? catatan,
  }) async {
    final json = await _post(
      action,
      {
        if (id != null) 'id': id,
        'anak_id': anakId,
        'tanggal_periksa': tanggalPeriksa,
        'berat_kg': beratKg,
        'tinggi_cm': tinggiCm,
        'jenis_pengukuran': jenisPengukuran,
        'catatan': catatan?.trim() ?? '',
      },
      token: currentPetugas?.token,
    );
    return PemeriksaanDetail.fromJson(
      json['pemeriksaan'] as Map<String, dynamic>,
    );
  }

  static Future<void> hapusPemeriksaan(int id) async {
    await _post('hapus_pemeriksaan', {'id': id}, token: currentPetugas?.token);
  }

  static Future<List<AppUserItem>> getDaftarUsers() async {
    final json = await _getWithToken(
      'daftar_users',
      token: currentPetugas?.token,
    );
    final list = json['data'] as List<dynamic>? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AppUserItem.fromJson)
        .toList();
  }

  static Future<void> tambahUser({
    required String nama,
    required String username,
    required String role,
    String? email,
    required String password,
  }) async {
    await _post(
      'tambah_user',
      {
        'nama': nama.trim(),
        'username': username.trim(),
        'role': role,
        'email': email?.trim() ?? '',
        'password': password,
      },
      token: currentPetugas?.token,
    );
  }

  static Future<void> editUser({
    required int id,
    required String nama,
    required String username,
    required String role,
    String? email,
    String? password,
  }) async {
    await _post(
      'edit_user',
      {
        'id': id,
        'nama': nama.trim(),
        'username': username.trim(),
        'role': role,
        'email': email?.trim() ?? '',
        if (password != null && password.isNotEmpty) 'password': password,
      },
      token: currentPetugas?.token,
    );
  }

  static Future<void> hapusUser(int id) async {
    await _post('hapus_user', {'id': id}, token: currentPetugas?.token);
  }

  static Future<Map<String, dynamic>> _get(
    String action, [
    Map<String, String>? params,
  ]) async {
    return _getWithToken(action, params: params);
  }

  static Future<Map<String, dynamic>> _getWithToken(
    String action, {
    Map<String, String>? params,
    String? token,
  }) async {
    return _request(
      () => http
          .get(
            ApiConfig.buildUri(action, params),
            headers: _headers(token: token),
          )
          .timeout(_timeout),
    );
  }

  static Future<Map<String, dynamic>> _post(
    String action,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    return _request(
      () => http
          .post(
            ApiConfig.buildUri(action),
            headers: _headers(token: token, isJson: true),
            body: jsonEncode(body),
          )
          .timeout(_timeout),
    );
  }

  static Map<String, String> _headers({String? token, bool isJson = false}) {
    return {
      'Accept': 'application/json',
      if (isJson) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) ...{
        'Authorization': 'Bearer $token',
        'X-Auth-Token': token,
      },
    };
  }

  static Future<Map<String, dynamic>> _request(
    Future<http.Response> Function() fn,
  ) async {
    try {
      final resp = await fn();
      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Format respons server tidak valid.');
      }
      if (resp.statusCode >= 400 || decoded['ok'] == false) {
        throw ApiException(
          (decoded['message'] ?? 'Permintaan ke server gagal.').toString(),
          statusCode: resp.statusCode,
        );
      }
      return decoded;
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Koneksi ke server terlalu lama. Coba beberapa saat lagi.',
      );
    } on FormatException {
      throw const ApiException(
        'Respons server bukan JSON. Pastikan URL Vercel mengarah ke api_mobile.php.',
      );
    } catch (e) {
      throw ApiException('Terjadi kendala koneksi: $e');
    }
  }
}
