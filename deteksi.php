<?php
require_once __DIR__ . "/includes/auth.php";
require_login();
require_once __DIR__ . "/includes/antropometri.php";

$page_title = "Kalkulator Deteksi Stunting";
$user = current_user();

$hasil = null;
$error = "";

$jk = $_POST['jk'] ?? 'L';
$mode_umur = $_POST['mode_umur'] ?? 'tgl';
$tgl_lahir = $_POST['tgl_lahir'] ?? '';
$tgl_ukur = $_POST['tgl_ukur'] ?? date('Y-m-d');
$umur_manual = (int)($_POST['umur_manual'] ?? 12);
$tinggi_cm = (float)str_replace(',', '.', $_POST['tinggi_cm'] ?? '75');
$berat_kg = (float)str_replace(',', '.', $_POST['berat_kg'] ?? '9.5');
$jenis_ukur = $_POST['jenis_ukur'] ?? 'TB';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    if ($mode_umur === 'tgl') {
        if ($tgl_lahir === '') {
            $error = "Tanggal lahir balita wajib diisi.";
        } else {
            $umur_bulan = hitung_umur_bulan($tgl_lahir, $tgl_ukur);
        }
    } else {
        $umur_bulan = max(0, min(60, $umur_manual));
    }

    if (!$error) {
        if ($tinggi_cm < 35 || $tinggi_cm > 140) {
            $error = "Tinggi badan berada di luar rentang valid balita (35 - 140 cm).";
        } elseif ($berat_kg < 1 || $berat_kg > 40) {
            $error = "Berat badan berada di luar rentang valid balita (1 - 40 kg).";
        } else {
            $res_tbu = hitung_zscore_tbu($umur_bulan, $tinggi_cm, $jk, $jenis_ukur);
            $res_bbu = hitung_zscore_bbu($umur_bulan, $berat_kg, $jk);

            $hasil = [
                'umur_bulan' => $umur_bulan,
                'jk' => $jk,
                'tinggi_cm' => $tinggi_cm,
                'berat_kg' => $berat_kg,
                'tbu' => $res_tbu,
                'bbu' => $res_bbu
            ];
        }
    }
}

include __DIR__ . "/includes/header.php";
include __DIR__ . "/includes/sidebar.php";
?>

