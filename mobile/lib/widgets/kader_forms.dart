import 'package:flutter/material.dart';

import '../models/balita_models.dart';
import '../services/api_service.dart';
import 'zona_meter_card.dart';

Future<bool> confirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(backgroundColor: AppPalette.red),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return res == true;
}

Future<AnakSummary?> showAnakFormSheet(
  BuildContext context, {
  AnakSummary? existing,
}) {
  return showModalBottomSheet<AnakSummary>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _AnakFormSheet(existing: existing),
  );
}

Future<PemeriksaanDetail?> showPemeriksaanFormSheet(
  BuildContext context, {
  required List<AnakSummary> anakList,
  AnakSummary? initialAnak,
  int? initialAnakId,
  int? editPemeriksaanId,
  String? initialTanggal,
  double? initialTinggi,
  double? initialBerat,
  String? initialJenisUkur,
  String? initialCatatan,
}) {
  return showModalBottomSheet<PemeriksaanDetail>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _PemeriksaanFormSheet(
      anakList: anakList,
      initialAnakId: initialAnakId ?? initialAnak?.id,
      editPemeriksaanId: editPemeriksaanId,
      initialTanggal: initialTanggal,
      initialTinggi: initialTinggi,
      initialBerat: initialBerat,
      initialJenisUkur: initialJenisUkur,
      initialCatatan: initialCatatan,
    ),
  );
}

Future<bool?> showUserFormSheet(
  BuildContext context, {
  AppUserItem? existing,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _UserFormSheet(existing: existing),
  );
}

class _AnakFormSheet extends StatefulWidget {
  final AnakSummary? existing;
  const _AnakFormSheet({this.existing});

  @override
  State<_AnakFormSheet> createState() => _AnakFormSheetState();
}

