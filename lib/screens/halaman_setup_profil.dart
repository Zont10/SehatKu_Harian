import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../models/health_profile.dart';
import '../services/profile_service.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';

class HalamanSetupProfil extends StatefulWidget {
  const HalamanSetupProfil({super.key, this.modeEdit = false});

  final bool modeEdit;

  @override
  State<HalamanSetupProfil> createState() => _HalamanSetupProfilState();
}

class _HalamanSetupProfilState extends State<HalamanSetupProfil> {
  final _formKey = GlobalKey<FormState>();
  final _profileService = ProfileService();

  final _namaController = TextEditingController();
  final _beratController = TextEditingController();
  final _tinggiController = TextEditingController();
  final _usiaController = TextEditingController();
  final _airController = TextEditingController(text: '2000');
  final _kaloriController = TextEditingController(text: '2000');
  final _olahragaController = TextEditingController(text: '30');
  final _tidurController = TextEditingController(text: '8');
  final _jamTidurController = TextEditingController(text: '22:00');

  TimeOfDay _jamTidur = const TimeOfDay(hour: 22, minute: 0);
  String? _jenisKelamin;
  List<String> _fokusPrioritas = ['Perbanyak Minum Air'];
  bool _airDiubahManual = false;
  bool _sedangMenyimpan = false;
  String? _pesanError;

