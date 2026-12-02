<?php
/**
 * Modul Standar Antropometri Anak
 * Mengacu pada Peraturan Menteri Kesehatan RI No. 2 Tahun 2020 (WHO Child Growth Standards)
 */

function get_who_tables(): array {
    static $tables = null;
    if ($tables === null) {
        $path = __DIR__ . '/who_tables.json';
        if (file_exists($path)) {
            $json = file_get_contents($path);
            $tables = json_decode($json, true) ?: [];
        } else {
            $tables = [];
        }
    }
    return $tables;
}

/**
 * Hitung umur dalam bulan penuh sesuai standar Kemenkes
 */
function hitung_umur_bulan(string $tanggal_lahir, string $tanggal_periksa): int {
    try {
        $d1 = new DateTime($tanggal_lahir);
        $d2 = new DateTime($tanggal_periksa);
        if ($d2 < $d1) return 0;
        $diff = $d1->diff($d2);
        return ($diff->y * 12) + $diff->m;
    } catch (Exception $e) {
        return 0;
    }
}

/**
 * Format string umur (contoh: 2 tahun 3 bulan / 8 bulan)
 */
function format_umur(string $tanggal_lahir, string $tanggal_periksa): string {
    try {
        $d1 = new DateTime($tanggal_lahir);
        $d2 = new DateTime($tanggal_periksa);
        if ($d2 < $d1) return "0 bulan";
        $diff = $d1->diff($d2);
        if ($diff->y > 0) {
            return "{$diff->y} thn {$diff->m} bln";
        }
        return "{$diff->m} bulan";
    } catch (Exception $e) {
        return "0 bulan";
    }
}

/**
 * Koreksi cara ukur panjang/tinggi badan berdasarkan Permenkes 2/2020:
 * - Usia 0-24 bulan harusnya telentang (PB). Jika berdiri (TB), koreksi +0.7 cm.
 * - Usia >24 bulan harusnya berdiri (TB). Jika telentang (PB), koreksi -0.7 cm.
 */
function koreksi_tinggi_badan(float $tinggi_cm, int $umur_bulan, string $jenis_pengukuran): float {
    if ($umur_bulan < 24 && $jenis_pengukuran === 'TB') {
        return $tinggi_cm + 0.7;
    }
    if ($umur_bulan >= 24 && $jenis_pengukuran === 'PB') {
        return max(0.0, $tinggi_cm - 0.7);
    }
    return $tinggi_cm;
}

/**
 * Hitung Z-Score TB/U (Tinggi/Panjang Badan menurut Umur)
 * Indikator Utama Stunting
 */
function hitung_zscore_tbu(int $umur_bulan, float $tinggi_cm, string $jk, string $jenis_pengukuran = 'TB'): array {
    $umur = max(0, min(60, $umur_bulan));
    $tables = get_who_tables();
    $tableKey = ($jk === 'L') ? 'lhfa_boys' : 'lhfa_girls';

    if (empty($tables[$tableKey][$umur])) {
        return [
            'zscore' => 0.0,
            'status' => 'Tidak Diketahui',
            'badge' => 'badge-secondary',
            'deskripsi' => 'Data standar tidak tersedia untuk usia ini.',
            'rekomendasi' => 'Konsultasikan dengan dokter spesialis anak.'
        ];
    }

    $ref = $tables[$tableKey][$umur];
    $tinggi_terkoreksi = koreksi_tinggi_badan($tinggi_cm, $umur, $jenis_pengukuran);
    $median = (float)$ref['M'];

    if ($tinggi_terkoreksi >= $median) {
        $sd_diff = (float)$ref['SD1'] - $median;
    } else {
        $sd_diff = $median - (float)$ref['SD1neg'];
    }

    $zscore = ($sd_diff > 0) ? ($tinggi_terkoreksi - $median) / $sd_diff : 0;
    $zscore = round($zscore, 2);

    if ($zscore < -3.0) {
        $status = 'Sangat Pendek';
        $badge = 'badge-danger';
        $deskripsi = 'Severely Stunted (Sangat Pendek)';
        $rekomendasi = 'Perlu intervensi intensif dari puskesmas / nakes (PMT pemulihan, evaluasi gizi & infeksi kronis).';
    } elseif ($zscore < -2.0) {
        $status = 'Pendek';
        $badge = 'badge-warning';
        $deskripsi = 'Stunted (Pendek)';
        $rekomendasi = 'Tingkatkan asupan protein hewani (telur, ikan, daging), perbaiki sanitasi, pantau ketat tiap bulan.';
    } elseif ($zscore <= 3.0) {
        $status = 'Normal';
        $badge = 'badge-success';
        $deskripsi = 'Pertumbuhan Normal';
        $rekomendasi = 'Pertahankan pola makan bergizi seimbang, ASI/MP-ASI berkualitas, dan imunisasi rutin.';
    } else {
        $status = 'Tinggi';
        $badge = 'badge-info';
        $deskripsi = 'Tinggi Badan di atas Rata-rata';
        $rekomendasi = 'Pertumbuhan sangat baik, pertahankan asupan gizi seimbang sesuai usianya.';
    }

    return [
        'zscore' => $zscore,
        'status' => $status,
        'badge' => $badge,
        'deskripsi' => $deskripsi,
        'rekomendasi' => $rekomendasi,
        'median' => $median,
        'tinggi_koreksi' => $tinggi_terkoreksi
    ];
}

