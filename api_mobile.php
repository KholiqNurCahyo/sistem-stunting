<?php
/**
 * REST JSON API Endpoint untuk Aplikasi Mobile Flutter (SiTumbuh)
 * Terhubung ke TiDB Cloud yang sama dengan web melalui Vercel PHP.
 */

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Auth-Token');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function json_response(array $payload, int $status = 200): void {
    http_response_code($status);
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT);
    exit;
}

set_exception_handler(function (Throwable $e): void {
    json_response([
        'ok' => false,
        'message' => 'Terjadi kesalahan server: ' . $e->getMessage(),
    ], 500);
});

require_once __DIR__ . '/includes/antropometri.php';

function get_mobile_db(): mysqli {
    static $loaded = false;
    global $conn, $host, $password, $database;
    if (!$loaded) {
        require_once __DIR__ . '/config/database.php';
        $loaded = true;
    }
    return $conn;
}

function read_json_input(): array {
    $raw = file_get_contents('php://input');
    $decoded = [];
    if (is_string($raw) && trim($raw) !== '') {
        $parsed = json_decode($raw, true);
        if (is_array($parsed)) {
            $decoded = $parsed;
        }
    }
    return array_merge($_POST, $decoded);
}

function base64url_encode(string $data): string {
    return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
}

function base64url_decode(string $data): string|false {
    $pad = strlen($data) % 4;
    if ($pad > 0) {
        $data .= str_repeat('=', 4 - $pad);
    }
    return base64_decode(strtr($data, '-_', '+/'), true);
}

function get_mobile_secret(): string {
    $envSecret = getenv('APP_SECRET');
    if (is_string($envSecret) && $envSecret !== '') {
        return $envSecret;
    }
    $dbHost = (string)(getenv('DB_HOST') ?: 'localhost');
    $dbName = (string)(getenv('DB_NAME') ?: (getenv('DB_DATABASE') ?: 'db_stunting'));
    $dbPass = (string)(getenv('DB_PASS') !== false ? getenv('DB_PASS') : (getenv('DB_PASSWORD') ?: ''));
    return hash('sha256', $dbHost . '|' . $dbName . '|' . $dbPass . '|situmbuh-mobile-api-v1');
}

function create_mobile_token(array $user): array {
    $exp = time() + (60 * 86400); // Berlaku 60 hari (2 bulan)
    $payload = [
        'uid' => (int)$user['id'],
        'username' => (string)$user['username'],
        'role' => (string)$user['role'],
        'exp' => $exp,
    ];
    $encoded = base64url_encode(json_encode($payload));
    $sig = hash_hmac('sha256', $encoded, get_mobile_secret());
    return [
        'token' => $encoded . '.' . $sig,
        'expires_at' => $exp,
    ];
}

