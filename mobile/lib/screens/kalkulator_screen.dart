import 'package:flutter/material.dart';

import '../models/balita_models.dart';
import '../services/api_service.dart';
import '../widgets/zona_meter_card.dart';

class KalkulatorScreen extends StatefulWidget {
  const KalkulatorScreen({super.key});

  @override
  State<KalkulatorScreen> createState() => _KalkulatorScreenState();
}

class _KalkulatorScreenState extends State<KalkulatorScreen> {
  String _jk = 'L';
  String _modeUmur = 'manual'; // manual | tgl
  String _jenisUkur = 'TB';
  DateTime? _tglLahir;
  final TextEditingController _umurCtrl = TextEditingController(text: '18');
  final TextEditingController _tinggiCtrl = TextEditingController(text: '80');
  final TextEditingController _beratCtrl = TextEditingController(text: '10.5');

  bool _loading = false;
  String? _error;
  HasilDeteksiMandiri? _hasil;

  @override
  void dispose() {
    _umurCtrl.dispose();
    _tinggiCtrl.dispose();
    _beratCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggalLahir() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _tglLahir ?? DateTime(now.year - 1, now.month, now.day),
      firstDate: DateTime(now.year - 5, now.month, now.day),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _tglLahir = picked);
    }
  }

  Future<void> _hitung() async {
    FocusScope.of(context).unfocus();
    final tinggi = double.tryParse(_tinggiCtrl.text.replaceAll(',', '.')) ?? 0;
    final berat = double.tryParse(_beratCtrl.text.replaceAll(',', '.')) ?? 0;
    final umur = int.tryParse(_umurCtrl.text.trim()) ?? 0;

    if (_modeUmur == 'tgl' && _tglLahir == null) {
      setState(() => _error = 'Silakan pilih tanggal lahir balita.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      String? tglStr;
      if (_tglLahir != null) {
        final d = _tglLahir!;
        tglStr =
            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      }

      final res = await ApiService.hitungMandiri(
        jk: _jk,
        modeUmur: _modeUmur,
        tglLahir: tglStr,
        umurBulan: umur,
        tinggiCm: tinggi,
        beratKg: berat,
        jenisUkur: _jenisUkur,
      );

      if (!mounted) return;
      setState(() {
        _hasil = res;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.bg,
      appBar: AppBar(
        title: const Text('Cek Mandiri Tumbuh Kembang'),
        backgroundColor: AppPalette.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppPalette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jenis Kelamin Balita',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Laki-laki')),
                        selected: _jk == 'L',
                        onSelected: (_) => setState(() => _jk = 'L'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Perempuan')),
                        selected: _jk == 'P',
                        onSelected: (_) => setState(() => _jk = 'P'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Usia Balita',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'manual', label: Text('Umur (Bulan)')),
                    ButtonSegment(value: 'tgl', label: Text('Tanggal Lahir')),
                  ],
                  selected: {_modeUmur},
                  onSelectionChanged: (val) =>
                      setState(() => _modeUmur = val.first),
                ),
                const SizedBox(height: 10),
                if (_modeUmur == 'manual')
                  TextField(
                    controller: _umurCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDeco(
                      'Umur Balita (0 – 60 bulan)',
                      suffix: 'bulan',
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _pilihTanggalLahir,
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    label: Text(
                      _tglLahir == null
                          ? 'Pilih Tanggal Lahir Balita'
                          : 'Lahir: ${_tglLahir!.day.toString().padLeft(2, '0')}/${_tglLahir!.month.toString().padLeft(2, '0')}/${_tglLahir!.year}',
                    ),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tinggiCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: _inputDeco('Tinggi Badan', suffix: 'cm'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _beratCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: _inputDeco('Berat Badan', suffix: 'kg'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Cara Mengukur Tinggi',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'PB', label: Text('Telentang (<2 thn)')),
                    ButtonSegment(value: 'TB', label: Text('Berdiri (≥2 thn)')),
                  ],
                  selected: {_jenisUkur},
                  onSelectionChanged: (val) =>
                      setState(() => _jenisUkur = val.first),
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
                        fontSize: 13,
                        color: AppPalette.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loading ? null : _hitung,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.calculate_rounded),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppPalette.primary,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  label: Text(
                    _loading ? 'Menghitung...' : 'Lihat Hasil Status Anak',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_hasil != null) ...[
            const SizedBox(height: 16),
            ZonaMeterCard(
              judul: 'Hasil Tinggi Badan (Usia ${_hasil!.umurBulan} bln)',
              angkaUtama: '${_hasil!.tinggiCm.toStringAsFixed(1)} cm',
              status: _hasil!.statusTbu,
              zscore: _hasil!.zscoreTbu,
              penjelasan: _hasil!.penjelasanTbu,
              isTinggi: true,
            ),
            const SizedBox(height: 12),
            ZonaMeterCard(
              judul: 'Hasil Berat Badan',
              angkaUtama: '${_hasil!.beratKg.toStringAsFixed(2)} kg',
              status: _hasil!.statusBbu,
              zscore: _hasil!.zscoreBbu,
              penjelasan: _hasil!.penjelasanBbu,
              isTinggi: false,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppPalette.primarySoft.withAlpha(155),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Saran Tindak Lanjut',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppPalette.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _hasil!.rekomendasiTbu,
                    style: const TextStyle(fontSize: 13, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String label, {String? suffix}) {
    return InputDecoration(
      labelText: label,
      suffixText: suffix,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppPalette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppPalette.border),
      ),
    );
  }
}