/**
 * Hitung Z-Score BB/U (Berat Badan menurut Umur)
 * Indikator Berat Badan / Underweight
 */
function hitung_zscore_bbu(int $umur_bulan, float $berat_kg, string $jk): array {
    $umur = max(0, min(60, $umur_bulan));
    $tables = get_who_tables();
    $tableKey = ($jk === 'L') ? 'wfa_boys' : 'wfa_girls';

    if (empty($tables[$tableKey][$umur])) {
        return [
            'zscore' => 0.0,
            'status' => 'Tidak Diketahui',
            'badge' => 'badge-secondary',
            'deskripsi' => 'Data standar tidak tersedia.',
            'rekomendasi' => '-'
        ];
    }

    $ref = $tables[$tableKey][$umur];
    $median = (float)$ref['M'];

    if ($berat_kg >= $median) {
        $sd_diff = (float)$ref['SD1'] - $median;
    } else {
        $sd_diff = $median - (float)$ref['SD1neg'];
    }

    $zscore = ($sd_diff > 0) ? ($berat_kg - $median) / $sd_diff : 0;
    $zscore = round($zscore, 2);

    if ($zscore < -3.0) {
        $status = 'Sangat Kurang';
        $badge = 'badge-danger';
        $deskripsi = 'Severely Underweight (Berat Badan Sangat Kurang)';
        $rekomendasi = 'Risiko gizi buruk. Rujuk segera ke Puskesmas/Klinik untuk tatalaksana gizi.';
    } elseif ($zscore < -2.0) {
        $status = 'Kurang';
        $badge = 'badge-warning';
        $deskripsi = 'Underweight (Berat Badan Kurang)';
        $rekomendasi = 'Tingkatkan frekuensi dan densitas energi makanan, tambahkan lemak baik dan protein.';
    } elseif ($zscore <= 1.0) {
        $status = 'Normal';
        $badge = 'badge-success';
        $deskripsi = 'Berat Badan Normal';
        $rekomendasi = 'Berat badan sesuai tahapan usianya, lanjutkan pola asuh dan pola makan yang baik.';
    } else {
        $status = 'Risiko Lebih';
        $badge = 'badge-warning';
        $deskripsi = 'Risiko Berat Badan Lebih';
        $rekomendasi = 'Perhatikan porsi camilan manis/lemak tinggi, imbangi dengan aktivitas bermain yang aktif.';
    }

    return [
        'zscore' => $zscore,
        'status' => $status,
        'badge' => $badge,
        'deskripsi' => $deskripsi,
        'rekomendasi' => $rekomendasi,
        'median' => $median
    ];
}

/**
 * Ambil data referensi standar WHO (batas minimum, median, batas maksimum normal)
 * berdasarkan usia bulan dan jenis kelamin.
 */
function get_referensi_antropometri(int $umur_bulan, string $jk): array {
    $umur = max(0, min(60, $umur_bulan));
    $tables = get_who_tables();
    $tbuKey = ($jk === 'L') ? 'lhfa_boys' : 'lhfa_girls';
    $bbuKey = ($jk === 'L') ? 'wfa_boys' : 'wfa_girls';

    $tbuRef = $tables[$tbuKey][$umur] ?? null;
    $bbuRef = $tables[$bbuKey][$umur] ?? null;

    return [
        'tbu' => $tbuRef ? [
            'min_normal' => round((float)$tbuRef['SD2neg'], 1),
            'max_normal' => round((float)$tbuRef['SD3'], 1),
            'median' => round((float)$tbuRef['M'], 1),
            'sd3neg' => round((float)$tbuRef['SD3neg'], 1),
        ] : null,
        'bbu' => $bbuRef ? [
            'min_normal' => round((float)$bbuRef['SD2neg'], 1),
            'max_normal' => round((float)$bbuRef['SD1'], 1),
            'median' => round((float)$bbuRef['M'], 1),
            'sd3neg' => round((float)$bbuRef['SD3neg'], 1),
        ] : null,
    ];
}