  static const _fokusPilihan = [
    'Perbanyak Minum Air',
    'Jaga Pola Makan',
    'Rutin Olahraga',
    'Perbaiki Jam Tidur',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.modeEdit) _muatProfilTersimpan();
  }

  Future<void> _muatProfilTersimpan() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final profile = await _profileService.getCachedProfile(user.uid);
    if (profile == null || !mounted) return;

    setState(() {
      _namaController.text = profile.namaPanggilan;
      _beratController.text = profile.beratBadan.toString();
      _tinggiController.text = profile.tinggiBadan.toString();
      _usiaController.text = profile.usia?.toString() ?? '';
      _jenisKelamin = profile.jenisKelamin;
      _airController.text = profile.targetAirMl.toString();
      _kaloriController.text = profile.targetKaloriKcal.toString();
      _olahragaController.text = profile.targetOlahragaMenit.toString();
      _tidurController.text = (profile.targetTidurMenit / 60)
          .round()
          .toString();
      _jamTidurController.text = profile.jamTidur;
      _fokusPrioritas = List<String>.from(profile.fokusPrioritas);
      _airDiubahManual = true;
    });
  }

  @override
  void dispose() {
    _namaController.dispose();
    _beratController.dispose();
    _tinggiController.dispose();
    _usiaController.dispose();
    _airController.dispose();
    _kaloriController.dispose();
    _olahragaController.dispose();
    _tidurController.dispose();
    _jamTidurController.dispose();
    super.dispose();
  }

  void _perbaruiRekomendasiAir() {
    if (_airDiubahManual) return;
    final berat = _parseDouble(_beratController.text);
    if (berat == null) return;
    _airController.text = HealthProfile.rekomendasiAirMl(berat).toString();
  }

  Future<void> _pilihJamTidur() async {
    final pilihan = await showTimePicker(
      context: context,
      initialTime: _jamTidur,
      helpText: 'Pilih jam mulai tidur',
    );
    if (pilihan == null || !mounted) return;
    setState(() {
      _jamTidur = pilihan;
      _jamTidurController.text = pilihan.format(context);
    });
  }

  Future<void> _simpanDanMulai() async {
    _perbaruiRekomendasiAir();
    if (_pesanError != null) {
      setState(() => _pesanError = null);
    }
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _pesanError = 'Sesi login tidak ditemukan.');
      return;
    }

    final berat = _parseDouble(_beratController.text);
    final tinggi = _parseDouble(_tinggiController.text);
    final usia = _parseInt(_usiaController.text);
    final air = _parseInt(_airController.text);
    final kalori = _parseInt(_kaloriController.text);
    final olahraga = _parseInt(_olahragaController.text);
    final tidur = _parseInt(_tidurController.text);

    if (berat == null ||
        tinggi == null ||
        air == null ||
        kalori == null ||
        olahraga == null ||
        tidur == null) {
      setState(() => _pesanError = 'Periksa kembali nilai target kamu.');
      return;
    }

    setState(() {
      _sedangMenyimpan = true;
      _pesanError = null;
    });

    try {
      await _profileService.saveProfile(
        user.uid,
        HealthProfile(
          namaPanggilan: _namaController.text.trim(),
          beratBadan: berat,
          tinggiBadan: tinggi,
          jenisKelamin: _jenisKelamin,
          usia: usia,
          targetAirMl: air,
          targetKaloriKcal: kalori,
          targetOlahragaMenit: olahraga,
          targetTidurMenit: tidur * 60,
          jamTidur: _jamTidurController.text,
          fokusPrioritas: _fokusPrioritas,
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/app', (_) => false);
    } on FirebaseException catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Profil belum tersimpan: ${error.message ?? error.code}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _pesanError = 'Profil belum tersimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  Future<void> _batalkan() async {
    if (_sedangMenyimpan) return;

    if (widget.modeEdit) {
      Navigator.of(context).pushNamedAndRemoveUntil('/app', (_) => false);
      return;
    }

    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  double? _parseDouble(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  int? _parseInt(String value) => int.tryParse(value.trim());

  String? _requiredNumber(
    String? value, {
    required String label,
    double minimum = 1,
  }) {
    final parsed = _parseDouble(value ?? '');
    if (parsed == null || parsed < minimum) {
      return '$label harus diisi dengan angka yang valid';
    }
    return null;
  }

  String? _requiredInteger(
    String? value, {
    required String label,
    int minimum = 1,
  }) {
    final parsed = _parseInt(value ?? '');
    if (parsed == null || parsed < minimum) {
      return '$label harus diisi dengan angka yang valid';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: _buildHeader(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildLangkahFisik(),
                          const SizedBox(height: 28),
                          _buildLangkahTarget(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _buildNavigation(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppBrandHeader(compact: true),
        const SizedBox(height: 16),
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/maskot_minti_semangat.png',
                width: 76,
                height: 76,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.modeEdit ? 'Profil kesehatan' : 'Kenali kebiasaanmu',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.modeEdit
                        ? 'Perbarui data dan target sehatmu kapan saja.'
                        : 'Atur target awal agar Minti bisa menemanimu.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLangkahFisik() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepTitle(
          '1. Tentang kamu',
          'Data ini membantu menghitung rekomendasi awal.',
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _namaController,
          textInputAction: TextInputAction.next,
          decoration: _inputDecoration('Nama Panggilan', Icons.person_outline),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Nama panggilan wajib diisi'
              : null,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _beratController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (!_airDiubahManual) setState(() {});
                },
                decoration: _inputDecoration(
                  'Berat (kg)',
                  Icons.monitor_weight_outlined,
                ),
                validator: (value) =>
                    _requiredNumber(value, label: 'Berat badan'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _tinggiController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  'Tinggi (cm)',
                  Icons.height_outlined,
                ),
                validator: (value) =>
                    _requiredNumber(value, label: 'Tinggi badan'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _usiaController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  'Usia (opsional)',
                  Icons.cake_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return null;
                  }
                  final usia = _parseInt(value);
                  return usia == null || usia < 10 || usia > 120
                      ? 'Usia tidak valid'
                      : null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _jenisKelamin,
                decoration: _inputDecoration(
                  'Jenis kelamin',
                  Icons.wc_outlined,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Laki-laki',
                    child: Text('Laki-laki'),
                  ),
                  DropdownMenuItem(
                    value: 'Perempuan',
                    child: Text('Perempuan'),
                  ),
                ],
                onChanged: (value) => setState(() => _jenisKelamin = value),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLangkahTarget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepTitle(
          '2. Target harian',
          'Semua target masih bisa diubah kapan saja.',
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _airController,
          keyboardType: TextInputType.number,
          decoration: _inputDecoration(
            'Target air (ml/hari)',
            Icons.water_drop_outlined,
          ),
          onChanged: (_) => _airDiubahManual = true,
          validator: (value) =>
              _requiredInteger(value, label: 'Target air', minimum: 500),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _kaloriController,
          keyboardType: TextInputType.number,
          decoration: _inputDecoration(
            'Target kalori (kkal/hari)',
            Icons.local_fire_department_outlined,
          ),
          validator: (value) =>
              _requiredInteger(value, label: 'Target kalori', minimum: 500),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _olahragaController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  'Olahraga (menit)',
                  Icons.directions_run_outlined,
                ),
                validator: (value) =>
                    _requiredInteger(value, label: 'Target olahraga'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _tidurController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  'Tidur (jam)',
                  Icons.bedtime_outlined,
                ),
                validator: (value) =>
                    _requiredInteger(value, label: 'Target tidur', minimum: 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _jamTidurController,
          readOnly: true,
          onTap: _pilihJamTidur,
          decoration: _inputDecoration(
            'Mulai tidur',
            Icons.nightlight_outlined,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Fokus utama dan berikutnya',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pilih beberapa fokus. Urutannya menjadi prioritas Minti.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        if (_fokusPrioritas.isNotEmpty)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _fokusPrioritas.length,
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final fokus = _fokusPrioritas.removeAt(oldIndex);
                _fokusPrioritas.insert(newIndex, fokus);
              });
            },
            itemBuilder: (context, index) {
              return Card(
                key: ValueKey(_fokusPrioritas[index]),
                margin: const EdgeInsets.only(bottom: 8),
                elevation: 0,
                color: AppColors.primaryMint.withValues(alpha: 0.1),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primaryMint,
                    foregroundColor: AppColors.surface,
                    child: Text('${index + 1}'),
                  ),
                  title: Text(
                    _fokusPrioritas[index],
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(Icons.drag_handle),
                  onTap: () => setState(() => _fokusPrioritas.removeAt(index)),
                ),
              );
            },
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _fokusPilihan
              .where((fokus) => !_fokusPrioritas.contains(fokus))
              .map(
                (fokus) => ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: Text(fokus),
                  onPressed: _fokusPrioritas.length >= 4
                      ? null
                      : () => setState(() => _fokusPrioritas.add(fokus)),
                ),
              )
              .toList(),
        ),
        if (_pesanError != null) ...[
          const SizedBox(height: 20),
          _buildErrorMessage(_pesanError!),
        ],
      ],
    );
  }

  Widget _buildStepTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildNavigation() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _sedangMenyimpan ? null : _batalkan,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryMint,
                  side: const BorderSide(color: AppColors.primaryMint),
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Batalkan'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _sedangMenyimpan ? null : _simpanDanMulai,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryMint,
                  foregroundColor: AppColors.surface,
                  disabledBackgroundColor: AppColors.primaryMint.withValues(
                    alpha: 0.5,
                  ),
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: _sedangMenyimpan
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surface,
                        ),
                      )
                    : Text(
                        widget.modeEdit ? 'Simpan Perubahan' : 'Simpan & Mulai',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: AppColors.textSecondary.withValues(alpha: 0.2),
      ),
    );

    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: AppColors.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primaryMint, width: 1.8),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1.8),
      ),
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