<main class="main-content">
    <?php include __DIR__ . "/includes/navbar.php"; ?>

    <div class="toolbar">
        <div>
            <h2>Kalkulator Deteksi Stunting</h2>
            <p class="muted">Hitung cepat nilai Z-Score dan status pertumbuhan balita.</p>
        </div>
    </div>

    <?php if ($error): ?>
        <div class="alert alert-danger" style="margin-bottom:16px;" role="alert">
            <?= ui_icon('alert-circle', '', 16) ?> <?= htmlspecialchars($error) ?>
        </div>
    <?php endif; ?>

    <div class="content-grid" style="align-items:start; margin-top:0;">
        <!-- Form Kalkulator -->
        <div class="form-card" style="margin-top:0;">
            <form method="POST">
                <div class="form-grid">
                    <div class="form-group">
                        <label for="calc_jk">Jenis Kelamin Balita</label>
                        <select name="jk" id="calc_jk" class="form-control" required>
                            <option value="L" <?= $jk === 'L' ? 'selected' : '' ?>>Laki-laki (L)</option>
                            <option value="P" <?= $jk === 'P' ? 'selected' : '' ?>>Perempuan (P)</option>
                        </select>
                    </div>

                    <div class="form-group">
                        <label for="mode_umur">Metode Penentuan Umur</label>
                        <select name="mode_umur" id="mode_umur" class="form-control" onchange="toggleModeUmur(this.value)">
                            <option value="tgl" <?= $mode_umur === 'tgl' ? 'selected' : '' ?>>Hitung dari Tanggal Lahir</option>
                            <option value="manual" <?= $mode_umur === 'manual' ? 'selected' : '' ?>>Input Umur Bulan Langsung</option>
                        </select>
                    </div>

                    <div class="form-group" id="grp_tgl_lahir" style="<?= $mode_umur === 'manual' ? 'display:none;' : '' ?>">
                        <label for="calc_tgl_lahir">Tanggal Lahir</label>
                        <input type="date" name="tgl_lahir" id="calc_tgl_lahir" class="form-control" value="<?= htmlspecialchars($tgl_lahir) ?>" max="<?= date('Y-m-d') ?>">
                    </div>

                    <div class="form-group" id="grp_tgl_ukur" style="<?= $mode_umur === 'manual' ? 'display:none;' : '' ?>">
                        <label for="calc_tgl_ukur">Tanggal Pengukuran</label>
                        <input type="date" name="tgl_ukur" id="calc_tgl_ukur" class="form-control" value="<?= htmlspecialchars($tgl_ukur) ?>" max="<?= date('Y-m-d') ?>">
                    </div>

                    <div class="form-group span-2" id="grp_umur_manual" style="<?= $mode_umur === 'tgl' ? 'display:none;' : '' ?>">
                        <label for="calc_umur_manual">Usia Balita (Bulan: 0 - 60)</label>
                        <input type="number" name="umur_manual" id="calc_umur_manual" min="0" max="60" class="form-control" value="<?= $umur_manual ?>">
                    </div>

                    <div class="form-group">
                        <label for="calc_tinggi">Panjang / Tinggi Badan</label>
                        <div class="input-group">
                            <input type="number" step="0.1" name="tinggi_cm" id="calc_tinggi" class="form-control" placeholder="Contoh: 75.5" required value="<?= $tinggi_cm ?>">
                            <span class="input-suffix">cm</span>
                        </div>
                    </div>

                    <div class="form-group">
                        <label for="calc_berat">Berat Badan</label>
                        <div class="input-group">
                            <input type="number" step="0.05" name="berat_kg" id="calc_berat" class="form-control" placeholder="Contoh: 9.20" required value="<?= $berat_kg ?>">
                            <span class="input-suffix">kg</span>
                        </div>
                    </div>

                    <div class="form-group span-2">
                        <label for="calc_posisi">Posisi Cara Pengukuran</label>
                        <select name="jenis_ukur" id="calc_posisi" class="form-control">
                            <option value="PB" <?= $jenis_ukur === 'PB' ? 'selected' : '' ?>>PB - Telentang (Panjang Badan, untuk balita &lt; 24 bulan)</option>
                            <option value="TB" <?= $jenis_ukur === 'TB' ? 'selected' : '' ?>>TB - Berdiri (Tinggi Badan, untuk balita &ge; 24 bulan)</option>
                        </select>
                    </div>
                </div>

                <div style="margin-top:20px;">
                    <button type="submit" class="btn btn-primary" style="width:100%; padding:10px;">
                        <?= ui_icon('calculator', '', 14) ?> Hitung Nilai Z-Score &amp; Status
                    </button>
                </div>
            </form>
        </div>

        <!-- Kolom Hasil / Panduan Ambang Batas -->
        <div>
            <?php if ($hasil): 
                $tbu = $hasil['tbu'];
                $bbu = $hasil['bbu'];
                $info_tbu = format_penjelasan_tbu($tbu['zscore'], $hasil['tinggi_cm'], $hasil['umur_bulan'], $hasil['jk'], $jenis_ukur);
                $info_bbu = format_penjelasan_bbu($bbu['zscore'], $hasil['berat_kg'], $hasil['umur_bulan'], $hasil['jk']);

                $badge_tbu = 'badge-secondary';
                $callout_class = 'normal';
                if ($tbu['status'] === 'Sangat Pendek') {
                    $badge_tbu = 'badge-danger';
                    $callout_class = 'danger';
                } elseif ($tbu['status'] === 'Pendek') {
                    $badge_tbu = 'badge-warning';
                    $callout_class = 'warning';
                } elseif ($tbu['status'] === 'Normal') {
                    $badge_tbu = 'badge-success';
                } elseif ($tbu['status'] === 'Tinggi') {
                    $badge_tbu = 'badge-info';
                }

                $badge_bbu = 'badge-secondary';
                if ($bbu['status'] === 'Sangat Kurang') $badge_bbu = 'badge-danger';
                elseif ($bbu['status'] === 'Kurang') $badge_bbu = 'badge-warning';
                elseif ($bbu['status'] === 'Normal') $badge_bbu = 'badge-success';
                elseif ($bbu['status'] === 'Risiko Lebih') $badge_bbu = 'badge-warning';
            ?>
                <article class="panel" style="border-left: 4px solid <?= $tbu['status'] === 'Sangat Pendek' ? 'var(--danger)' : ($tbu['status'] === 'Pendek' ? 'var(--warning)' : 'var(--success)') ?>;">
                    <div class="panel-heading">
                        <div>
                            <h3>Ringkasan Kondisi Pertumbuhan Anak</h3>
                            <p>Balita Usia: <strong><?= $hasil['umur_bulan'] ?> Bulan</strong> (<?= $hasil['jk'] === 'L' ? 'Laki-laki' : 'Perempuan' ?>)</p>
                        </div>
                    </div>

                    <!-- Banner Kesimpulan Cepat -->
                    <div class="status-callout <?= $callout_class ?>" style="margin-bottom:16px;">
                        <div style="display:flex; align-items:center; gap:8px;">
                            <span aria-hidden="true"><?= ui_icon($callout_class === 'normal' ? 'check-circle' : 'alert-circle', '', 18) ?></span>
                            <strong style="font-size:15px;"><?= htmlspecialchars($info_tbu['label_awam']) ?></strong>
                        </div>
                        <p style="margin:6px 0 0; font-size:12px; line-height:1.5;">
                            <?= htmlspecialchars($tbu['rekomendasi']) ?>
                        </p>
                    </div>

                    <div style="display:flex; flex-direction:column; gap:16px;">
                        <!-- Status TB/U (Stunting) -->
                        <div class="zscore-meter-card">
                            <small style="color:var(--muted); font-weight:700; text-transform:uppercase; font-size:10px;">Tinggi Badan Menurut Usia (Cek Stunting)</small>
                            <div style="display:flex; align-items:baseline; justify-content:space-between; gap:8px; margin:8px 0;">
                                <strong style="font-size:17px; color:var(--ink);"><?= htmlspecialchars($tbu['status']) ?></strong>
                                <span class="badge <?= $badge_tbu ?>"><?= htmlspecialchars($info_tbu['selisih_badge']) ?></span>
                            </div>

                            <div class="zscore-meter-wrap">
                                <div class="zscore-meter-pin" style="left: <?= $info_tbu['posisi_persen'] ?>%;">
                                    <span class="zscore-meter-pin-label"><?= number_format($hasil['tinggi_cm'], 1) ?> cm</span>
                                    <span class="zscore-meter-pin-dot"></span>
                                </div>
                                <div class="zscore-meter-bar">
                                    <div class="zscore-bar-severe" title="Sangat Pendek (Skor Z < -3.0)"></div>
                                    <div class="zscore-bar-stunted" title="Pendek (Skor Z -3.0 s/d -2.0)"></div>
                                    <div class="zscore-bar-normal" title="Normal (Skor Z -2.0 s/d +3.0)"></div>
                                    <div class="zscore-bar-tall" title="Tinggi (Skor Z > +3.0)"></div>
                                </div>
                                <div class="zscore-scale-legend">
                                    <span>Sangat Pendek</span>
                                    <span>Pendek</span>
                                    <span>Normal</span>
                                    <span>Tinggi</span>
                                </div>
                            </div>

                            <div class="metric-mini-grid">
                                <div class="metric-mini-item">
                                    <small>Tinggi Anak</small>
                                    <strong><?= number_format($hasil['tinggi_cm'], 1) ?> cm</strong>
                                </div>
                                <div class="metric-mini-item">
                                    <small>Normal Usia Ini</small>
                                    <strong><?= $info_tbu['rentang_normal'] ?></strong>
                                </div>
                                <div class="metric-mini-item">
                                    <small>Skor Z <span class="info-tip" title="0 = rata-rata sehat, aman jika di antara -2.0 s/d +3.0">?</span></small>
                                    <strong><?= $tbu['zscore'] ?></strong>
                                </div>
                            </div>
                        </div>

                        <!-- Status BB/U -->
                        <div class="zscore-meter-card">
                            <small style="color:var(--muted); font-weight:700; text-transform:uppercase; font-size:10px;">Berat Badan Menurut Usia</small>
                            <div style="display:flex; align-items:baseline; justify-content:space-between; gap:8px; margin:8px 0;">
                                <strong style="font-size:17px; color:var(--ink);"><?= htmlspecialchars($bbu['status']) ?></strong>
                                <span class="badge <?= $badge_bbu ?>"><?= htmlspecialchars($info_bbu['selisih_badge']) ?></span>
                            </div>

                            <div class="zscore-meter-wrap">
                                <div class="zscore-meter-pin" style="left: <?= $info_bbu['posisi_persen'] ?>%;">
                                    <span class="zscore-meter-pin-label"><?= number_format($hasil['berat_kg'], 2) ?> kg</span>
                                    <span class="zscore-meter-pin-dot"></span>
                                </div>
                                <div class="zscore-meter-bar">
                                    <div style="width:20%; background:var(--danger);" title="Sangat Kurang (Skor Z < -3.0)"></div>
                                    <div style="width:20%; background:var(--warning);" title="Kurang (Skor Z -3.0 s/d -2.0)"></div>
                                    <div style="width:45%; background:var(--success);" title="Normal (Skor Z -2.0 s/d +1.0)"></div>
                                    <div style="width:15%; background:var(--warning);" title="Risiko Lebih (Skor Z > +1.0)"></div>
                                </div>
                                <div class="zscore-scale-legend">
                                    <span>Sangat Kurang</span>
                                    <span>Kurang</span>
                                    <span>Normal</span>
                                    <span>Berlebih</span>
                                </div>
                            </div>

                            <div class="metric-mini-grid">
                                <div class="metric-mini-item">
                                    <small>Berat Anak</small>
                                    <strong><?= number_format($hasil['berat_kg'], 2) ?> kg</strong>
                                </div>
                                <div class="metric-mini-item">
                                    <small>Normal Usia Ini</small>
                                    <strong><?= $info_bbu['rentang_normal'] ?></strong>
                                </div>
                                <div class="metric-mini-item">
                                    <small>Skor Z <span class="info-tip" title="0 = rata-rata sehat, ideal jika di antara -2.0 s/d +1.0">?</span></small>
                                    <strong><?= $bbu['zscore'] ?></strong>
                                </div>
                            </div>
                        </div>
                    </div>

                    <div class="panel-footnote">
                        <span class="info-tip">?</span>
                        <span><strong>Skor Z:</strong> angka 0 = rata-rata anak sehat; aman jika &ge; -2.0.</span>
                    </div>
                </article>
            <?php else: ?>
                <!-- Panduan Kategori Klasifikasi WHO -->
                <article class="panel">
                    <div class="panel-heading">
                        <div>
                            <h3>Cara Membaca Hasil Skor Pertumbuhan</h3>
                            <p>Skor Z membandingkan ukuran anak dengan rata-rata anak sehat seusianya (<strong>0 = tepat rata-rata</strong>).</p>
                        </div>
                    </div>

                    <div style="display:flex; flex-direction:column; gap:8px;">
                        <div style="display:flex; justify-content:space-between; align-items:center; gap:10px; padding:8px 10px; border-radius:var(--radius-control); background:var(--danger-bg); border:1px solid var(--danger-border);">
                            <div>
                                <span style="font-size:12px; font-weight:700; color:var(--danger); display:block;">Sangat Pendek (Stunting Berat)</span>
                                <small style="font-size:11px; color:var(--ink-secondary);">Jauh di bawah rata-rata, butuh penanganan Puskesmas</small>
                            </div>
                            <code style="font-size:11px; color:var(--danger); white-space:nowrap;">Skor &lt; -3.0</code>
                        </div>

                        <div style="display:flex; justify-content:space-between; align-items:center; gap:10px; padding:8px 10px; border-radius:var(--radius-control); background:var(--warning-bg); border:1px solid var(--warning-border);">
                            <div>
                                <span style="font-size:12px; font-weight:700; color:var(--warning); display:block;">Pendek (Risiko Stunting)</span>
                                <small style="font-size:11px; color:var(--ink-secondary);">Di bawah batas aman, perlu tambah protein hewani</small>
                            </div>
                            <code style="font-size:11px; color:var(--warning); white-space:nowrap;">-3.0 s/d -2.0</code>
                        </div>

                        <div style="display:flex; justify-content:space-between; align-items:center; gap:10px; padding:8px 10px; border-radius:var(--radius-control); background:var(--success-bg); border:1px solid var(--success-border);">
                            <div>
                                <span style="font-size:12px; font-weight:700; color:var(--success); display:block;">Normal (Pertumbuhan Sehat)</span>
                                <small style="font-size:11px; color:var(--ink-secondary);">Tinggi badan sesuai standar anak sehat seusianya</small>
                            </div>
                            <code style="font-size:11px; color:var(--success); white-space:nowrap;">-2.0 s/d +3.0</code>
                        </div>

                        <div style="display:flex; justify-content:space-between; align-items:center; gap:10px; padding:8px 10px; border-radius:var(--radius-control); background:var(--info-bg); border:1px solid var(--info-border);">
                            <div>
                                <span style="font-size:12px; font-weight:700; color:var(--info); display:block;">Tinggi (Di Atas Rata-rata)</span>
                                <small style="font-size:11px; color:var(--ink-secondary);">Pertumbuhan tinggi sangat baik melebihi rata-rata</small>
                            </div>
                            <code style="font-size:11px; color:var(--info); white-space:nowrap;">Skor &gt; +3.0</code>
                        </div>
                    </div>

                    <div style="border-top:1px solid var(--line-light); padding-top:12px; margin-top:16px; font-size:11px; color:var(--muted); line-height:1.5;">
                        Setelah menghitung, sistem juga akan menampilkan <strong>rentang tinggi (cm) &amp; berat (kg) normal</strong> agar Anda langsung tahu angka targetnya tanpa perlu menghafal skor.
                    </div>
                </article>
            <?php endif; ?>
        </div>
    </div>

<script>
function toggleModeUmur(val) {
    document.getElementById('grp_tgl_lahir').style.display = val === 'tgl' ? 'flex' : 'none';
    document.getElementById('grp_tgl_ukur').style.display = val === 'tgl' ? 'flex' : 'none';
    document.getElementById('grp_umur_manual').style.display = val === 'manual' ? 'flex' : 'none';
}
</script>

<?php include __DIR__ . "/includes/footer.php"; ?>