/**
 * Petakan nilai Z-Score ke posisi persentase (0-100%) sesuai segmen warna bar TB/U.
 * Segmen CSS: severe 0-25%, stunted 25-45%, normal 45-90%, tall 90-100%.
 */
function hitung_posisi_meter_tbu(float $zscore): float {
    if ($zscore < -3.0) {
        $clamped = max(-4.5, $zscore);
        $pos = 4.0 + (($clamped + 4.5) / 1.5) * 20.0;
    } elseif ($zscore < -2.0) {
        $pos = 25.0 + (($zscore + 3.0) / 1.0) * 20.0;
    } elseif ($zscore <= 3.0) {
        $pos = 45.0 + (($zscore + 2.0) / 5.0) * 45.0;
    } else {
        $clamped = min(4.5, $zscore);
        $pos = 90.0 + (($clamped - 3.0) / 1.5) * 6.0;
    }
    return round(max(4.0, min(96.0, $pos)), 1);
}

/**
 * Petakan nilai Z-Score ke posisi persentase (0-100%) sesuai segmen warna bar BB/U.
 * Segmen CSS: sangat kurang 0-20%, kurang 20-40%, normal 40-85%, risiko lebih 85-100%.
 */
function hitung_posisi_meter_bbu(float $zscore): float {
    if ($zscore < -3.0) {
        $clamped = max(-4.5, $zscore);
        $pos = 4.0 + (($clamped + 4.5) / 1.5) * 15.0;
    } elseif ($zscore < -2.0) {
        $pos = 20.0 + (($zscore + 3.0) / 1.0) * 20.0;
    } elseif ($zscore <= 1.0) {
        $pos = 40.0 + (($zscore + 2.0) / 3.0) * 45.0;
    } else {
        $clamped = min(3.0, $zscore);
        $pos = 85.0 + (($clamped - 1.0) / 2.0) * 11.0;
    }
    return round(max(4.0, min(96.0, $pos)), 1);
}

/**
 * Buat penjelasan bahasa awam untuk hasil Tinggi Badan menurut Umur (TB/U).
 */
function format_penjelasan_tbu(float $zscore, float $tinggi_cm, int $umur_bulan, string $jk, string $jenis_pengukuran = 'TB'): array {
    $refAll = get_referensi_antropometri($umur_bulan, $jk);
    $ref = $refAll['tbu'];
    $tinggi_koreksi = koreksi_tinggi_badan($tinggi_cm, $umur_bulan, $jenis_pengukuran);

    if ($zscore < -3.0) {
        $label_awam = 'Sangat Pendek (Stunting Berat)';
        $zona = 'Zona Merah — Butuh Penanganan Segera';
    } elseif ($zscore < -2.0) {
        $label_awam = 'Pendek (Risiko Stunting)';
        $zona = 'Zona Kuning — Perlu Perhatian';
    } elseif ($zscore <= 3.0) {
        $label_awam = 'Normal (Tinggi Sesuai Usia)';
        $zona = 'Zona Aman';
    } else {
        $label_awam = 'Tinggi (Di Atas Rata-rata)';
        $zona = 'Zona Baik';
    }

    $rentang_normal = $ref ? number_format($ref['min_normal'], 1) . ' – ' . number_format($ref['max_normal'], 1) . ' cm' : '—';
    $median_str = $ref ? number_format($ref['median'], 1) . ' cm' : '—';

    if ($ref) {
        if ($zscore < -2.0) {
            $selisih = max(0.1, round($ref['min_normal'] - $tinggi_koreksi, 1));
            $selisih_badge = "-" . number_format($selisih, 1) . " cm";
            $ringkasan_angka = "Kurang <strong>" . number_format($selisih, 1) . " cm</strong> dari batas minimal normal usia ini (" . number_format($ref['min_normal'], 1) . " cm).";
        } elseif ($zscore <= 3.0) {
            $selisih_badge = "Sesuai";
            $ringkasan_angka = "Sudah masuk rentang normal usia ini (<strong>{$rentang_normal}</strong>, rata-rata {$median_str}).";
        } else {
            $selisih_badge = "Di atas rata-rata";
            $ringkasan_angka = "Lebih tinggi dari rata-rata anak seusianya (rata-rata {$median_str}).";
        }
    } else {
        $selisih_badge = "—";
        $ringkasan_angka = "Data pembanding usia ini belum tersedia.";
    }

    if ($zscore < -2.0) {
        $arti_skor = "Skor Z <strong>{$zscore}</strong> ({$zona}). Angka <strong>0</strong> adalah rata-rata anak sehat; kondisi aman jika di antara <strong>-2.0 s/d +3.0</strong>. Semakin minus, tinggi anak semakin tertinggal.";
    } else {
        $arti_skor = "Skor Z <strong>{$zscore}</strong> ({$zona}). Angka <strong>0</strong> berarti tepat rata-rata anak sehat; kondisi dinyatakan aman jika berada di antara <strong>-2.0 s/d +3.0</strong>.";
    }

    return [
        'label_awam' => $label_awam,
        'zona' => $zona,
        'selisih_badge' => $selisih_badge,
        'ringkasan_angka' => $ringkasan_angka,
        'arti_skor' => $arti_skor,
        'rentang_normal' => $rentang_normal,
        'median_str' => $median_str,
        'posisi_persen' => hitung_posisi_meter_tbu($zscore),
    ];
}

