import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sistemstunting/main.dart';
import 'package:sistemstunting/services/api_service.dart';

void main() {
  testWidgets(
      'Halaman awal menampilkan Login dengan opsi Lanjutkan Tanpa Login, dan mode tanpa login read-only dengan filter',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    ApiService.currentPetugas = null;

    await tester.pumpWidget(const SiTumbuhApp());
    await tester.pumpAndSettle();

    // 1. Saat pertama kali masuk muncul menu Login + Lanjutkan Tanpa Login
    expect(find.text('Masuk Petugas / Kader'), findsOneWidget);
    expect(find.text('Lanjutkan Tanpa Login'), findsOneWidget);

    // 2. Ketuk Lanjutkan Tanpa Login -> hanya 3 tab (tidak ada tab Kelola)
    await tester.tap(find.text('Lanjutkan Tanpa Login'));
    await tester.pumpAndSettle();

    expect(find.text('Cek Anak'), findsOneWidget);
    expect(find.text('Cek Mandiri'), findsOneWidget);
    expect(find.text('Panduan'), findsOneWidget);
    expect(find.text('Kelola'), findsNothing);

    // 3. Filter Jenis Kelamin & Usia tersedia di halaman Cek Anak
    expect(find.text('Jenis Kelamin'), findsOneWidget);
    expect(find.text('Kelompok Usia'), findsOneWidget);
    expect(find.text('Laki-laki'), findsOneWidget);
    expect(find.text('Perempuan'), findsOneWidget);
    expect(find.text('0–11 bln'), findsOneWidget);

    // 4. Buka tab Panduan -> kartu Koneksi Server Database (Vercel) sudah dihapus
    await tester.tap(find.text('Panduan'));
    await tester.pumpAndSettle();

    expect(find.text('Koneksi Server Database (Vercel)'), findsNothing);
    expect(find.text('Tes Koneksi Database'), findsNothing);
    expect(find.text('Cara Membaca Hasil Anak (Untuk Orang Tua)'), findsOneWidget);
  });

  test('Sesi login tersimpan dipulihkan sebelum 2 bulan dan otomatis logout jika melewati 2 bulan',
      () async {
    final validExp =
        DateTime.now().add(const Duration(days: 59)).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'situmbuh_petugas_session_v1': jsonEncode({
        'id': 1,
        'nama': 'Administrator',
        'username': 'admin',
        'role': 'admin',
        'token': 'abc.def',
        'expires_at_ms': validExp,
      }),
    });

    final restored = await ApiService.restoreSession();
    expect(restored, isNotNull);
    expect(restored!.username, 'admin');

    // Simulasikan waktu sudah melewati 60 hari (expired)
    final expiredExp =
        DateTime.now().subtract(const Duration(minutes: 1)).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'situmbuh_petugas_session_v1': jsonEncode({
        'id': 1,
        'nama': 'Administrator',
        'username': 'admin',
        'role': 'admin',
        'token': 'abc.def',
        'expires_at_ms': expiredExp,
      }),
    });

    final expiredResult = await ApiService.restoreSession();
    expect(expiredResult, isNull);
    expect(ApiService.currentPetugas, isNull);
  });
}
