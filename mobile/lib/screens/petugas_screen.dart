import 'package:flutter/material.dart';

import '../models/balita_models.dart';
import '../services/api_service.dart';
import '../widgets/kader_forms.dart';
import '../widgets/zona_meter_card.dart';
import 'detail_anak_screen.dart';

class PetugasScreen extends StatefulWidget {
  final Future<void> Function()? onLoggedOut;

  const PetugasScreen({super.key, this.onLoggedOut});

  @override
  State<PetugasScreen> createState() => _PetugasScreenState();
}

class _PetugasScreenState extends State<PetugasScreen> {
  final TextEditingController _userCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _filterCtrl = TextEditingController();
  final TextEditingController _periksaFilterCtrl = TextEditingController();

  bool _authLoading = false;
  bool _listLoading = false;
  bool _obscurePass = true;
  String? _error;

  String _activeSection = 'balita'; // balita | pemeriksaan | users
  String _statusTbuFilter = '';

  DashboardStats? _stats;
  List<AnakSummary> _anakList = [];
  List<PemeriksaanListItem> _pemeriksaanList = [];
  List<AppUserItem> _usersList = [];

  @override
  void initState() {
    super.initState();
    if (ApiService.currentPetugas != null) {
      _loadCurrentSection();
    }
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _filterCtrl.dispose();
    _periksaFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (_userCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _error = 'Username dan password wajib diisi.');
      return;
    }

    setState(() {
      _authLoading = true;
      _error = null;
    });