function extract_bearer_token(): ?string {
    $auth = $_SERVER['HTTP_AUTHORIZATION'] ?? ($_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');
    if ($auth === '' && function_exists('getallheaders')) {
        $headers = getallheaders();
        foreach ($headers as $k => $v) {
            if (strtolower((string)$k) === 'authorization') {
                $auth = (string)$v;
                break;
            }
            if (strtolower((string)$k) === 'x-auth-token' && $auth === '') {
                return trim((string)$v);
            }
        }
    }
    if (stripos($auth, 'Bearer ') === 0) {
        return trim(substr($auth, 7));
    }
    $xToken = $_SERVER['HTTP_X_AUTH_TOKEN'] ?? '';
    return $xToken !== '' ? trim($xToken) : null;
}

function require_mobile_petugas(mysqli $conn): array {
    $token = extract_bearer_token();
    if (!$token || !str_contains($token, '.')) {
        json_response(['ok' => false, 'message' => 'Sesi petugas belum login atau token tidak ditemukan.'], 401);
    }

    [$encoded, $sig] = explode('.', $token, 2);
    $expectedSig = hash_hmac('sha256', $encoded, get_mobile_secret());
    if (!hash_equals($expectedSig, $sig)) {
        json_response(['ok' => false, 'message' => 'Token login tidak valid. Silakan login ulang.'], 401);
    }

    $decodedRaw = base64url_decode($encoded);
    $payload = $decodedRaw ? json_decode($decodedRaw, true) : null;
    if (!is_array($payload) || empty($payload['uid']) || ($payload['exp'] ?? 0) < time()) {
        json_response(['ok' => false, 'message' => 'Sesi login telah berakhir. Silakan masuk kembali.'], 401);
    }

    $uid = (int)$payload['uid'];
    $stmt = $conn->prepare("SELECT id, nama, username, role FROM users WHERE id = ? LIMIT 1");
    $stmt->bind_param("i", $uid);
    $stmt->execute();
    $user = $stmt->get_result()->fetch_assoc();

    if (!$user || !in_array($user['role'], ['admin', 'petugas'], true)) {
        json_response(['ok' => false, 'message' => 'Akses ditolak. Akun tidak memiliki izin petugas/admin.'], 403);
    }

    return $user;
}

function require_mobile_admin(mysqli $conn): array {
    $user = require_mobile_petugas($conn);
    if ($user['role'] !== 'admin') {
        json_response(['ok' => false, 'message' => 'Akses ditolak. Fitur ini khusus Administrator.'], 403);
    }
    return $user;
}

function parse_anak_input(string $today): array {
    $input = read_json_input();
    $nama = trim((string)($input['nama'] ?? ''));
    $nik = trim((string)($input['nik'] ?? ''));
    $tanggalLahir = trim((string)($input['tanggal_lahir'] ?? ''));
    $jk = trim((string)($input['jenis_kelamin'] ?? ''));
    $namaIbu = trim((string)($input['nama_ibu'] ?? ''));
    $namaAyah = trim((string)($input['nama_ayah'] ?? ''));
    $alamat = trim((string)($input['alamat'] ?? ''));
    $noHp = trim((string)($input['no_hp'] ?? ''));

    if ($nama === '' || $tanggalLahir === '' || !in_array($jk, ['L', 'P'], true)) {
        json_response(['ok' => false, 'message' => 'Nama, tanggal lahir, dan jenis kelamin (L/P) wajib diisi.'], 400);
    }
    if ($tanggalLahir > $today) {
        json_response(['ok' => false, 'message' => 'Tanggal lahir tidak boleh melebihi hari ini.'], 400);
    }

    return [
        'id' => (int)($input['id'] ?? 0),
        'nama' => $nama,
        'nik' => $nik !== '' ? $nik : null,
        'tanggal_lahir' => $tanggalLahir,
        'jenis_kelamin' => $jk,
        'nama_ibu' => $namaIbu !== '' ? $namaIbu : null,
        'nama_ayah' => $namaAyah !== '' ? $namaAyah : null,
        'alamat' => $alamat !== '' ? $alamat : null,
        'no_hp' => $noHp !== '' ? $noHp : null,
    ];
}

function parse_and_compute_pemeriksaan(mysqli $conn, string $today, int $anakIdOverride = 0): array {
    $input = read_json_input();
    $anakId = $anakIdOverride > 0 ? $anakIdOverride : (int)($input['anak_id'] ?? 0);
    $tanggalPeriksa = trim((string)($input['tanggal_periksa'] ?? $today));
    $tinggiCm = (float)str_replace(',', '.', (string)($input['tinggi_cm'] ?? 0));
    $beratKg = (float)str_replace(',', '.', (string)($input['berat_kg'] ?? 0));
    $jenisPengukuran = (($input['jenis_pengukuran'] ?? 'TB') === 'PB') ? 'PB' : 'TB';
    $catatan = trim((string)($input['catatan'] ?? ''));

    if ($anakId <= 0) {
        json_response(['ok' => false, 'message' => 'Balita harus dipilih.'], 400);
    }
    if ($tanggalPeriksa === '' || $tanggalPeriksa > $today) {
        json_response(['ok' => false, 'message' => 'Tanggal pemeriksaan tidak valid atau melebihi hari ini.'], 400);
    }
    if ($tinggiCm < 35 || $tinggiCm > 140) {
        json_response(['ok' => false, 'message' => 'Tinggi/panjang badan harus antara 35 - 140 cm.'], 400);
    }
    if ($beratKg < 1 || $beratKg > 40) {
        json_response(['ok' => false, 'message' => 'Berat badan harus antara 1 - 40 kg.'], 400);
    }

    $stmtA = $conn->prepare("SELECT id, nama, tanggal_lahir, jenis_kelamin FROM anak WHERE id = ? LIMIT 1");
    $stmtA->bind_param("i", $anakId);
    $stmtA->execute();
    $anak = $stmtA->get_result()->fetch_assoc();

    if (!$anak) {
        json_response(['ok' => false, 'message' => 'Data balita tidak ditemukan.'], 404);
    }

    $umurBulan = hitung_umur_bulan($anak['tanggal_lahir'], $tanggalPeriksa);
    $resTbu = hitung_zscore_tbu($umurBulan, $tinggiCm, $anak['jenis_kelamin'], $jenisPengukuran);
    $resBbu = hitung_zscore_bbu($umurBulan, $beratKg, $anak['jenis_kelamin']);

    return [
        'id' => (int)($input['id'] ?? 0),
        'anak' => $anak,
        'anak_id' => $anakId,
        'tanggal_periksa' => $tanggalPeriksa,
        'berat_kg' => $beratKg,
        'tinggi_cm' => $tinggiCm,
        'jenis_pengukuran' => $jenisPengukuran,
        'umur_bulan' => $umurBulan,
        'zscore_tbu' => (float)$resTbu['zscore'],
        'status_tbu' => (string)$resTbu['status'],
        'zscore_bbu' => (float)$resBbu['zscore'],
        'status_bbu' => (string)$resBbu['status'],
        'catatan' => $catatan !== '' ? $catatan : null,
    ];
}

function build_pemeriksaan_detail(array $row, string $jk): array {
    $umur = (int)$row['umur_bulan'];
    $tinggi = (float)$row['tinggi_cm'];
    $berat = (float)$row['berat_kg'];
    $jenis = $row['jenis_pengukuran'] === 'PB' ? 'PB' : 'TB';
    $zTbu = (float)($row['zscore_tbu'] ?? 0);
    $zBbu = (float)($row['zscore_bbu'] ?? 0);

    $penjelasanTbu = format_penjelasan_tbu($zTbu, $tinggi, $umur, $jk, $jenis);
    $penjelasanBbu = format_penjelasan_bbu($zBbu, $berat, $umur, $jk);
    $ref = get_referensi_antropometri($umur, $jk);

    return [
        'id' => (int)$row['id'],
        'anak_id' => (int)$row['anak_id'],
        'tanggal_periksa' => $row['tanggal_periksa'],
        'umur_bulan' => $umur,
        'berat_kg' => round($berat, 2),
        'tinggi_cm' => round($tinggi, 1),
        'jenis_pengukuran' => $jenis,
        'zscore_tbu' => round($zTbu, 2),
        'status_tbu' => $row['status_tbu'],
        'zscore_bbu' => round($zBbu, 2),
        'status_bbu' => $row['status_bbu'],
        'catatan' => $row['catatan'] ?? null,
        'nama_petugas' => $row['nama_petugas'] ?? 'Petugas Posyandu',
        'penjelasan_tbu' => $penjelasanTbu,
        'penjelasan_bbu' => $penjelasanBbu,
        'referensi' => $ref,
    ];
}

$action = trim((string)($_GET['action'] ?? ($_POST['action'] ?? 'info')));
$today = date('Y-m-d');

if ($action !== 'hitung') {
    $conn = get_mobile_db();
}

switch ($action) {
    case 'info':
    case 'health':
        $resAnak = $conn->query("SELECT COUNT(*) AS total FROM anak");
        $resPeriksa = $conn->query("SELECT COUNT(*) AS total FROM pemeriksaan");
        $totalAnak = $resAnak ? (int)$resAnak->fetch_assoc()['total'] : 0;
        $totalPeriksa = $resPeriksa ? (int)$resPeriksa->fetch_assoc()['total'] : 0;

        json_response([
            'ok' => true,
            'app' => 'SiTumbuh Mobile API',
            'database_connected' => true,
            'server_time' => date('c'),
            'stats' => [
                'total_anak' => $totalAnak,
                'total_pemeriksaan' => $totalPeriksa,
            ],
            'endpoints' => [
                'health' => '?action=info',
                'cari_anak' => '?action=cari_anak&q={nama_atau_nik}',
                'detail_anak' => '?action=detail_anak&id={anak_id}',
                'hitung' => '?action=hitung (POST JSON)',
                'login' => '?action=login (POST JSON)',
                'daftar_anak' => '?action=daftar_anak (Bearer Token)',
                'tambah_anak' => '?action=tambah_anak (POST JSON + Bearer Token)',
                'edit_anak' => '?action=edit_anak (POST JSON + Bearer Token)',
                'hapus_anak' => '?action=hapus_anak (POST JSON + Bearer Token)',
                'daftar_pemeriksaan' => '?action=daftar_pemeriksaan (Bearer Token)',
                'tambah_pemeriksaan' => '?action=tambah_pemeriksaan (POST JSON + Bearer Token)',
                'edit_pemeriksaan' => '?action=edit_pemeriksaan (POST JSON + Bearer Token)',
                'hapus_pemeriksaan' => '?action=hapus_pemeriksaan (POST JSON + Bearer Token)',
                'daftar_users' => '?action=daftar_users (Admin Token)',
                'tambah_user' => '?action=tambah_user (POST JSON + Admin Token)',
                'edit_user' => '?action=edit_user (POST JSON + Admin Token)',
                'hapus_user' => '?action=hapus_user (POST JSON + Admin Token)',
            ],
        ]);
        break;

    case 'cari_anak':
        $q = trim((string)($_GET['q'] ?? ($_GET['cari'] ?? '')));
        $jk = trim((string)($_GET['jk'] ?? ''));
        $usia = trim((string)($_GET['usia'] ?? ''));

        $baseSql = "
            SELECT a.id, a.nama, a.nik, a.tanggal_lahir, a.jenis_kelamin, a.nama_ibu, a.nama_ayah, a.alamat,
                   p.tanggal_periksa, p.tinggi_cm, p.berat_kg, p.umur_bulan, p.status_tbu, p.zscore_tbu, p.status_bbu
            FROM anak a
            LEFT JOIN (
                SELECT p1.*
                FROM pemeriksaan p1
                INNER JOIN (
                    SELECT anak_id, MAX(tanggal_periksa) AS max_tgl, MAX(id) AS max_id
                    FROM pemeriksaan
                    GROUP BY anak_id
                ) p2 ON p1.anak_id = p2.anak_id AND p1.tanggal_periksa = p2.max_tgl AND p1.id = p2.max_id
            ) p ON a.id = p.anak_id
        ";

        $conds = [];
        $params = [];
        $types = '';

        if ($q !== '') {
            $conds[] = "(LOWER(a.nama) LIKE LOWER(?) OR a.nik = ? OR LOWER(a.nama_ibu) LIKE LOWER(?))";
            $likeQ = "%{$q}%";
            $params[] = $likeQ;
            $params[] = $q;
            $params[] = $likeQ;
            $types .= 'sss';
        }

        if ($jk === 'L' || $jk === 'P') {
            $conds[] = "a.jenis_kelamin = ?";
            $params[] = $jk;
            $types .= 's';
        }

        if ($usia === '0-11') {
            $conds[] = "TIMESTAMPDIFF(MONTH, a.tanggal_lahir, ?) BETWEEN 0 AND 11";
            $params[] = $today;
            $types .= 's';
        } elseif ($usia === '12-23') {
            $conds[] = "TIMESTAMPDIFF(MONTH, a.tanggal_lahir, ?) BETWEEN 12 AND 23";
            $params[] = $today;
            $types .= 's';
        } elseif ($usia === '24-60') {
            $conds[] = "TIMESTAMPDIFF(MONTH, a.tanggal_lahir, ?) BETWEEN 24 AND 60";
            $params[] = $today;
            $types .= 's';
        } elseif ($usia === '60+') {
            $conds[] = "TIMESTAMPDIFF(MONTH, a.tanggal_lahir, ?) > 60";
            $params[] = $today;
            $types .= 's';
        }

        $sql = $baseSql;
        if (!empty($conds)) {
            $sql .= " WHERE " . implode(" AND ", $conds);
        }

        if ($q !== '') {
            $sql .= " ORDER BY (CASE WHEN LOWER(a.nama) = LOWER(?) THEN 1 ELSE 2 END), a.nama ASC LIMIT 50";
            $params[] = $q;
            $types .= 's';
        } else {
            $limit = (!empty($conds)) ? 50 : 20;
            $sql .= " ORDER BY a.created_at DESC, a.nama ASC LIMIT {$limit}";
        }

        $stmt = $conn->prepare($sql);
        if (!empty($params)) {
            $stmt->bind_param($types, ...$params);
        }
        $stmt->execute();
        $res = $stmt->get_result();

        $items = [];
        while ($row = $res->fetch_assoc()) {
            $items[] = [
                'id' => (int)$row['id'],
                'nama' => $row['nama'],
                'nik' => $row['nik'],
                'tanggal_lahir' => $row['tanggal_lahir'],
                'usia_sekarang' => format_umur($row['tanggal_lahir'], $today),
                'umur_bulan_sekarang' => hitung_umur_bulan($row['tanggal_lahir'], $today),
                'jenis_kelamin' => $row['jenis_kelamin'],
                'nama_ibu' => $row['nama_ibu'],
                'nama_ayah' => $row['nama_ayah'],
                'alamat' => $row['alamat'],
                'pemeriksaan_terakhir' => $row['tanggal_periksa'] ? [
                    'tanggal_periksa' => $row['tanggal_periksa'],
                    'tinggi_cm' => round((float)$row['tinggi_cm'], 1),
                    'berat_kg' => round((float)$row['berat_kg'], 2),
                    'umur_bulan' => (int)$row['umur_bulan'],
                    'status_tbu' => $row['status_tbu'],
                    'zscore_tbu' => round((float)$row['zscore_tbu'], 2),
                    'status_bbu' => $row['status_bbu'],
                ] : null,
            ];
        }

        json_response([
            'ok' => true,
            'query' => $q,
            'total' => count($items),
            'data' => $items,
        ]);
        break;

    case 'detail_anak':
        $id = (int)($_GET['id'] ?? 0);
        if ($id <= 0) {
            json_response(['ok' => false, 'message' => 'Parameter id anak wajib valid.'], 400);
        }

        $stmt = $conn->prepare("SELECT id, nama, nik, tanggal_lahir, jenis_kelamin, nama_ibu, nama_ayah, alamat, no_hp FROM anak WHERE id = ? LIMIT 1");
        $stmt->bind_param("i", $id);
        $stmt->execute();
        $anak = $stmt->get_result()->fetch_assoc();

        if (!$anak) {
            json_response(['ok' => false, 'message' => 'Data balita tidak ditemukan.'], 404);
        }

        $stmtP = $conn->prepare(
            "SELECT p.*, u.nama AS nama_petugas
             FROM pemeriksaan p
             LEFT JOIN users u ON p.petugas_id = u.id
             WHERE p.anak_id = ?
             ORDER BY p.tanggal_periksa DESC, p.id DESC"
        );
        $stmtP->bind_param("i", $id);
        $stmtP->execute();
        $resP = $stmtP->get_result();

        $riwayat = [];
        while ($row = $resP->fetch_assoc()) {
            $riwayat[] = build_pemeriksaan_detail($row, $anak['jenis_kelamin']);
        }

        $umurSekarang = hitung_umur_bulan($anak['tanggal_lahir'], $today);

        json_response([
            'ok' => true,
            'anak' => [
                'id' => (int)$anak['id'],
                'nama' => $anak['nama'],
                'nik' => $anak['nik'],
                'tanggal_lahir' => $anak['tanggal_lahir'],
                'usia_sekarang' => format_umur($anak['tanggal_lahir'], $today),
                'umur_bulan_sekarang' => $umurSekarang,
                'jenis_kelamin' => $anak['jenis_kelamin'],
                'nama_ibu' => $anak['nama_ibu'],
                'nama_ayah' => $anak['nama_ayah'],
                'alamat' => $anak['alamat'],
                'no_hp' => $anak['no_hp'],
                'referensi_sekarang' => get_referensi_antropometri($umurSekarang, $anak['jenis_kelamin']),
            ],
            'terakhir' => $riwayat[0] ?? null,
            'riwayat' => $riwayat,
        ]);
        break;

    case 'hitung':
        $input = read_json_input();
        $jk = (($input['jk'] ?? 'L') === 'P') ? 'P' : 'L';
        $modeUmur = ($input['mode_umur'] ?? 'manual') === 'tgl' ? 'tgl' : 'manual';
        $tglLahir = trim((string)($input['tgl_lahir'] ?? ''));
        $tglUkur = trim((string)($input['tgl_ukur'] ?? $today));
        $umurManual = (int)($input['umur_bulan'] ?? 12);
        $tinggiCm = (float)str_replace(',', '.', (string)($input['tinggi_cm'] ?? 0));
        $beratKg = (float)str_replace(',', '.', (string)($input['berat_kg'] ?? 0));
        $jenisUkur = (($input['jenis_ukur'] ?? 'TB') === 'PB') ? 'PB' : 'TB';

        if ($modeUmur === 'tgl') {
            if ($tglLahir === '') {
                json_response(['ok' => false, 'message' => 'Tanggal lahir balita wajib diisi.'], 400);
            }
            $umurBulan = hitung_umur_bulan($tglLahir, $tglUkur !== '' ? $tglUkur : $today);
        } else {
            $umurBulan = max(0, min(60, $umurManual));
        }

        if ($tinggiCm < 35 || $tinggiCm > 140) {
            json_response(['ok' => false, 'message' => 'Tinggi/panjang badan harus antara 35 - 140 cm.'], 400);
        }
        if ($beratKg < 1 || $beratKg > 40) {
            json_response(['ok' => false, 'message' => 'Berat badan harus antara 1 - 40 kg.'], 400);
        }

        $resTbu = hitung_zscore_tbu($umurBulan, $tinggiCm, $jk, $jenisUkur);
        $resBbu = hitung_zscore_bbu($umurBulan, $beratKg, $jk);
        $penjelasanTbu = format_penjelasan_tbu((float)$resTbu['zscore'], $tinggiCm, $umurBulan, $jk, $jenisUkur);
        $penjelasanBbu = format_penjelasan_bbu((float)$resBbu['zscore'], $beratKg, $umurBulan, $jk);
        $referensi = get_referensi_antropometri($umurBulan, $jk);

        json_response([
            'ok' => true,
            'input' => [
                'jk' => $jk,
                'umur_bulan' => $umurBulan,
                'tinggi_cm' => round($tinggiCm, 1),
                'berat_kg' => round($beratKg, 2),
                'jenis_ukur' => $jenisUkur,
            ],
            'tbu' => $resTbu,
            'bbu' => $resBbu,
            'penjelasan_tbu' => $penjelasanTbu,
            'penjelasan_bbu' => $penjelasanBbu,
            'referensi' => $referensi,
        ]);
        break;

    case 'login':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST untuk login.'], 405);
        }

        $input = read_json_input();
        $loginUsername = trim((string)($input['username'] ?? ''));
        $loginPassword = (string)($input['password'] ?? '');

        if ($loginUsername === '' || $loginPassword === '') {
            json_response(['ok' => false, 'message' => 'Username dan password wajib diisi.'], 400);
        }

        $stmt = $conn->prepare("SELECT id, nama, username, password, role FROM users WHERE username = ? LIMIT 1");
        $stmt->bind_param("s", $loginUsername);
        $stmt->execute();
        $loginUser = $stmt->get_result()->fetch_assoc();

        if (!$loginUser) {
            json_response(['ok' => false, 'message' => 'Akun petugas tidak ditemukan.'], 401);
        }
        if ($loginUser['role'] === 'orang_tua') {
            json_response(['ok' => false, 'message' => 'Orang tua tidak perlu login. Gunakan menu Cek Anak di halaman utama.'], 403);
        }
        if (!password_verify($loginPassword, $loginUser['password'])) {
            json_response(['ok' => false, 'message' => 'Password yang Anda masukkan salah.'], 401);
        }

        $tokenInfo = create_mobile_token($loginUser);
        json_response([
            'ok' => true,
            'message' => 'Login petugas berhasil.',
            'token' => $tokenInfo['token'],
            'expires_at' => $tokenInfo['expires_at'],
            'user' => [
                'id' => (int)$loginUser['id'],
                'nama' => $loginUser['nama'],
                'username' => $loginUser['username'],
                'role' => $loginUser['role'],
            ],
        ]);
        break;

    case 'daftar_anak':
        $authUser = require_mobile_petugas($conn);
        $q = trim((string)($_GET['q'] ?? ''));

        $statSql = "
            SELECT
                COUNT(DISTINCT a.id) AS total_diperiksa,
                SUM(CASE WHEN p.status_tbu = 'Sangat Pendek' THEN 1 ELSE 0 END) AS jml_sangat_pendek,
                SUM(CASE WHEN p.status_tbu = 'Pendek' THEN 1 ELSE 0 END) AS jml_pendek
            FROM anak a
            INNER JOIN (
                SELECT p1.*
                FROM pemeriksaan p1
                INNER JOIN (
                    SELECT anak_id, MAX(tanggal_periksa) AS max_tgl, MAX(id) AS max_id
                    FROM pemeriksaan
                    GROUP BY anak_id
                ) p2 ON p1.anak_id = p2.anak_id AND p1.tanggal_periksa = p2.max_tgl AND p1.id = p2.max_id
            ) p ON a.id = p.anak_id
        ";
        $statRow = $conn->query($statSql)?->fetch_assoc() ?: [];
        $totalDiperiksa = (int)($statRow['total_diperiksa'] ?? 0);
        $totalStunting = (int)($statRow['jml_sangat_pendek'] ?? 0) + (int)($statRow['jml_pendek'] ?? 0);
        $totalAnakAll = (int)($conn->query("SELECT COUNT(*) AS c FROM anak")?->fetch_assoc()['c'] ?? 0);
        $totalPeriksaAll = (int)($conn->query("SELECT COUNT(*) AS c FROM pemeriksaan")?->fetch_assoc()['c'] ?? 0);

        $sql = "
            SELECT a.*,
                (SELECT COUNT(*) FROM pemeriksaan p WHERE p.anak_id = a.id) AS total_periksa,
                (SELECT p.status_tbu FROM pemeriksaan p WHERE p.anak_id = a.id ORDER BY p.tanggal_periksa DESC, p.id DESC LIMIT 1) AS status_terakhir,
                (SELECT p.tanggal_periksa FROM pemeriksaan p WHERE p.anak_id = a.id ORDER BY p.tanggal_periksa DESC, p.id DESC LIMIT 1) AS tgl_periksa_terakhir
            FROM anak a
        ";
        if ($q !== '') {
            $sql .= " WHERE LOWER(a.nama) LIKE LOWER(?) OR a.nik = ? OR LOWER(a.nama_ibu) LIKE LOWER(?) ORDER BY a.nama ASC LIMIT 50";
            $stmt = $conn->prepare($sql);
            $likeQ = "%{$q}%";
            $stmt->bind_param("sss", $likeQ, $q, $likeQ);
            $stmt->execute();
            $res = $stmt->get_result();
        } else {
            $sql .= " ORDER BY a.nama ASC LIMIT 100";
            $res = $conn->query($sql);
        }

        $items = [];
        while ($row = $res->fetch_assoc()) {
            $items[] = [
                'id' => (int)$row['id'],
                'nama' => $row['nama'],
                'nik' => $row['nik'],
                'tanggal_lahir' => $row['tanggal_lahir'],
                'usia_sekarang' => format_umur($row['tanggal_lahir'], $today),
                'jenis_kelamin' => $row['jenis_kelamin'],
                'nama_ibu' => $row['nama_ibu'],
                'nama_ayah' => $row['nama_ayah'],
                'alamat' => $row['alamat'],
                'no_hp' => $row['no_hp'],
                'total_periksa' => (int)$row['total_periksa'],
                'status_terakhir' => $row['status_terakhir'],
                'tgl_periksa_terakhir' => $row['tgl_periksa_terakhir'],
            ];
        }

        json_response([
            'ok' => true,
            'petugas' => $authUser,
            'stats' => [
                'total_anak' => $totalAnakAll,
                'total_pemeriksaan' => $totalPeriksaAll,
                'total_diperiksa' => $totalDiperiksa,
                'total_stunting' => $totalStunting,
            ],
            'data' => $items,
        ]);
        break;

    case 'tambah_anak':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        require_mobile_petugas($conn);

        $d = parse_anak_input($today);
        $stmt = $conn->prepare(
            "INSERT INTO anak (nama, nik, tanggal_lahir, jenis_kelamin, nama_ibu, nama_ayah, alamat, no_hp)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $stmt->bind_param(
            "ssssssss",
            $d['nama'],
            $d['nik'],
            $d['tanggal_lahir'],
            $d['jenis_kelamin'],
            $d['nama_ibu'],
            $d['nama_ayah'],
            $d['alamat'],
            $d['no_hp']
        );

        if (!$stmt->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal menyimpan data balita: ' . $stmt->error], 500);
        }

        $newId = (int)$conn->insert_id;
        json_response([
            'ok' => true,
            'message' => 'Data balita baru berhasil disimpan.',
            'anak' => [
                'id' => $newId,
                'nama' => $d['nama'],
                'nik' => $d['nik'],
                'tanggal_lahir' => $d['tanggal_lahir'],
                'usia_sekarang' => format_umur($d['tanggal_lahir'], $today),
                'jenis_kelamin' => $d['jenis_kelamin'],
                'nama_ibu' => $d['nama_ibu'],
                'nama_ayah' => $d['nama_ayah'],
                'alamat' => $d['alamat'],
                'no_hp' => $d['no_hp'],
            ],
        ], 201);
        break;

    case 'edit_anak':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        require_mobile_petugas($conn);

        $d = parse_anak_input($today);
        if ($d['id'] <= 0) {
            json_response(['ok' => false, 'message' => 'ID balita tidak valid.'], 400);
        }

        $stmt = $conn->prepare(
            "UPDATE anak
             SET nama = ?, nik = ?, tanggal_lahir = ?, jenis_kelamin = ?, nama_ibu = ?, nama_ayah = ?, alamat = ?, no_hp = ?
             WHERE id = ?"
        );
        $stmt->bind_param(
            "ssssssssi",
            $d['nama'],
            $d['nik'],
            $d['tanggal_lahir'],
            $d['jenis_kelamin'],
            $d['nama_ibu'],
            $d['nama_ayah'],
            $d['alamat'],
            $d['no_hp'],
            $d['id']
        );

        if (!$stmt->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal memperbarui data balita: ' . $stmt->error], 500);
        }

        json_response([
            'ok' => true,
            'message' => 'Data balita berhasil diperbarui.',
            'anak' => [
                'id' => $d['id'],
                'nama' => $d['nama'],
                'nik' => $d['nik'],
                'tanggal_lahir' => $d['tanggal_lahir'],
                'usia_sekarang' => format_umur($d['tanggal_lahir'], $today),
                'jenis_kelamin' => $d['jenis_kelamin'],
                'nama_ibu' => $d['nama_ibu'],
                'nama_ayah' => $d['nama_ayah'],
                'alamat' => $d['alamat'],
                'no_hp' => $d['no_hp'],
            ],
        ]);
        break;

    case 'hapus_anak':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        require_mobile_petugas($conn);

        $input = read_json_input();
        $id = (int)($input['id'] ?? ($_GET['id'] ?? 0));
        if ($id <= 0) {
            json_response(['ok' => false, 'message' => 'ID balita tidak valid.'], 400);
        }

        $stmt = $conn->prepare("DELETE FROM anak WHERE id = ?");
        $stmt->bind_param("i", $id);
        if (!$stmt->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal menghapus data balita: ' . $stmt->error], 500);
        }

        json_response([
            'ok' => true,
            'message' => 'Data balita beserta riwayat pemeriksaannya berhasil dihapus.',
        ]);
        break;

    case 'daftar_pemeriksaan':
        require_mobile_petugas($conn);
        $q = trim((string)($_GET['q'] ?? ''));
        $filterStatus = trim((string)($_GET['status_tbu'] ?? ''));

        $sql = "SELECT p.*, a.nama AS nama_anak, a.jenis_kelamin, a.nama_ibu, u.nama AS nama_petugas
                FROM pemeriksaan p
                JOIN anak a ON p.anak_id = a.id
                LEFT JOIN users u ON p.petugas_id = u.id";
        $conds = [];
        $params = [];
        $types = '';

        if ($q !== '') {
            $conds[] = "(LOWER(a.nama) LIKE LOWER(?) OR a.nik = ?)";
            $likeQ = "%{$q}%";
            $params[] = $likeQ;
            $params[] = $q;
            $types .= 'ss';
        }
        if ($filterStatus !== '') {
            $conds[] = "p.status_tbu = ?";
            $params[] = $filterStatus;
            $types .= 's';
        }
        if (!empty($conds)) {
            $sql .= " WHERE " . implode(" AND ", $conds);
        }
        $sql .= " ORDER BY p.tanggal_periksa DESC, p.id DESC LIMIT 100";

        $stmt = $conn->prepare($sql);
        if (!empty($params)) {
            $stmt->bind_param($types, ...$params);
        }
        $stmt->execute();
        $res = $stmt->get_result();

        $items = [];
        while ($row = $res->fetch_assoc()) {
            $items[] = [
                'id' => (int)$row['id'],
                'anak_id' => (int)$row['anak_id'],
                'nama_anak' => $row['nama_anak'],
                'jenis_kelamin' => $row['jenis_kelamin'],
                'nama_ibu' => $row['nama_ibu'],
                'tanggal_periksa' => $row['tanggal_periksa'],
                'umur_bulan' => (int)$row['umur_bulan'],
                'berat_kg' => round((float)$row['berat_kg'], 2),
                'tinggi_cm' => round((float)$row['tinggi_cm'], 1),
                'jenis_pengukuran' => $row['jenis_pengukuran'],
                'zscore_tbu' => round((float)$row['zscore_tbu'], 2),
                'status_tbu' => $row['status_tbu'],
                'zscore_bbu' => round((float)$row['zscore_bbu'], 2),
                'status_bbu' => $row['status_bbu'],
                'catatan' => $row['catatan'],
                'nama_petugas' => $row['nama_petugas'] ?? 'Petugas Posyandu',
            ];
        }

        json_response([
            'ok' => true,
            'total' => count($items),
            'data' => $items,
        ]);
        break;

    case 'tambah_pemeriksaan':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        $authUser = require_mobile_petugas($conn);
        $d = parse_and_compute_pemeriksaan($conn, $today);
        $petugasId = (int)$authUser['id'];

        $stmtIns = $conn->prepare(
            "INSERT INTO pemeriksaan
             (anak_id, tanggal_periksa, berat_kg, tinggi_cm, jenis_pengukuran, umur_bulan, zscore_tbu, status_tbu, zscore_bbu, status_bbu, catatan, petugas_id)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        );
        $stmtIns->bind_param(
            "isddsidsdssi",
            $d['anak_id'],
            $d['tanggal_periksa'],
            $d['berat_kg'],
            $d['tinggi_cm'],
            $d['jenis_pengukuran'],
            $d['umur_bulan'],
            $d['zscore_tbu'],
            $d['status_tbu'],
            $d['zscore_bbu'],
            $d['status_bbu'],
            $d['catatan'],
            $petugasId
        );

        if (!$stmtIns->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal menyimpan pemeriksaan: ' . $stmtIns->error], 500);
        }

        $newPeriksaId = (int)$conn->insert_id;
        $savedRow = [
            'id' => $newPeriksaId,
            'anak_id' => $d['anak_id'],
            'tanggal_periksa' => $d['tanggal_periksa'],
            'umur_bulan' => $d['umur_bulan'],
            'berat_kg' => $d['berat_kg'],
            'tinggi_cm' => $d['tinggi_cm'],
            'jenis_pengukuran' => $d['jenis_pengukuran'],
            'zscore_tbu' => $d['zscore_tbu'],
            'status_tbu' => $d['status_tbu'],
            'zscore_bbu' => $d['zscore_bbu'],
            'status_bbu' => $d['status_bbu'],
            'catatan' => $d['catatan'],
            'nama_petugas' => $authUser['nama'],
        ];

        json_response([
            'ok' => true,
            'message' => 'Hasil pemeriksaan berhasil disimpan.',
            'pemeriksaan' => build_pemeriksaan_detail($savedRow, $d['anak']['jenis_kelamin']),
        ], 201);
        break;

    case 'edit_pemeriksaan':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        $authUser = require_mobile_petugas($conn);
        $rawInput = read_json_input();
        $periksaId = (int)($rawInput['id'] ?? 0);
        if ($periksaId <= 0) {
            json_response(['ok' => false, 'message' => 'ID pemeriksaan tidak valid.'], 400);
        }

        $stmtCur = $conn->prepare("SELECT id, anak_id FROM pemeriksaan WHERE id = ? LIMIT 1");
        $stmtCur->bind_param("i", $periksaId);
        $stmtCur->execute();
        $curRow = $stmtCur->get_result()->fetch_assoc();
        if (!$curRow) {
            json_response(['ok' => false, 'message' => 'Data pemeriksaan tidak ditemukan.'], 404);
        }

        $d = parse_and_compute_pemeriksaan($conn, $today, (int)($rawInput['anak_id'] ?? $curRow['anak_id']));
        $stmtUpd = $conn->prepare(
            "UPDATE pemeriksaan
             SET anak_id = ?, tanggal_periksa = ?, berat_kg = ?, tinggi_cm = ?, jenis_pengukuran = ?,
                 umur_bulan = ?, zscore_tbu = ?, status_tbu = ?, zscore_bbu = ?, status_bbu = ?, catatan = ?
             WHERE id = ?"
        );
        $stmtUpd->bind_param(
            "isddsidsdssi",
            $d['anak_id'],
            $d['tanggal_periksa'],
            $d['berat_kg'],
            $d['tinggi_cm'],
            $d['jenis_pengukuran'],
            $d['umur_bulan'],
            $d['zscore_tbu'],
            $d['status_tbu'],
            $d['zscore_bbu'],
            $d['status_bbu'],
            $d['catatan'],
            $periksaId
        );

        if (!$stmtUpd->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal memperbarui pemeriksaan: ' . $stmtUpd->error], 500);
        }

        $savedRow = [
            'id' => $periksaId,
            'anak_id' => $d['anak_id'],
            'tanggal_periksa' => $d['tanggal_periksa'],
            'umur_bulan' => $d['umur_bulan'],
            'berat_kg' => $d['berat_kg'],
            'tinggi_cm' => $d['tinggi_cm'],
            'jenis_pengukuran' => $d['jenis_pengukuran'],
            'zscore_tbu' => $d['zscore_tbu'],
            'status_tbu' => $d['status_tbu'],
            'zscore_bbu' => $d['zscore_bbu'],
            'status_bbu' => $d['status_bbu'],
            'catatan' => $d['catatan'],
            'nama_petugas' => $authUser['nama'],
        ];

        json_response([
            'ok' => true,
            'message' => 'Data pemeriksaan berhasil diperbarui.',
            'pemeriksaan' => build_pemeriksaan_detail($savedRow, $d['anak']['jenis_kelamin']),
        ]);
        break;

    case 'hapus_pemeriksaan':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        require_mobile_petugas($conn);

        $input = read_json_input();
        $id = (int)($input['id'] ?? ($_GET['id'] ?? 0));
        if ($id <= 0) {
            json_response(['ok' => false, 'message' => 'ID pemeriksaan tidak valid.'], 400);
        }

        $stmt = $conn->prepare("DELETE FROM pemeriksaan WHERE id = ?");
        $stmt->bind_param("i", $id);
        if (!$stmt->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal menghapus pemeriksaan: ' . $stmt->error], 500);
        }

        json_response([
            'ok' => true,
            'message' => 'Data pemeriksaan berhasil dihapus.',
        ]);
        break;

    case 'daftar_users':
        require_mobile_admin($conn);
        $res = $conn->query("SELECT id, nama, username, email, role, created_at FROM users WHERE role IN ('admin','petugas') ORDER BY role ASC, nama ASC");
        $users = [];
        while ($u = $res->fetch_assoc()) {
            $users[] = [
                'id' => (int)$u['id'],
                'nama' => $u['nama'],
                'username' => $u['username'],
                'email' => $u['email'],
                'role' => $u['role'],
                'created_at' => $u['created_at'],
            ];
        }
        json_response([
            'ok' => true,
            'total' => count($users),
            'data' => $users,
        ]);
        break;

    case 'tambah_user':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        require_mobile_admin($conn);

        $input = read_json_input();
        $nama = trim((string)($input['nama'] ?? ''));
        $uname = trim((string)($input['username'] ?? ''));
        $role = trim((string)($input['role'] ?? 'petugas'));
        $email = trim((string)($input['email'] ?? ''));
        $pass = (string)($input['password'] ?? '');

        if ($nama === '' || $uname === '' || $pass === '') {
            json_response(['ok' => false, 'message' => 'Nama, username, dan password wajib diisi.'], 400);
        }
        if (strlen($pass) < 6) {
            json_response(['ok' => false, 'message' => 'Password minimal harus 6 karakter.'], 400);
        }
        if (!in_array($role, ['admin', 'petugas'], true)) {
            $role = 'petugas';
        }

        $stmtC = $conn->prepare("SELECT id FROM users WHERE username = ? LIMIT 1");
        $stmtC->bind_param("s", $uname);
        $stmtC->execute();
        if ($stmtC->get_result()->num_rows > 0) {
            json_response(['ok' => false, 'message' => "Username '{$uname}' sudah terdaftar."], 400);
        }

        $hashed = password_hash($pass, PASSWORD_DEFAULT);
        $emailVal = $email !== '' ? $email : null;
        $stmtI = $conn->prepare("INSERT INTO users (nama, username, email, password, role) VALUES (?, ?, ?, ?, ?)");
        $stmtI->bind_param("sssss", $nama, $uname, $emailVal, $hashed, $role);
        if (!$stmtI->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal menambah akun: ' . $stmtI->error], 500);
        }

        json_response([
            'ok' => true,
            'message' => 'Akun pengguna baru berhasil dibuat.',
            'user' => [
                'id' => (int)$conn->insert_id,
                'nama' => $nama,
                'username' => $uname,
                'email' => $emailVal,
                'role' => $role,
            ],
        ], 201);
        break;

    case 'edit_user':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        $authAdmin = require_mobile_admin($conn);

        $input = read_json_input();
        $id = (int)($input['id'] ?? 0);
        $nama = trim((string)($input['nama'] ?? ''));
        $uname = trim((string)($input['username'] ?? ''));
        $role = trim((string)($input['role'] ?? 'petugas'));
        $email = trim((string)($input['email'] ?? ''));
        $pass = (string)($input['password'] ?? '');

        if ($id <= 0 || $nama === '' || $uname === '') {
            json_response(['ok' => false, 'message' => 'ID, nama, dan username wajib diisi.'], 400);
        }
        if (!in_array($role, ['admin', 'petugas'], true)) {
            $role = 'petugas';
        }
        if ($id === (int)$authAdmin['id'] && $role !== 'admin') {
            json_response(['ok' => false, 'message' => 'Anda tidak dapat menurunkan role akun Anda sendiri.'], 400);
        }

        $stmtC = $conn->prepare("SELECT id FROM users WHERE username = ? AND id != ? LIMIT 1");
        $stmtC->bind_param("si", $uname, $id);
        $stmtC->execute();
        if ($stmtC->get_result()->num_rows > 0) {
            json_response(['ok' => false, 'message' => "Username '{$uname}' sudah dipakai akun lain."], 400);
        }

        $emailVal = $email !== '' ? $email : null;
        if ($pass !== '') {
            if (strlen($pass) < 6) {
                json_response(['ok' => false, 'message' => 'Password baru minimal harus 6 karakter.'], 400);
            }
            $hashed = password_hash($pass, PASSWORD_DEFAULT);
            $stmtU = $conn->prepare("UPDATE users SET nama = ?, username = ?, email = ?, role = ?, password = ? WHERE id = ?");
            $stmtU->bind_param("sssssi", $nama, $uname, $emailVal, $role, $hashed, $id);
        } else {
            $stmtU = $conn->prepare("UPDATE users SET nama = ?, username = ?, email = ?, role = ? WHERE id = ?");
            $stmtU->bind_param("ssssi", $nama, $uname, $emailVal, $role, $id);
        }

        if (!$stmtU->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal memperbarui akun: ' . $stmtU->error], 500);
        }

        json_response([
            'ok' => true,
            'message' => 'Data akun berhasil diperbarui.',
        ]);
        break;

    case 'hapus_user':
        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
            json_response(['ok' => false, 'message' => 'Gunakan method POST.'], 405);
        }
        $authAdmin = require_mobile_admin($conn);

        $input = read_json_input();
        $hapusId = (int)($input['id'] ?? ($_GET['id'] ?? 0));
        if ($hapusId <= 0) {
            json_response(['ok' => false, 'message' => 'ID pengguna tidak valid.'], 400);
        }
        if ($hapusId === (int)$authAdmin['id']) {
            json_response(['ok' => false, 'message' => 'Anda tidak dapat menghapus akun Anda sendiri yang sedang aktif.'], 400);
        }

        $stmtD = $conn->prepare("DELETE FROM users WHERE id = ?");
        $stmtD->bind_param("i", $hapusId);
        if (!$stmtD->execute()) {
            json_response(['ok' => false, 'message' => 'Gagal menghapus pengguna: ' . $stmtD->error], 500);
        }

        json_response([
            'ok' => true,
            'message' => 'Pengguna berhasil dihapus.',
        ]);
        break;

    default:
        json_response(['ok' => false, 'message' => 'Action API tidak dikenali.'], 404);
}
