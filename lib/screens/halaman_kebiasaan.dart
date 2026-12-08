import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../utils/app_colors.dart';
import '../utils/format_helper.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';

class HabitPreset {
  const HabitPreset({
    required this.key,
    required this.name,
    required this.target,
    required this.unit,
    required this.icon,
    required this.category,
  });

  final String key;
  final String name;
  final double target;
  final String unit;
  final IconData icon;
  final String category;
}

const habitPresets = [
  HabitPreset(
    key: 'stretching',
    name: 'Peregangan',
    target: 10,
    unit: 'menit',
    icon: Icons.self_improvement,
    category: 'Fisik & Sinar Matahari',
  ),
  HabitPreset(
    key: 'morning_sun',
    name: 'Berjemur pagi',
    target: 10,
    unit: 'menit',
    icon: Icons.wb_sunny_outlined,
    category: 'Fisik & Sinar Matahari',
  ),
  HabitPreset(
    key: 'fruit',
    name: 'Konsumsi buah',
    target: 2,
    unit: 'porsi',
    icon: Icons.apple,
    category: 'Gizi & Suplemen',
  ),
  HabitPreset(
    key: 'vegetables',
    name: 'Konsumsi sayur',
    target: 2,
    unit: 'porsi',
    icon: Icons.eco_outlined,
    category: 'Gizi & Suplemen',
  ),
  HabitPreset(
    key: 'vitamin',
    name: 'Minum vitamin',
    target: 1,
    unit: 'kali',
    icon: Icons.medication_outlined,
    category: 'Gizi & Suplemen',
  ),
  HabitPreset(
    key: 'meditation',
    name: 'Meditasi atau latihan napas',
    target: 5,
    unit: 'menit',
    icon: Icons.air,
    category: 'Relaksasi & Pikiran',
  ),
  HabitPreset(
    key: 'journaling',
    name: 'Jurnal singkat',
    target: 1,
    unit: 'kali',
    icon: Icons.menu_book_outlined,
    category: 'Relaksasi & Pikiran',
  ),
  HabitPreset(
    key: 'screen_time',
    name: 'Mengurangi waktu layar',
    target: 1,
    unit: 'kali',
    icon: Icons.phone_android_outlined,
    category: 'Kebersihan Digital',
  ),
  HabitPreset(
    key: 'phone_free_sleep',
    name: 'Tidur tanpa ponsel',
    target: 1,
    unit: 'kali',
    icon: Icons.phone_locked_outlined,
    category: 'Kebersihan Digital',
  ),
];

class HalamanKebiasaan extends StatefulWidget {
  const HalamanKebiasaan({super.key});

  @override
  State<HalamanKebiasaan> createState() => _HalamanKebiasaanState();
}

