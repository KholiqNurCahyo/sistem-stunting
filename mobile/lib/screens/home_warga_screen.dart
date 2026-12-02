import 'package:flutter/material.dart';

import '../models/balita_models.dart';
import '../services/api_service.dart';
import '../widgets/zona_meter_card.dart';
import 'detail_anak_screen.dart';

class HomeWargaScreen extends StatefulWidget {
  const HomeWargaScreen({super.key});

  @override
  State<HomeWargaScreen> createState() => _HomeWargaScreenState();
}

class _HomeWargaScreenState extends State<HomeWargaScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  List<AnakSummary> _results = [];

  String _selectedJk = ''; // '' | 'L' | 'P'
  String _selectedUsia = ''; // '' | '0-11' | '12-23' | '24-60' | '60+'

  static const List<(String, String)> _jkOptions = [
    ('', 'Semua'),
    ('L', 'Laki-laki'),
    ('P', 'Perempuan'),
  ];

  static const List<(String, String)> _usiaOptions = [
    ('', 'Semua Usia'),
    ('0-11', '0–11 bln'),
    ('12-23', '12–23 bln'),
    ('24-60', '24–60 bln'),
    ('60+', '> 60 bln'),
  ];

  @override
  void initState() {
    super.initState();
    _cari();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _hasFilter =>
      _searchCtrl.text.trim().isNotEmpty ||
      _selectedJk.isNotEmpty ||
      _selectedUsia.isNotEmpty;

  Future<void> _cari() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await ApiService.cariAnak(
        _searchCtrl.text,
        jk: _selectedJk,
        usia: _selectedUsia,
      );
      if (!mounted) return;
      setState(() {
        _results = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _selectedJk = '';
      _selectedUsia = '';
    });
    _cari();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _cari,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              _buildHeroHeader(),
              const SizedBox(height: 16),
              _buildSearchAndFilterBox(),
              const SizedBox(height: 18),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: AppPalette.primary),
                  ),
                )
              else if (_error != null)
                _buildErrorState()
              else if (_results.isEmpty)
                _buildEmptyState()
              else ...[
                Text(
                  _hasFilter
                      ? 'Hasil Ditemukan (${_results.length})'
                      : 'Daftar Balita Terdaftar (${_results.length})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.muted,
                  ),
                ),
                const SizedBox(height: 10),
                ..._results.map(_buildAnakCard),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0891B2), Color(0xFF0E7490)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.health_and_safety_rounded,
                  color: Colors.white, size: 24),
              SizedBox(width: 8),
              Text(
                'SiTumbuh Posyandu',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Cek Tumbuh Kembang Balita',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Cari nama balita atau gunakan filter jenis kelamin & usia untuk melihat hasil Posyandu.',
            style: TextStyle(
              color: Color(0xFFE0F2FE),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterBox() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Cari & Filter Balita',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              if (_hasFilter)
                TextButton(
                  onPressed: _resetFilters,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Reset Filter'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _cari(),
                  decoration: InputDecoration(
                    hintText: 'Nama balita / Ibu / NIK',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              _cari();
                            },
                            icon: const Icon(Icons.clear_rounded),
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppPalette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppPalette.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _cari,
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.primary,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Cari',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Jenis Kelamin',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppPalette.muted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _jkOptions.map((opt) {
              final selected = _selectedJk == opt.$1;
              return ChoiceChip(
                label: Text(opt.$2),
                selected: selected,
                selectedColor: AppPalette.primarySoft,
                onSelected: (_) {
                  setState(() => _selectedJk = opt.$1);
                  _cari();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          const Text(
            'Kelompok Usia',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppPalette.muted,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _usiaOptions.map((opt) {
                final selected = _selectedUsia == opt.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(opt.$2),
                    selected: selected,
                    selectedColor: AppPalette.primarySoft,
                    onSelected: (_) {
                      setState(() => _selectedUsia = opt.$1);
                      _cari();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnakCard(AnakSummary anak) {
    final last = anak.pemeriksaanTerakhir;
    final theme = last != null ? statusTheme(last.statusTbu) : null;
    final isL = anak.jenisKelamin == 'L';

    return Card(
      color: AppPalette.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppPalette.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailAnakScreen(
                anakId: anak.id,
                namaAwal: anak.nama,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor:
                    isL ? const Color(0xFFE0F2FE) : const Color(0xFFFCE7F3),
                child: Text(
                  isL ? 'L' : 'P',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isL
                        ? const Color(0xFF0284C7)
                        : const Color(0xFFDB2777),
                  ),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Usia ${anak.usiaSekarang} • Ibu: ${anak.namaIbu?.isNotEmpty == true ? anak.namaIbu : '—'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppPalette.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (last != null && theme != null)
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: theme.softBg,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              last.statusTbu,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: theme.accent,
                              ),
                            ),
                          ),
                          Text(
                            'TB ${last.tinggiCm.toStringAsFixed(1)} cm • BB ${last.beratKg.toStringAsFixed(1)} kg',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppPalette.ink,
                            ),
                          ),
                        ],
                      )
                    else
                      const Text(
                        'Belum ada riwayat penimbangan',
                        style: TextStyle(fontSize: 12, color: AppPalette.muted),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppPalette.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.amberSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 36, color: AppPalette.amber),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Gagal mengambil data.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, color: AppPalette.ink),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _cari,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Muat Ulang'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded,
              size: 42, color: AppPalette.muted),
          const SizedBox(height: 10),
          const Text(
            'Data Balita Tidak Ditemukan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _hasFilter
                ? 'Tidak ada balita yang cocok dengan kata kunci atau filter yang dipilih.'
                : 'Belum ada data balita di database Posyandu.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
        ],
      ),
    );
  }
}