class _AnakFormSheetState extends State<_AnakFormSheet> {
  late final TextEditingController _namaCtrl;
  late final TextEditingController _nikCtrl;
  late final TextEditingController _ibuCtrl;
  late final TextEditingController _ayahCtrl;
  late final TextEditingController _alamatCtrl;
  late final TextEditingController _hpCtrl;
  late String _jk;
  DateTime? _tglLahir;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _namaCtrl = TextEditingController(text: e?.nama ?? '');
    _nikCtrl = TextEditingController(text: e?.nik ?? '');
    _ibuCtrl = TextEditingController(text: e?.namaIbu ?? '');
    _ayahCtrl = TextEditingController(text: e?.namaAyah ?? '');
    _alamatCtrl = TextEditingController(text: e?.alamat ?? '');
    _hpCtrl = TextEditingController(text: e?.noHp ?? '');
    _jk = e?.jenisKelamin ?? 'L';
    if (e != null && e.tanggalLahir.isNotEmpty) {
      _tglLahir = DateTime.tryParse(e.tanggalLahir);
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _nikCtrl.dispose();
    _ibuCtrl.dispose();
    _ayahCtrl.dispose();
    _alamatCtrl.dispose();
    _hpCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_namaCtrl.text.trim().isEmpty || _tglLahir == null) {
      setState(() => _error = 'Nama dan tanggal lahir wajib diisi.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final d = _tglLahir!;
      final iso =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final AnakSummary saved;
      if (_isEdit) {
        saved = await ApiService.editAnak(
          id: widget.existing!.id,
          nama: _namaCtrl.text,
          tanggalLahir: iso,
          jenisKelamin: _jk,
          nik: _nikCtrl.text,
          namaIbu: _ibuCtrl.text,
          namaAyah: _ayahCtrl.text,
          alamat: _alamatCtrl.text,
          noHp: _hpCtrl.text,
        );
      } else {
        saved = await ApiService.tambahAnak(
          nama: _namaCtrl.text,
          tanggalLahir: iso,
          jenisKelamin: _jk,
          nik: _nikCtrl.text,
          namaIbu: _ibuCtrl.text,
          namaAyah: _ayahCtrl.text,
          alamat: _alamatCtrl.text,
          noHp: _hpCtrl.text,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Edit Data Balita' : 'Daftarkan Balita Baru',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _namaCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap Balita *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Laki-laki')),
                    selected: _jk == 'L',
                    onSelected: (_) => setState(() => _jk = 'L'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Perempuan')),
                    selected: _jk == 'P',
                    onSelected: (_) => setState(() => _jk = 'P'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _tglLahir ?? DateTime(now.year - 1, now.month, 1),
                  firstDate: DateTime(now.year - 6),
                  lastDate: now,
                );
                if (picked != null) setState(() => _tglLahir = picked);
              },
              icon: const Icon(Icons.calendar_today_rounded, size: 18),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
              label: Text(
                _tglLahir == null
                    ? 'Pilih Tanggal Lahir *'
                    : 'Tgl Lahir: ${_tglLahir!.day.toString().padLeft(2, '0')}/${_tglLahir!.month.toString().padLeft(2, '0')}/${_tglLahir!.year}',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ibuCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Ibu',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _ayahCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Ayah',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nikCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'NIK Balita',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _hpCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'No. HP / WA',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _alamatCtrl,
              decoration: const InputDecoration(
                labelText: 'Alamat / Dusun (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppPalette.red)),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _simpan,
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.primary,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                _saving
                    ? 'Menyimpan...'
                    : (_isEdit ? 'Simpan Perubahan' : 'Simpan Data Balita'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PemeriksaanFormSheet extends StatefulWidget {
  final List<AnakSummary> anakList;
  final int? initialAnakId;
  final int? editPemeriksaanId;
  final String? initialTanggal;
  final double? initialTinggi;
  final double? initialBerat;
  final String? initialJenisUkur;
  final String? initialCatatan;

  const _PemeriksaanFormSheet({
    required this.anakList,
    this.initialAnakId,
    this.editPemeriksaanId,
    this.initialTanggal,
    this.initialTinggi,
    this.initialBerat,
    this.initialJenisUkur,
    this.initialCatatan,
  });

  @override
  State<_PemeriksaanFormSheet> createState() => _PemeriksaanFormSheetState();
}

class _PemeriksaanFormSheetState extends State<_PemeriksaanFormSheet> {
  late int _selectedAnakId;
  late final TextEditingController _tinggiCtrl;
  late final TextEditingController _beratCtrl;
  late final TextEditingController _catatanCtrl;
  late DateTime _tglPeriksa;
  late String _jenisUkur;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.editPemeriksaanId != null;

  @override
  void initState() {
    super.initState();
    final hasMatch = widget.initialAnakId != null &&
        widget.anakList.any((a) => a.id == widget.initialAnakId);
    _selectedAnakId = hasMatch ? widget.initialAnakId! : widget.anakList.first.id;
    _tinggiCtrl = TextEditingController(
      text: widget.initialTinggi != null
          ? widget.initialTinggi!.toStringAsFixed(1)
          : '',
    );
    _beratCtrl = TextEditingController(
      text: widget.initialBerat != null
          ? widget.initialBerat!.toStringAsFixed(2)
          : '',
    );
    _catatanCtrl = TextEditingController(text: widget.initialCatatan ?? '');
    _tglPeriksa = widget.initialTanggal != null
        ? (DateTime.tryParse(widget.initialTanggal!) ?? DateTime.now())
        : DateTime.now();
    _jenisUkur = widget.initialJenisUkur == 'PB' ? 'PB' : 'TB';
  }

  @override
  void dispose() {
    _tinggiCtrl.dispose();
    _beratCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final tinggi = double.tryParse(_tinggiCtrl.text.replaceAll(',', '.')) ?? 0;
    final berat = double.tryParse(_beratCtrl.text.replaceAll(',', '.')) ?? 0;
    if (tinggi < 35 || tinggi > 140 || berat < 1 || berat > 40) {
      setState(() => _error = 'Isi tinggi (35-140 cm) dan berat (1-40 kg).');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final iso =
          '${_tglPeriksa.year}-${_tglPeriksa.month.toString().padLeft(2, '0')}-${_tglPeriksa.day.toString().padLeft(2, '0')}';
      final PemeriksaanDetail detail;
      if (_isEdit) {
        detail = await ApiService.editPemeriksaan(
          id: widget.editPemeriksaanId!,
          anakId: _selectedAnakId,
          tanggalPeriksa: iso,
          beratKg: berat,
          tinggiCm: tinggi,
          jenisPengukuran: _jenisUkur,
          catatan: _catatanCtrl.text,
        );
      } else {
        detail = await ApiService.tambahPemeriksaan(
          anakId: _selectedAnakId,
          tanggalPeriksa: iso,
          beratKg: berat,
          tinggiCm: tinggi,
          jenisPengukuran: _jenisUkur,
          catatan: _catatanCtrl.text,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, detail);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Edit Data Pemeriksaan' : 'Catat Pemeriksaan Posyandu',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              value: _selectedAnakId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pilih Balita *',
                border: OutlineInputBorder(),
              ),
              items: widget.anakList
                  .map((a) => DropdownMenuItem<int>(
                        value: a.id,
                        child: Text('${a.nama} (${a.usiaSekarang})'),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedAnakId = v);
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _tglPeriksa,
                  firstDate: DateTime(now.year - 2),
                  lastDate: now,
                );
                if (picked != null) setState(() => _tglPeriksa = picked);
              },
              icon: const Icon(Icons.event_rounded, size: 18),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
              label: Text(
                'Tgl Periksa: ${_tglPeriksa.day.toString().padLeft(2, '0')}/${_tglPeriksa.month.toString().padLeft(2, '0')}/${_tglPeriksa.year}',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tinggiCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Tinggi (cm) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _beratCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Berat (kg) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'PB', label: Text('Telentang (PB)')),
                ButtonSegment(value: 'TB', label: Text('Berdiri (TB)')),
              ],
              selected: {_jenisUkur},
              onSelectionChanged: (v) => setState(() => _jenisUkur = v.first),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _catatanCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan Kader (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppPalette.red)),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _simpan,
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.green,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                _saving
                    ? 'Menyimpan...'
                    : (_isEdit ? 'Perbarui & Hitung Ulang' : 'Simpan & Hitung Z-Score'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserFormSheet extends StatefulWidget {
  final AppUserItem? existing;
  const _UserFormSheet({this.existing});

  @override
  State<_UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends State<_UserFormSheet> {
  late final TextEditingController _namaCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _emailCtrl;
  final TextEditingController _passCtrl = TextEditingController();
  late String _role;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _namaCtrl = TextEditingController(text: e?.nama ?? '');
    _usernameCtrl = TextEditingController(text: e?.username ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _role = e?.role == 'admin' ? 'admin' : 'petugas';
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_namaCtrl.text.trim().isEmpty || _usernameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nama dan username wajib diisi.');
      return;
    }
    if (!_isEdit && _passCtrl.text.length < 6) {
      setState(() => _error = 'Password minimal 6 karakter.');
      return;
    }
    if (_isEdit && _passCtrl.text.isNotEmpty && _passCtrl.text.length < 6) {
      setState(() => _error = 'Password baru minimal 6 karakter.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_isEdit) {
        await ApiService.editUser(
          id: widget.existing!.id,
          nama: _namaCtrl.text,
          username: _usernameCtrl.text,
          role: _role,
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
      } else {
        await ApiService.tambahUser(
          nama: _namaCtrl.text,
          username: _usernameCtrl.text,
          role: _role,
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Edit Akun Pengguna' : 'Tambah Akun Kader / Admin',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _namaCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _usernameCtrl,
              decoration: const InputDecoration(
                labelText: 'Username Login *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _role,
              decoration: const InputDecoration(
                labelText: 'Hak Akses (Role) *',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'petugas', child: Text('Petugas / Kader Posyandu')),
                DropdownMenuItem(value: 'admin', child: Text('Administrator Sistem')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _role = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: _isEdit
                    ? 'Password Baru (Kosongkan jika tidak ganti)'
                    : 'Password (min. 6 karakter) *',
                border: const OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppPalette.red)),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _simpan,
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.primary,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                _saving
                    ? 'Menyimpan...'
                    : (_isEdit ? 'Simpan Perubahan Akun' : 'Buat Akun'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