class _HalamanKebiasaanState extends State<HalamanKebiasaan> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHabits());
  }

  Future<void> _loadHabits() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      await context.read<HabitProvider>().loadHabits(uid);
    } catch (error) {
      if (mounted) _showMessage('Gagal memuat kebiasaan tambahan: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  HabitPreset? _presetFor(Habit habit) {
    for (final preset in habitPresets) {
      if (preset.key == habit.presetKey) return preset;
    }
    return null;
  }

  Future<void> _addPreset(HabitPreset preset) async {
    final provider = context.read<HabitProvider>();
    if (provider.habits.any((habit) => habit.presetKey == preset.key)) return;

    try {
      await provider.addHabit(
        name: preset.name,
        target: preset.target,
        unit: preset.unit,
        presetKey: preset.key,
      );
      if (mounted) _showMessage('${preset.name} berhasil diaktifkan.');
    } catch (error) {
      if (mounted) _showMessage('Gagal mengaktifkan kebiasaan: $error');
    }
  }

  Future<void> _showHabitSheet([Habit? habit]) async {
    final draft = await showModalBottomSheet<_HabitDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _HabitEditorSheet(habit: habit),
    );
    if (draft == null || !mounted) return;

    try {
      final provider = context.read<HabitProvider>();
      if (habit == null) {
        await provider.addHabit(
          name: draft.name,
          target: draft.target,
          unit: draft.unit,
        );
        if (mounted) _showMessage('Kebiasaan tambahan berhasil dibuat.');
      } else {
        await provider.editHabit(
          habit.copyWith(
            name: draft.name,
            target: draft.target,
            unit: draft.unit,
            progressDate: Habit.dateKey(),
          ),
        );
        if (mounted) _showMessage('Kebiasaan tambahan berhasil diperbarui.');
      }
    } catch (error) {
      if (mounted) _showMessage('Gagal menyimpan kebiasaan: $error');
    }
  }

  Future<void> _deleteHabit(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus kebiasaan?'),
        content: Text('Kebiasaan "${habit.name}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || habit.id == null) return;

    try {
      await context.read<HabitProvider>().removeHabit(habit.id!);
      if (mounted) _showMessage('Kebiasaan tambahan dihapus.');
    } catch (error) {
      if (mounted) _showMessage('Gagal menghapus kebiasaan: $error');
    }
  }

  Future<void> _addProgress(Habit habit) async {
    if (habit.id == null) return;
    final remaining = habit.target - habit.progress;
    if (remaining <= 0) {
      _showMessage('Target ${habit.name} hari ini sudah tercapai.');
      return;
    }

    final normalizedUnit = habit.unit.toLowerCase();
    final amount = switch (normalizedUnit) {
      'kali' => remaining,
      'porsi' => remaining < 1 ? remaining : 1.0,
      'menit' => remaining < 5 ? remaining : 5.0,
      _ => null,
    };

    if (amount != null) {
      await _saveProgress(habit, amount);
      return;
    }

    final amountFromDialog = await showDialog<double>(
      context: context,
      builder: (_) => ProgressDialog(habit: habit),
    );
    if (amountFromDialog != null) {
      await _saveProgress(habit, amountFromDialog);
    }
  }

  Future<void> _saveProgress(Habit habit, double amount) async {
    try {
      await context.read<HabitProvider>().addProgress(habit.id!, amount);
    } catch (error) {
      if (mounted) _showMessage('Gagal memperbarui progres: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const AppBrandHeader(compact: true),
      ),
      drawer: const SehatkuDrawer(),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(HabitProvider provider) {
    if (provider.isLoading && provider.habits.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.habits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Kebiasaan tambahan gagal dimuat.'),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loadHabits,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHabits,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
        children: [
          const Text(
            'Kebiasaan Tambahan',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Rutinitas sehat pendukung di luar modul utama.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          _buildMintiCard(provider.habits.isEmpty),
          const SizedBox(height: 22),
          _buildActiveHabits(provider),
          const SizedBox(height: 22),
          _buildPresetSection(provider),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: provider.isLoading ? null : () => _showHabitSheet(),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: AppColors.surface,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Buat Kebiasaan Sendiri'),
          ),
        ],
      ),
    );
  }

  Widget _buildMintiCard(bool isEmpty) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softMint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/maskot_minti_sapa.png',
            width: 74,
            height: 74,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.spa_outlined,
              size: 54,
              color: AppColors.primaryMint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isEmpty
                  ? 'Belum ada kebiasaan tambahan. Yuk pilih satu rutinitas kecil untuk mulai hari ini.'
                  : 'Pilih kebiasaan ringan di bawah atau buat targetmu sendiri agar makin konsisten.',
              style: const TextStyle(
                color: AppColors.textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveHabits(HabitProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'KEBIASAAN AKTIF SAYA (${provider.habits.length})',
          style: const TextStyle(
            color: AppColors.primaryMint,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        if (provider.habits.isEmpty)
          Card(
            elevation: 0,
            color: AppColors.surface,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada kebiasaan aktif. Pilih preset atau buat kebiasaan sendiri.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          for (final habit in provider.habits) _buildActiveCard(habit),
      ],
    );
  }

  Widget _buildActiveCard(Habit habit) {
    final preset = _presetFor(habit);
    final progress = (habit.progress / habit.target).clamp(0.0, 1.0);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColors.primaryMint.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.softMint,
                  foregroundColor: AppColors.primaryMint,
                  child: Icon(preset?.icon ?? Icons.track_changes_outlined),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${formatAngka(habit.target)} ${habit.unit} / hari',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _showHabitSheet(habit),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  onPressed: () => _deleteHabit(habit),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress,
              color: AppColors.primaryMint,
              backgroundColor: AppColors.softMint,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatProgresTarget(
                      habit.progress,
                      habit.target,
                      habit.unit,
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _addProgress(habit),
                  icon: Icon(
                    habit.progress >= habit.target
                        ? Icons.check_circle_outline
                        : Icons.add,
                  ),
                  label: Text(
                    habit.progress >= habit.target
                        ? 'Selesai'
                        : _quickLabel(habit),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _quickLabel(Habit habit) {
    return switch (habit.unit.toLowerCase()) {
      'menit' => '+5 menit',
      'porsi' => '+1 porsi',
      'kali' => 'Selesai',
      _ => 'Catat progres',
    };
  }

  Widget _buildPresetSection(HabitProvider provider) {
    final categories = <String>[
      'Fisik & Sinar Matahari',
      'Gizi & Suplemen',
      'Relaksasi & Pikiran',
      'Kebersihan Digital',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'PILIHAN SIAP PAKAI',
          style: TextStyle(
            color: AppColors.primaryMint,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Aktifkan kebiasaan ringan dalam sekali ketuk.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final category in categories) ...[
          Text(
            category,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: habitPresets
                .where((preset) => preset.category == category)
                .length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, index) {
              final presets = habitPresets
                  .where((preset) => preset.category == category)
                  .toList();
              final preset = presets[index];
              final isActive = provider.habits.any(
                (habit) => habit.presetKey == preset.key,
              );
              return _PresetCard(
                preset: preset,
                isActive: isActive,
                onPressed: isActive ? null : () => _addPreset(preset),
              );
            },
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.isActive,
    required this.onPressed,
  });

  final HabitPreset preset;
  final bool isActive;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(preset.icon, color: AppColors.primaryMint, size: 25),
            const SizedBox(height: 7),
            Expanded(
              child: Text(
                preset.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              '${formatAngka(preset.target)} ${preset.unit} / hari',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryMint,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(isActive ? 'Aktif' : '+ Tambah'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitDraft {
  const _HabitDraft({
    required this.name,
    required this.target,
    required this.unit,
  });

  final String name;
  final double target;
  final String unit;
}

class _HabitEditorSheet extends StatefulWidget {
  const _HabitEditorSheet({this.habit});

  final Habit? habit;

  @override
  State<_HabitEditorSheet> createState() => _HabitEditorSheetState();
}

class _HabitEditorSheetState extends State<_HabitEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late String _unit;

  static const _units = ['menit', 'porsi', 'kali'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.habit?.name ?? '');
    _targetController = TextEditingController(
      text: formatAngka(widget.habit?.target ?? 1),
    );
    _unit = widget.habit?.unit ?? 'kali';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  void _changeTarget(double amount) {
    final current =
        double.tryParse(_targetController.text.trim().replaceAll(',', '.')) ??
        1;
    final next = (current + amount).clamp(1, 9999).toDouble();
    _targetController.text = formatAngka(next);
    setState(() {});
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _HabitDraft(
        name: _nameController.text.trim(),
        target: double.parse(
          _targetController.text.trim().replaceAll(',', '.'),
        ),
        unit: _unit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.habit != null;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit
                          ? 'Edit Kebiasaan Tambahan'
                          : 'Buat Kebiasaan Baru',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                autofocus: !isEdit,
                decoration: const InputDecoration(
                  labelText: 'Nama Kebiasaan',
                  hintText: 'Contoh: Baca buku sebelum tidur',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama kebiasaan wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              const Text(
                'Target Harian',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    onPressed: () => _changeTarget(-1),
                    icon: const Icon(Icons.remove_circle_outline),
                    color: AppColors.coral,
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: _targetController,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Jumlah',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final target = double.tryParse(
                          (value ?? '').trim().replaceAll(',', '.'),
                        );
                        return target == null || target <= 0
                            ? 'Target harus lebih dari 0.'
                            : null;
                      },
                    ),
                  ),
                  IconButton(
                    onPressed: () => _changeTarget(1),
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppColors.primaryMint,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Satuan',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final unit in _units)
                    ChoiceChip(
                      label: Text(unit),
                      selected: _unit == unit,
                      onSelected: (_) => setState(() => _unit = unit),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryMint,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Kebiasaan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog compatibility untuk pemanggil lama. Form utama modul memakai
/// [_HabitEditorSheet] agar bisa dibuka sebagai bottom sheet.
class HabitFormDialog extends StatefulWidget {
  const HabitFormDialog({super.key});

  @override
  State<HabitFormDialog> createState() => _HabitFormDialogState();
}

class _HabitFormDialogState extends State<HabitFormDialog> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buat Kebiasaan Tambahan'),
      content: TextField(
        controller: _nameController,
        decoration: const InputDecoration(labelText: 'Nama kebiasaan'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}

class ProgressDialog extends StatefulWidget {
  const ProgressDialog({super.key, required this.habit});

  final Habit habit;

  @override
  State<ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<ProgressDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      double.parse(_controller.text.trim().replaceAll(',', '.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Tambah progres: ${widget.habit.name}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Jumlah (${widget.habit.unit})',
          ),
          validator: (value) {
            final parsed = double.tryParse(
              (value ?? '').trim().replaceAll(',', '.'),
            );
            return parsed == null || parsed <= 0
                ? 'Masukkan jumlah lebih besar dari 0.'
                : null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _add, child: const Text('Tambah')),
      ],
    );
  }
}