/**
 * Buat penjelasan bahasa awam untuk hasil Berat Badan menurut Umur (BB/U).
 */
function format_penjelasan_bbu(float $zscore, float $berat_kg, int $umur_bulan, string $jk): array {
    $refAll = get_referensi_antropometri($umur_bulan, $jk);
    $ref = $refAll['bbu'];

    if ($zscore < -3.0) {
        $label_awam = 'Berat Badan Sangat Kurang';
        $zona = 'Zona Merah — Risiko Gizi Buruk';
    } elseif ($zscore < -2.0) {
        $label_awam = 'Berat Badan Kurang';
        $zona = 'Zona Kuning — Perlu Tambah Asupan';
    } elseif ($zscore <= 1.0) {
        $label_awam = 'Berat Badan Normal';
        $zona = 'Zona Aman';
    } else {
        $label_awam = 'Risiko Berat Badan Lebih';
        $zona = 'Zona Kuning — Jaga Pola Makan';
    }

    $rentang_normal = $ref ? number_format($ref['min_normal'], 1) . ' – ' . number_format($ref['max_normal'], 1) . ' kg' : '—';
    $median_str = $ref ? number_format($ref['median'], 1) . ' kg' : '—';

    if ($ref) {
        if ($zscore < -2.0) {
            $selisih = max(0.1, round($ref['min_normal'] - $berat_kg, 1));
            $selisih_badge = "-" . number_format($selisih, 1) . " kg";
            $ringkasan_angka = "Kurang <strong>" . number_format($selisih, 1) . " kg</strong> dari batas minimal normal usia ini (" . number_format($ref['min_normal'], 1) . " kg).";
        } elseif ($zscore <= 1.0) {
            $selisih_badge = "Ideal";
            $ringkasan_angka = "Sudah masuk rentang ideal usia ini (<strong>{$rentang_normal}</strong>, rata-rata {$median_str}).";
        } else {
            $selisih = max(0.1, round($berat_kg - $ref['max_normal'], 1));
            $selisih_badge = "+" . number_format($selisih, 1) . " kg";
            $ringkasan_angka = "Lebih <strong>" . number_format($selisih, 1) . " kg</strong> di atas batas ideal atas (" . number_format($ref['max_normal'], 1) . " kg).";
        }
    } else {
        $selisih_badge = "—";
        $ringkasan_angka = "Data pembanding usia ini belum tersedia.";
    }

    if ($zscore < -2.0 || $zscore > 1.0) {
        $arti_skor = "Skor Z <strong>{$zscore}</strong> ({$zona}). Angka <strong>0</strong> adalah rata-rata anak sehat; berat badan ideal berada di antara <strong>-2.0 s/d +1.0</strong>.";
    } else {
        $arti_skor = "Skor Z <strong>{$zscore}</strong> ({$zona}). Angka <strong>0</strong> berarti tepat rata-rata anak sehat; berat badan ideal jika di antara <strong>-2.0 s/d +1.0</strong>.";
    }

    return [
        'label_awam' => $label_awam,
        'zona' => $zona,
        'selisih_badge' => $selisih_badge,
        'ringkasan_angka' => $ringkasan_angka,
        'arti_skor' => $arti_skor,
        'rentang_normal' => $rentang_normal,
        'median_str' => $median_str,
        'posisi_persen' => hitung_posisi_meter_bbu($zscore),
    ];
}