    try {
      await ApiService.loginPetugas(
        username: _userCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (!mounted) return;
      _passCtrl.clear();
      setState(() {
        _authLoading = false;
        _activeSection = 'balita';
      });
      await _loadCurrentSection();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _authLoading = false;
      });
    }
  }

  Future<void> _loadCurrentSection() async {
    setState(() {
      _listLoading = true;
      _error = null;
    });

    try {
      if (_activeSection == 'balita') {
        final res = await ApiService.getDaftarAnakPetugas(_filterCtrl.text);
        if (!mounted) return;
        setState(() {
          _stats = res.stats;
          _anakList = res.anak;
          _listLoading = false;
        });
      } else if (_activeSection == 'pemeriksaan') {
        final items = await ApiService.getDaftarPemeriksaan(
          query: _periksaFilterCtrl.text,
          statusTbu: _statusTbuFilter,
        );
        if (!mounted) return;
        setState(() {
          _pemeriksaanList = items;
          _listLoading = false;
        });
      } else if (_activeSection == 'users') {
        final users = await ApiService.getDaftarUsers();
        if (!mounted) return;
        setState(() {
          _usersList = users;
          _listLoading = false;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await ApiService.logoutPetugas();
        if (!mounted) return;
        if (widget.onLoggedOut != null) {
          await widget.onLoggedOut!();
          return;
        }
      }
      setState(() {
        _error = e.message;
        _listLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _listLoading = false;
      });
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppPalette.red : AppPalette.primaryDark,
        content: Text(msg),
      ),
    );
  }

  Future<void> _tambahAtauEditAnak([AnakSummary? existing]) async {
    final saved = await showAnakFormSheet(context, existing: existing);
    if (saved != null) {
      _showMsg(existing == null
          ? 'Data balita ${saved.nama} berhasil ditambahkan.'
          : 'Data balita ${saved.nama} berhasil diperbarui.');
      await _loadCurrentSection();
    }
  }

  Future<void> _hapusAnak(AnakSummary anak) async {
    final ok = await confirmDeleteDialog(
      context,
      title: 'Hapus Balita?',
      message:
          'Data ${anak.nama} beserta seluruh riwayat pemeriksaannya akan dihapus permanen.',
    );
    if (!ok) return;
    try {
      await ApiService.hapusAnak(anak.id);
      _showMsg('Data ${anak.nama} berhasil dihapus.');
      await _loadCurrentSection();
    } catch (e) {
      _showMsg(e.toString(), isError: true);
    }
  }

  Future<void> _tambahAtauEditPemeriksaan({
    AnakSummary? preselect,
    PemeriksaanListItem? existingItem,
  }) async {
    if (_anakList.isEmpty) {
      try {
        final res = await ApiService.getDaftarAnakPetugas();
        _anakList = res.anak;
      } catch (_) {}
    }
    if (!mounted) return;
    if (_anakList.isEmpty) {
      _showMsg('Daftarkan minimal 1 balita terlebih dahulu.', isError: true);
      return;
    }

    final saved = await showPemeriksaanFormSheet(
      context,
      anakList: _anakList,
      initialAnak: preselect,
      initialAnakId: existingItem?.anakId ?? preselect?.id,
      editPemeriksaanId: existingItem?.id,
      initialTanggal: existingItem?.tanggalPeriksa,
      initialTinggi: existingItem?.tinggiCm,
      initialBerat: existingItem?.beratKg,
      initialJenisUkur: existingItem?.jenisPengukuran,
      initialCatatan: existingItem?.catatan,
    );

    if (saved != null) {
      _showMsg(
        'Tersimpan! Status TB/U: ${saved.statusTbu} (Skor Z: ${saved.zscoreTbu})',
      );
      await _loadCurrentSection();
    }
  }

  Future<void> _hapusPemeriksaan(PemeriksaanListItem item) async {
    final ok = await confirmDeleteDialog(
      context,
      title: 'Hapus Pemeriksaan?',
      message:
          'Catatan pemeriksaan ${item.namaAnak} (${formatTanggalIndo(item.tanggalPeriksa)}) akan dihapus.',
    );
    if (!ok) return;
    try {
      await ApiService.hapusPemeriksaan(item.id);
      _showMsg('Data pemeriksaan berhasil dihapus.');
      await _loadCurrentSection();
    } catch (e) {
      _showMsg(e.toString(), isError: true);
    }
  }

  Future<void> _tambahAtauEditUser([AppUserItem? existing]) async {
    final saved = await showUserFormSheet(context, existing: existing);
    if (saved == true) {
      _showMsg(existing == null
          ? 'Akun pengguna baru berhasil dibuat.'
          : 'Data akun berhasil diperbarui.');
      await _loadCurrentSection();
    }
  }

  Future<void> _hapusUser(AppUserItem u) async {
    final ok = await confirmDeleteDialog(
      context,
      title: 'Hapus Akun?',
      message: 'Akun ${u.nama} (@${u.username}) akan dihapus permanen.',
    );
    if (!ok) return;
    try {
      await ApiService.hapusUser(u.id);
      _showMsg('Akun @${u.username} berhasil dihapus.');
      await _loadCurrentSection();
    } catch (e) {
      _showMsg(e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final petugas = ApiService.currentPetugas;

    return Scaffold(
      backgroundColor: AppPalette.bg,
      appBar: AppBar(
        title: Text(
          petugas == null
              ? 'Login Kader Posyandu'
              : (petugas.role == 'admin'
                  ? 'Panel Administrator'
                  : 'Panel Kader Posyandu'),
        ),
        backgroundColor: AppPalette.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (petugas != null)
            IconButton(
              onPressed: () async {
                if (widget.onLoggedOut != null) {
                  await widget.onLoggedOut!();
                  return;
                }
                await ApiService.logoutPetugas();
                if (!mounted) return;
                setState(() {
                  _stats = null;
                  _anakList = [];
                  _pemeriksaanList = [];
                  _usersList = [];
                });
              },
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Keluar',
            ),
        ],
      ),
      body: petugas == null ? _buildLoginView() : _buildDashboardView(petugas),
    );
  }

  Widget _buildLoginView() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppPalette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppPalette.primarySoft,
                    child: Icon(Icons.verified_user_rounded,
                        color: AppPalette.primaryDark),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Masuk Khusus Kader / Admin',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.ink,
                          ),
                        ),
                        Text(
                          'Kelola data balita, penimbangan & pengguna Posyandu',
                          style:
                              TextStyle(fontSize: 12.5, color: AppPalette.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _userCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Username Petugas / Admin',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: _obscurePass,
                onSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscurePass = !_obscurePass),
                    icon: Icon(_obscurePass
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppPalette.redSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppPalette.red,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _authLoading ? null : _login,
                icon: _authLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login_rounded),
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.primary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                label: Text(_authLoading ? 'Memeriksa...' : 'Masuk ke Panel'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDashboardView(PetugasUser petugas) {
    final isAdmin = petugas.role == 'admin';
    return RefreshIndicator(
      onRefresh: _loadCurrentSection,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppPalette.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.badge_rounded,
                    color: AppPalette.primaryDark, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        petugas.nama,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.ink,
                        ),
                      ),
                      Text(
                        '${petugas.role.toUpperCase()} • @${petugas.username}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppPalette.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Switcher menu CRUD: Balita | Pemeriksaan | (Admin: Akun)
          SegmentedButton<String>(
            segments: [
              const ButtonSegment(value: 'balita', label: Text('Balita')),
              const ButtonSegment(value: 'pemeriksaan', label: Text('Periksa')),
              if (isAdmin)
                const ButtonSegment(value: 'users', label: Text('Akun')),
            ],
            selected: {_activeSection},
            onSelectionChanged: (v) {
              setState(() => _activeSection = v.first);
              _loadCurrentSection();
            },
          ),
          const SizedBox(height: 14),
          if (_activeSection == 'balita') ..._buildBalitaSection(),
          if (_activeSection == 'pemeriksaan') ..._buildPemeriksaanSection(),
          if (_activeSection == 'users' && isAdmin)
            ..._buildUsersSection(petugas),
        ],
      ),
    );
  }

  List<Widget> _buildBalitaSection() {
    return [
      if (_stats != null) ...[
        Row(
          children: [
            _statBox('Balita', _stats!.totalAnak.toString(), AppPalette.primary),
            const SizedBox(width: 8),
            _statBox(
                'Periksa', _stats!.totalPemeriksaan.toString(), AppPalette.blue),
            const SizedBox(width: 8),
            _statBox(
                'Stunting', _stats!.totalStunting.toString(), AppPalette.amber),
          ],
        ),
        const SizedBox(height: 12),
      ],
      Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _tambahAtauEditAnak(),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              label: const Text('Daftar Balita'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _tambahAtauEditPemeriksaan(),
              icon: const Icon(Icons.add_chart_rounded),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.green,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              label: const Text('Catat Timbang'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _filterCtrl,
        onSubmitted: (_) => _loadCurrentSection(),
        decoration: InputDecoration(
          hintText: 'Cari nama balita / NIK / ibu...',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: IconButton(
            onPressed: _loadCurrentSection,
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
          filled: true,
          fillColor: AppPalette.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppPalette.border),
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (_listLoading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_error != null)
        Text(_error!, style: const TextStyle(color: AppPalette.red))
      else if (_anakList.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: Text('Belum ada data balita.',
                style: TextStyle(color: AppPalette.muted)),
          ),
        )
      else
        ..._anakList.map((anak) {
          final theme = anak.statusTerakhir != null
              ? statusTheme(anak.statusTerakhir!)
              : null;
          return Card(
            color: AppPalette.surface,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppPalette.border),
            ),
            child: ListTile(
              onTap: () async {
                final changed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DetailAnakScreen(
                      anakId: anak.id,
                      namaAwal: anak.nama,
                    ),
                  ),
                );
                if (changed == true) {
                  await _loadCurrentSection();
                }
              },
              title: Text(
                anak.nama,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Usia ${anak.usiaSekarang} • ${anak.totalPeriksa}x periksa'
                '${theme != null ? ' • ${anak.statusTerakhir}' : ''}',
                style: const TextStyle(fontSize: 12.5),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'timbang') {
                    _tambahAtauEditPemeriksaan(preselect: anak);
                  } else if (val == 'edit') {
                    _tambahAtauEditAnak(anak);
                  } else if (val == 'hapus') {
                    _hapusAnak(anak);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'timbang',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.add_chart_rounded,
                          color: AppPalette.green),
                      title: Text('Catat Timbang'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.edit_rounded,
                          color: AppPalette.primary),
                      title: Text('Edit Profil Balita'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'hapus',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.delete_outline_rounded,
                          color: AppPalette.red),
                      title: Text('Hapus Balita'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
    ];
  }

  List<Widget> _buildPemeriksaanSection() {
    return [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _periksaFilterCtrl,
              onSubmitted: (_) => _loadCurrentSection(),
              decoration: InputDecoration(
                hintText: 'Cari nama balita...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: AppPalette.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => _tambahAtauEditPemeriksaan(),
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.green,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Input'),
          ),
        ],
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final opt in [
              ('', 'Semua'),
              ('Normal', 'Normal'),
              ('Pendek', 'Pendek'),
              ('Sangat Pendek', 'Sangat Pendek'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(opt.$2),
                  selected: _statusTbuFilter == opt.$1,
                  onSelected: (_) {
                    setState(() => _statusTbuFilter = opt.$1);
                    _loadCurrentSection();
                  },
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (_listLoading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_error != null)
        Text(_error!, style: const TextStyle(color: AppPalette.red))
      else if (_pemeriksaanList.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: Text('Belum ada data pemeriksaan.',
                style: TextStyle(color: AppPalette.muted)),
          ),
        )
      else
        ..._pemeriksaanList.map((item) {
          final theme = statusTheme(item.statusTbu);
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
                  children: [
                    Expanded(
                      child: Text(
                        item.namaAnak,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: theme.softBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        item.statusTbu,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: theme.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatTanggalIndo(item.tanggalPeriksa)} • ${item.umurBulan} bln • TB ${item.tinggiCm.toStringAsFixed(1)} cm • BB ${item.beratKg.toStringAsFixed(2)} kg',
                  style: const TextStyle(fontSize: 12.5, color: AppPalette.ink),
                ),
                if (item.catatan != null && item.catatan!.isNotEmpty)
                  Text(
                    'Catatan: ${item.catatan}',
                    style:
                        const TextStyle(fontSize: 12, color: AppPalette.muted),
                  ),
                const Divider(height: 14, color: AppPalette.border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          _tambahAtauEditPemeriksaan(existingItem: item),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Edit'),
                    ),
                    TextButton.icon(
                      onPressed: () => _hapusPemeriksaan(item),
                      style:
                          TextButton.styleFrom(foregroundColor: AppPalette.red),
                      icon:
                          const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
    ];
  }

  List<Widget> _buildUsersSection(PetugasUser self) {
    return [
      FilledButton.icon(
        onPressed: () => _tambahAtauEditUser(),
        icon: const Icon(Icons.person_add_rounded),
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.primary,
          minimumSize: const Size.fromHeight(46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        label: const Text('Tambah Akun Kader / Admin'),
      ),
      const SizedBox(height: 12),
      if (_listLoading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_error != null)
        Text(_error!, style: const TextStyle(color: AppPalette.red))
      else
        ..._usersList.map((u) {
          final isSelf = u.id == self.id;
          return Card(
            color: AppPalette.surface,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppPalette.border),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: u.role == 'admin'
                    ? AppPalette.blueSoft
                    : AppPalette.greenSoft,
                child: Icon(
                  u.role == 'admin'
                      ? Icons.admin_panel_settings_rounded
                      : Icons.person_rounded,
                  color:
                      u.role == 'admin' ? AppPalette.blue : AppPalette.green,
                ),
              ),
              title: Text(
                '${u.nama}${isSelf ? ' (Anda)' : ''}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '@${u.username} • ${u.role.toUpperCase()}',
                style: const TextStyle(fontSize: 12.5),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit Akun',
                    icon: const Icon(Icons.edit_rounded,
                        color: AppPalette.primary),
                    onPressed: () => _tambahAtauEditUser(u),
                  ),
                  if (!isSelf)
                    IconButton(
                      tooltip: 'Hapus Akun',
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppPalette.red),
                      onPressed: () => _hapusUser(u),
                    ),
                ],
              ),
            ),
          );
        }),
    ];
  }

  Widget _statBox(String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppPalette.border),
        ),
        child: Column(
          children: [
            Text(
              val,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: AppPalette.muted),
            ),
          ],
        ),
      ),
    );
  }
}
