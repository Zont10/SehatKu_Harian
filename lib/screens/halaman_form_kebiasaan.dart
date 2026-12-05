import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../utils/format_helper.dart';

/// Halaman tambah/ubah target kebiasaan.
///
/// Menerima argumen opsional [Habit] melalui `ModalRoute.of(context)?.settings.arguments`
/// dan mengembalikan data hasil input lewat `Navigator.pop(context, result)`.
/// Memenuhi cakupan modul Job 8 (pengiriman dan pengembalian data antarhalaman).
class HalamanFormKebiasaan extends StatefulWidget {
  const HalamanFormKebiasaan({super.key});

  @override
  State<HalamanFormKebiasaan> createState() => _HalamanFormKebiasaanState();
}

class _HalamanFormKebiasaanState extends State<HalamanFormKebiasaan> {
  static const _pilihanSatuan = ['gelas', 'ml', 'menit', 'langkah', 'kali'];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  final _unitController = TextEditingController();

  Habit? _habitAwal;
  bool _sudahInisialisasi = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sudahInisialisasi) return;
    _sudahInisialisasi = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Habit) {
      _habitAwal = args;
      _nameController.text = args.name;
      _targetController.text = formatAngka(args.target);
      _unitController.text = args.unit;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _pilihSatuan(String satuan) {
    setState(() {
      _unitController.text = satuan;
    });
  }

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;

    final hasil = <String, Object>{
      'name': _nameController.text.trim(),
      'target': double.parse(_targetController.text.trim().replaceAll(',', '.')),
      'unit': _unitController.text.trim(),
    };
    Navigator.pop(context, hasil);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _habitAwal != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Target Kebiasaan' : 'Tambah Target Kebiasaan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  autofocus: !isEdit,
                  decoration: const InputDecoration(
                    labelText: 'Nama kebiasaan',
                    hintText: 'Contoh: Minum air, Jalan pagi',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama kebiasaan wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 16),
                Text(
                  'Target per hari',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _targetController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Jumlah',
                          hintText: '8',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final target = double.tryParse(
                            (value ?? '').trim().replaceAll(',', '.'),
                          );
                          return target == null || target <= 0
                              ? 'Harus > 0'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _unitController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Satuan',
                          hintText: 'gelas / menit',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Satuan wajib diisi'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final satuan in _pilihanSatuan)
                      ChoiceChip(
                        label: Text(satuan),
                        selected:
                            _unitController.text.trim().toLowerCase() == satuan,
                        onSelected: (_) => _pilihSatuan(satuan),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _simpan,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Target'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
